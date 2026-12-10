# Explicit conversion for recordings independently known to be treadmill trials.
# GAITR_TREADMILL_FILES points to a CSV with a `file` column of dataset-relative
# paths. Selection must be documented independently of the detector output.
devtools::load_all(quiet = TRUE)
source(file.path("validation", "R", "runtime.R"))
selection <- Sys.getenv("GAITR_TREADMILL_FILES")
if (!file.exists(selection)) stop("Set GAITR_TREADMILL_FILES to a reviewed input list.")
ids <- utils::read.csv(selection)$file
if (anyDuplicated(ids)) stop("Input identities must be unique.")
rows <- validation_lapply(ids, function(id) {
  f <- file.path(validation_data_dir(), id)
  validation_checkpoint(f, list(protocol = "explicit_treadmill_override", cutoff = 6), function() {
    lab <- suppressMessages(gait_filter(gait_fill_gaps(gait_read_c3d(f)), cutoff = 6))
    ax <- gait_axes(lab)
    pel <- getFromNamespace(".pelvis_centre", "gaitR")(lab)
    h <- gait_point(lab, gait_find_marker(lab, "heel", "left")) - pel
    horizontal <- setdiff(c("x", "y", "z"), ax$vertical)
    foot_axis <- horizontal[which.max(apply(h[, horizontal, drop = FALSE], 2,
      function(z) diff(range(z, na.rm = TRUE))))]
    restored <- gait_treadmill_to_overground(lab)
    ev <- suppressMessages(gait_detect_events(restored))
    cy <- gait_cycles(ev)
    data.frame(file = id, source_sha256 = digest::digest(file = f, algo = "sha256"),
      inferred_progression = ax$progression, dominant_relative_foot_axis = foot_axis,
      axis_agrees = ax$progression == foot_axis, belt_speed = restored$meta$treadmill_speed,
      events = sum(ev$events$source == "algorithm"), valid_cycles = sum(cy$cycles$valid),
      analog_stream_unchanged = identical(lab$analogs, restored$analogs))
  })
})
result <- do.call(rbind, rows)
utils::write.csv(result, file.path(validation_output(), "manual_treadmill.csv"), row.names = FALSE)
validation_finish()
print(result, row.names = FALSE)
