# Re-evaluate a corrected velocity detector against frozen reference annotations.
# GAITR_EVENT_BASELINE_OUTPUT is a completed run; GAITR_LEGACY_EVENTS_SOURCE is
# its frozen R/events.R. Outputs go to a fresh GAITR_VALIDATION_OUTPUT directory.
# The original tables and the unchanged methods remain separately identifiable.
devtools::load_all(quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
baseline <- Sys.getenv("GAITR_EVENT_BASELINE_OUTPUT")
legacy_source <- Sys.getenv("GAITR_LEGACY_EVENTS_SOURCE")
if (!dir.exists(baseline) || !file.exists(legacy_source)) stop("Supply the baseline run and its frozen event source.")
out <- validation_output()
if (normalizePath(out) == normalizePath(baseline)) stop("Use a separate output directory.")
paths <- list.files(baseline, "_events.*[.]csv$", full.names = TRUE)
tables <- stats::setNames(lapply(paths, utils::read.csv, stringsAsFactors = FALSE), basename(paths))
reference_hashes <- vapply(paths, digest::digest, "", file = TRUE, algo = "sha256")
legacy_hash <- digest::digest(file = legacy_source, algo = "sha256")
legacy <- new.env(parent = asNamespace("gaitR"))
sys.source(legacy_source, envir = legacy)
old_body <- paste(deparse(body(legacy$.events_velocity)), collapse = "\n")
needle <- "j <- hit[1]"
if (length(gregexpr(needle, old_body, fixed = TRUE)[[1]]) != 1L || !grepl(needle, old_body, fixed = TRUE))
  stop("The legacy interpolation instrumentation must be reviewed for this source.")
old_body <- sub(needle, paste0(needle,
  "\n .candidate_counts$total <- .candidate_counts$total + 1L",
  "\n if (!is.finite(h[j, pa]) || !is.finite(h[j, va])) .candidate_counts$inside_heel_gap <- .candidate_counts$inside_heel_gap + 1L",
  "\n if (j > 1L && is.finite(hs[j - 1L]) && hs[j - 1L] != hs[j] && hs[j - 1L] < thr) ",
  ".candidate_counts$unbracketed <- .candidate_counts$unbracketed + 1L"), old_body, fixed = TRUE)
body(legacy$.events_velocity) <- parse(text = old_body)[[1]]
reference_blocks <- list()
for (nm in names(tables)) {
  d <- tables[[nm]]
  d <- d[d$method == "velocity", , drop = FALSE]
  blocks <- split(d, d$trial_id)
  for (id in names(blocks)) reference_blocks[[id]][[nm]] <- blocks[[id]]
}
ids <- sort(names(reference_blocks))
message(length(ids), " distinct analysed recordings")
same_events <- function(a, b) {
  identical(a$side, b$side) && identical(a$type, b$type) &&
    isTRUE(all.equal(a$time, b$time, tolerance = 1e-12, check.attributes = FALSE))
}
run_one <- function(id) {
  f <- file.path(validation_data_dir(), id)
  validation_checkpoint(f, list(protocol = "velocity_interpolation_correction",
    legacy_source_sha256 = legacy_hash, reference_sha256 = digest::digest(reference_hashes, algo = "sha256")), function() {
    warnings <- character()
    capture <- function(expr) withCallingHandlers(expr,
      warning = function(w) { warnings <<- c(warnings, conditionMessage(w)); invokeRestart("muffleWarning") },
      message = function(m) invokeRestart("muffleMessage"))
    x <- capture(gait_filter(gait_fill_gaps(gait_read_c3d(f)), cutoff = 6))
    legacy$.candidate_counts <- new.env(parent = emptyenv())
    legacy$.candidate_counts$total <- 0L
    legacy$.candidate_counts$unbracketed <- 0L
    legacy$.candidate_counts$inside_heel_gap <- 0L
    old <- capture(legacy$gait_detect_events(x))
    new <- capture(gait_detect_events(x))
    a <- old$events[old$events$source == "algorithm", c("side", "type", "time")]
    b <- new$events[new$events$source == "algorithm", c("side", "type", "time")]
    changed <- !same_events(a, b)
    updates <- list()
    if (changed) for (nm in names(reference_blocks[[id]])) {
      d <- reference_blocks[[id]][[nm]]
      # Some tables contain both file annotations and independent plate contacts.
      # A detection may be assessed once in each independent reference stratum.
      for (idx in split(seq_len(nrow(d)), d$reference)) {
        ref <- data.frame(side = d$side[idx], type = d$type[idx], time = d$ref_time[idx])
        prior <- match_events(ref, a)$matched
        if (!isTRUE(all.equal(prior$detected_time, d$detected_time[idx], tolerance = 1e-10)))
          stop("Legacy reconstruction differs from its saved matched events: ", id, " / ", nm,
               " / ", d$reference[idx[1]])
        matched <- match_events(ref, b)$matched
        cols <- intersect(names(matched), names(d))
        d[idx, cols] <- matched[cols]
      }
      updates[[nm]] <- d
    }
    list(audit = data.frame(trial_id = id, dataset = sub("/.*", "", id),
      source_sha256 = digest::digest(file = f, algo = "sha256"),
      candidates = legacy$.candidate_counts$total,
      unbracketed_candidates = legacy$.candidate_counts$unbracketed,
      candidates_inside_heel_gap = legacy$.candidate_counts$inside_heel_gap,
      changed = changed, old_events = nrow(a), new_events = nrow(b),
      warning_count = length(warnings)), updates = updates, warnings = warnings)
  })
}
results <- validation_lapply(ids, run_one)
if (any(vapply(results, inherits, logical(1), "try-error"))) stop("A comparison worker failed; checkpoints retained.")
audits <- do.call(rbind, lapply(results, `[[`, "audit"))
inventory <- utils::read.csv(file.path(baseline, "input_inventory.csv"))
idx <- match(audits$trial_id, inventory$trial_id)
if (anyNA(idx) || any(audits$source_sha256 != inventory$sha256[idx]))
  stop("Input checksums differ from the frozen benchmark inventory.")
if (length(results) != length(ids)) {
  utils::write.csv(audits, file.path(out, "velocity_followup_smoke.csv"), row.names = FALSE)
  validation_finish()
  message("Smoke comparison finished; no complete event tables were written.")
  quit(status = 0L)
}
for (r in results) for (nm in names(r$updates)) {
  idx <- tables[[nm]]$trial_id == r$audit$trial_id & tables[[nm]]$method == "velocity"
  stopifnot(sum(idx) == nrow(r$updates[[nm]]))
  tables[[nm]][idx, ] <- r$updates[[nm]]
}
for (nm in names(tables)) utils::write.csv(tables[[nm]], file.path(out, nm), row.names = FALSE)
utils::write.csv(audits, file.path(out, "velocity_followup_trials.csv"), row.names = FALSE)
summary <- do.call(rbind, lapply(split(audits, audits$dataset), function(d)
  data.frame(dataset = d$dataset[1], trials = nrow(d), candidates = sum(d$candidates),
    unbracketed_candidates = sum(d$unbracketed_candidates),
    candidates_inside_heel_gap = sum(d$candidates_inside_heel_gap),
    affected_trials = sum(d$changed), old_events = sum(d$old_events), new_events = sum(d$new_events))))
utils::write.csv(summary, file.path(out, "velocity_followup_summary.csv"), row.names = FALSE)
jsonlite::write_json(list(baseline_event_sha256 = as.list(stats::setNames(reference_hashes, basename(paths))),
  legacy_events_source_sha256 = legacy_hash,
  comparison_tolerance = 1e-12,
  scope = "Velocity recomputed for every analysed recording; frozen reference annotations and other methods retained; changed trials rematched with the shared one-to-one matcher."),
  file.path(out, "velocity_followup_context.json"), pretty = TRUE, auto_unbox = TRUE)
validation_finish()
print(summary, row.names = FALSE)
