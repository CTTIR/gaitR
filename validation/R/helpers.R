# Shared matching and complete per-trial accounting for validation runners.
source(file.path("validation", "R", "runtime.R"))

match_events <- function(ref, det, tol = 0.15) {
  z <- getFromNamespace(".match_gait_events", "gaitR")(ref, det, tol)
  matched <- z$matched
  names(matched)[names(matched) == "reference_time"] <- "ref_time"
  matched$extra <- vapply(seq_len(nrow(matched)), function(i)
    sum(det$type[z$extra] == matched$type[i] & det$side[z$extra] == matched$side[i]), 0L)
  list(matched = matched, extra = length(z$extra), unassessed = length(z$unassessed),
       duplicates = z$duplicate_references)
}

compare_trial <- function(f, methods = c("velocity", "zeni", "oconnor"), edge = 0.1,
                          reference = "file", plausible_only = FALSE) {
  pars <- list(methods = methods, edge = edge, reference = reference,
               plausible_only = plausible_only, cutoff_hz = 6, tolerance_s = 0.15,
               force_threshold_N = 20)
  receipt <- validation_checkpoint(f, pars, function() {
    warnings <- character()
    run <- function(expr) withCallingHandlers(tryCatch(expr, error = identity),
      warning = function(w) { warnings <<- c(warnings, conditionMessage(w)); invokeRestart("muffleWarning") },
      message = function(m) invokeRestart("muffleMessage"))
    tr <- run(gait_read_c3d(f))
    audit <- list(trial_id = validation_trial_id(f), reference = reference,
                   read = !inherits(tr, "error"), eligible = FALSE, analysed = FALSE,
                   exclusion = "", n_reference = 0L, n_edge_excluded = 0L,
                   n_implausible_excluded = 0L, duplicate_references = 0L)
    done <- function(result = NULL) list(audit = c(audit, list(warnings = warnings)), events = result)
    if (inherits(tr, "error")) { audit$exclusion <- conditionMessage(tr); return(done()) }
    audit$rate <- tr$rate
    audit$point_units <- paste(unique(tr$point_info$unit), collapse = ",")
    if (reference == "forceplate") {
      tr <- run(gait_events_forceplate(tr))
      if (inherits(tr, "error")) { audit$exclusion <- conditionMessage(tr); return(done()) }
    }
    ref <- tr$events[tr$events$source == reference &
                       tr$events$type %in% c("foot_strike", "foot_off"), ]
    audit$n_reference <- nrow(ref)
    if (plausible_only) {
      ref <- plausible_reference(ref)
      audit$n_implausible_excluded <- attr(ref, "n_implausible")
    }
    tt <- gait_time(tr)
    keep <- is.finite(ref$time) & ref$time >= min(tt) + edge & ref$time <= max(tt) - edge
    audit$n_edge_excluded <- sum(!keep)
    ref <- ref[keep, ]
    audit$eligible <- nrow(ref) > 0L
    if (!nrow(ref)) { audit$exclusion <- "No eligible reference events"; return(done()) }
    audit$duplicate_references <- sum(duplicated(ref[c("side", "type", "time")]))
    processed <- run(gait_filter(gait_fill_gaps(tr), cutoff = 6))
    processing_failed <- inherits(processed, "error")
    if (processing_failed) audit$exclusion <- paste("Processing failed:", conditionMessage(processed))
    results <- lapply(methods, function(m) {
      detected <- if (processing_failed) processed else run(gait_detect_events(processed, method = m))
      failed <- inherits(detected, "error")
      det <- if (failed) tr$events[0, ] else detected$events[detected$events$source == "algorithm", ]
      mm <- match_events(ref, det)
      cbind(trial_id = validation_trial_id(f), file = f, method = m, reference = reference,
            mm$matched, unassessed = mm$unassessed, pipeline_failed = processing_failed, detector_failed = failed,
            detector_error = if (failed) conditionMessage(detected) else "")
    })
    audit$analysed <- !processing_failed
    done(do.call(rbind, results))
  })
  receipt$events
}

# Drops reference events that cannot be right: a swing (foot off to the next
# foot strike of the same side) or a stance (foot strike to the next foot off)
# shorter than `min_phase` seconds. Both events of such a pair are dropped.
plausible_reference <- function(ref, min_phase = 0.25) {
  ref <- ref[order(ref$time), ]
  bad <- logical(nrow(ref))
  for (s in c("left", "right")) {
    i <- which(ref$side == s)
    if (length(i) < 2L) next
    k <- seq_len(length(i) - 1L)
    short <- ref$type[i[k]] != ref$type[i[k + 1L]] & diff(ref$time[i]) < min_phase
    bad[i[k][short]] <- TRUE
    bad[i[k + 1L][short]] <- TRUE
  }
  attr(ref, "n_implausible") <- sum(bad)
  ref[!bad, ]
}

summarise_events <- function(res, by) {
  do.call(rbind, lapply(split(res, res[by], drop = TRUE), function(d) {
    e <- d$error[is.finite(d$error)] * 1000
    id <- if ("trial_id" %in% names(d)) d$trial_id else
      do.call(paste, c(d[intersect(c("group", "subject", "condition", "file"), names(d))], sep = "|"))
    key <- paste(id, d$method, d$reference, d$type, d$side, sep = "|")
    extra <- sum(d$extra[!duplicated(key)])
    cbind(d[1, by, drop = FALSE],
      data.frame(trials = length(unique(id)), n_ref = nrow(d), n_matched = length(e),
        n_missed = nrow(d) - length(e), detected_pct = round(100 * length(e) / nrow(d), 1),
        bias_ms = if (length(e)) round(mean(e), 1) else NA_real_,
        sd_ms = if (length(e) > 1L) round(stats::sd(e), 1) else NA_real_,
        mae_ms = if (length(e)) round(mean(abs(e)), 1) else NA_real_,
        within_20ms_pct = if (length(e)) round(100 * mean(abs(e) <= 20 + 1e-9), 1) else NA_real_,
        all_reference_within_20ms_pct = round(100 * sum(abs(e) <= 20 + 1e-9) / nrow(d), 1),
        extra = extra))
  }))
}

markdown_table <- function(s) {
  s <- s[order(s$type, match(s$method, c("velocity", "zeni", "oconnor"))), ]
  sprintf("| %s | %s | %s | %d | %.1f | %+.1f | %.1f | %.1f | %.1f | %d |", s$method,
          sub("_", " ", s$type), s[[3]], s$n_ref, s$detected_pct, s$bias_ms, s$sd_ms,
          s$mae_ms, s$within_20ms_pct, s$extra)
}
