# Shared helpers for the validation scripts.

# Each reference event is matched to the nearest detected event of the same
# side and type within `tol` seconds. Detected events without a reference event
# within the labelled window count as extra detections.
match_events <- function(ref, det, tol = 0.15) {
  rows <- list()
  for (s in c("left", "right")) for (ty in c("foot_strike", "foot_off")) {
    r <- ref$time[ref$side == s & ref$type == ty]
    d <- det$time[det$side == s & det$type == ty]
    for (t in r) {
      e <- if (length(d)) d[which.min(abs(d - t))] - t else NA_real_
      if (!is.na(e) && abs(e) > tol) e <- NA_real_
      rows[[length(rows) + 1L]] <- data.frame(side = s, type = ty, ref_time = t, error = e)
    }
  }
  matched <- do.call(rbind, rows)
  lo <- min(ref$time) - tol
  hi <- max(ref$time) + tol
  inside <- det[det$time >= lo & det$time <= hi, ]
  extra <- nrow(inside) - sum(!is.na(matched$error))
  list(matched = matched, extra = max(0L, extra))
}

# Reads one trial, keeps the reference events away from the trial edges,
# filters, and compares each method with the reference.
compare_trial <- function(f, methods = c("velocity", "zeni", "oconnor"), edge = 0.1,
                          reference = "file", plausible_only = FALSE) {
  tr <- tryCatch(suppressMessages(gait_read_c3d(f)), error = function(e) NULL)
  if (is.null(tr)) return(NULL)
  if (reference == "forceplate") {
    tr <- tryCatch(gait_events_forceplate(tr), error = function(e) tr)
  }
  ref <- tr$events[tr$events$source == reference &
                     tr$events$type %in% c("foot_strike", "foot_off"), ]
  tt <- gait_time(tr)
  if (plausible_only) ref <- plausible_reference(ref)
  ref <- ref[ref$time > min(tt) + edge & ref$time < max(tt) - edge, ]
  if (!nrow(ref)) return(NULL)
  tr <- tryCatch(gait_filter(gait_fill_gaps(tr), cutoff = 6), error = function(e) tr)
  res <- list()
  for (m in methods) {
    det <- tryCatch({
      x <- suppressWarnings(gait_detect_events(tr, method = m))
      x$events[x$events$source == "algorithm", ]
    }, error = function(e) NULL)
    if (is.null(det)) det <- tr$events[0, ]
    mm <- match_events(ref, det)
    res[[m]] <- cbind(file = f, method = m, reference = reference, mm$matched,
                      extra = mm$extra)
  }
  do.call(rbind, res)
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
    e <- d$error[!is.na(d$error)] * 1000
    extra <- sum(d$extra[!duplicated(paste(d$file, d$method))])
    cbind(d[1, by, drop = FALSE],
          data.frame(n_ref = nrow(d), detected_pct = round(100 * mean(!is.na(d$error)), 1),
                     bias_ms = round(mean(e), 1), sd_ms = round(stats::sd(e), 1),
                     mae_ms = round(mean(abs(e)), 1),
                     within_20ms_pct = round(100 * mean(abs(e) <= 20), 1), extra = extra))
  }))
}

markdown_table <- function(s) {
  s <- s[order(s$type, match(s$method, c("velocity", "zeni", "oconnor"))), ]
  sprintf("| %s | %s | %s | %d | %.1f | %+.1f | %.1f | %.1f | %.1f | %d |", s$method,
          sub("_", " ", s$type), s[[3]], s$n_ref, s$detected_pct, s$bias_ms, s$sd_ms,
          s$mae_ms, s$within_20ms_pct, s$extra)
}
