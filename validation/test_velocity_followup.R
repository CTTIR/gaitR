# Integration regression: independent references in one CSV may each match the
# same detected event. The replay must not combine them into one assignment.
devtools::load_all(quiet = TRUE)
source("validation/R/helpers.R")
root <- tempfile("velocity-followup-test-")
dir.create(file.path(root, "data", "synthetic"), recursive = TRUE)
dir.create(file.path(root, "baseline"))
f <- file.path(root, "data", "synthetic", "trial.c3d")
gait_write_c3d(gait_simulate(n_strides = 5, seed = 41), f)
x <- gait_filter(gait_fill_gaps(gait_read_c3d(f)), cutoff = 6)
new <- gait_detect_events(x)
det <- new$events[new$events$source == "algorithm", c("side", "type", "time")]
ref <- det[which(det$type == "foot_strike")[1], , drop = FALSE]
prior <- det
prior$time <- prior$time + 0.001
matched <- match_events(ref, prior)$matched
baseline <- rbind(cbind(trial_id = "synthetic/trial.c3d", file = "trial.c3d",
  method = "velocity", reference = "file", matched),
  cbind(trial_id = "synthetic/trial.c3d", file = "trial.c3d",
  method = "velocity", reference = "forceplate", matched))
utils::write.csv(baseline, file.path(root, "baseline", "synthetic_events.csv"), row.names = FALSE)
utils::write.csv(data.frame(trial_id = "synthetic/trial.c3d",
  sha256 = digest::digest(file = f, algo = "sha256")),
  file.path(root, "baseline", "input_inventory.csv"), row.names = FALSE)
legacy <- file.path(root, "legacy.R")
writeLines(c(
  ".events_velocity <- function() { hit <- 1; j <- hit[1]; j }",
  "gait_detect_events <- function(x) {",
  " x <- gaitR::gait_detect_events(x)",
  " i <- x$events$source == 'algorithm'",
  " x$events$time[i] <- x$events$time[i] + 0.001",
  " x", "}"), legacy)
Sys.setenv(GAITR_VALIDATION_DATA = file.path(root, "data"),
  GAITR_EVENT_BASELINE_OUTPUT = file.path(root, "baseline"),
  GAITR_LEGACY_EVENTS_SOURCE = legacy, GAITR_VALIDATION_OUTPUT = file.path(root, "after"),
  GAITR_VALIDATION_WORKERS = "1", GAITR_VALIDATION_DATASET = "velocity_followup")
Sys.unsetenv("GAITR_VALIDATION_LIMIT")
status <- system2(file.path(R.home("bin"), "Rscript"), "validation/velocity_followup.R",
  stdout = file.path(root, "run.log"), stderr = file.path(root, "run.log"))
if (status != 0L) stop(paste(readLines(file.path(root, "run.log")), collapse = "\n"))
result <- utils::read.csv(file.path(root, "after", "synthetic_events.csv"))
stopifnot(nrow(result) == 2L, all(is.finite(result$detected_time)),
  all(abs(result$detected_time - ref$time) < 1e-10),
  all(abs(result$error) < 1e-10), length(unique(result$reference)) == 2L)
unlink(root, recursive = TRUE)
cat("Independent reference strata survive velocity replay\n")
