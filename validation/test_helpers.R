# Fast runner regressions, independent of external datasets.
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
r <- data.frame(side = "left", type = "foot_strike", time = c(1, 1.1))
d <- data.frame(side = "left", type = "foot_strike", time = 1.05)
z <- match_events(r, d)
stopifnot(sum(is.finite(z$matched$error)) == 1L, z$extra == 0L)
res <- cbind(trial_id = c("ramps/A/walk.c3d", "ramps/B/walk.c3d"),
              file = "walk.c3d", method = "velocity", reference = "file", z$matched)
s <- summarise_events(res, c("method", "type", "reference"))
stopifnot(s$trials == 2L, s$n_ref == 2L, s$n_matched == 1L, s$n_missed == 1L,
           s$detected_pct == 50, s$all_reference_within_20ms_pct == 0)
old <- Sys.getenv("GAITR_VALIDATION_WORKERS", unset = NA_character_)
Sys.setenv(GAITR_VALIDATION_WORKERS = "0")
stopifnot(inherits(try(validation_workers(), silent = TRUE), "try-error"))
if (is.na(old)) Sys.unsetenv("GAITR_VALIDATION_WORKERS") else Sys.setenv(GAITR_VALIDATION_WORKERS = old)
cat("Validation helper regressions passed\n")

# A preprocessing failure must not make eligible reference events disappear.
f <- tempfile(fileext = ".c3d")
gait_write_c3d(gait_simulate(n_strides = 3, rate = 10, seed = 4), f)
Sys.setenv(GAITR_VALIDATION_OUTPUT = file.path(tempdir(), "validation-helper-check"))
z <- compare_trial(f)
stopifnot(nrow(z) > 0L, all(z$pipeline_failed), all(is.na(z$error)))
unlink(f)
cat("Preprocessing failure remains in reference denominator\n")

# Runtime changes invalidate checkpoints even with identical source and inputs.
run_count <- 0L
compute <- function() { run_count <<- run_count + 1L; run_count }
f <- tempfile()
writeLines("unchanged input", f)
first <- validation_checkpoint(f, list(test = "environment"), compute)
second <- validation_checkpoint(f, list(test = "environment"), compute)
.validation_state$source$runtime <- "different-runtime"
third <- validation_checkpoint(f, list(test = "environment"), compute)
stopifnot(first == 1L, second == 1L, third == 2L)
unlink(f)
r <- data.frame(side = "left", type = "foot_strike", time = c(1, 2))
d <- data.frame(side = "right", type = "foot_strike", time = 1.5)
z <- match_events(r, d)
stopifnot(z$extra == 0L, z$unassessed == 1L, all(z$matched$extra == 0L))
cat("Environment invalidation and unassessed detections passed\n")

# Human-readable manifests must retain the association between paths and hashes.
validation_finish()
m <- jsonlite::read_json(file.path(validation_output(), "run_manifest.json"))
stopifnot("R/compare.R" %in% names(m$files), length(m$files[["R/compare.R"]]) == 1L)
cat("Manifest JSON retains named file checksums\n")

# Static-task exceptions must not excuse the same failure in a walking trial.
source(file.path("validation", "stress_summary.R"))
i <- data.frame(dataset = "synthetic", file = c("static.c3d", "walking.c3d", "dynamic.c3d"),
  step = c("passes", "passes", "forceplates"), kind = c("error", "error", "warning"),
  message = c("Could not locate the pelvis.", "Could not locate the pelvis.",
    'Unknown force unit ""; values used as they are.'))
j <- classify_stress_issues(i)
stopifnot(identical(j$kind, i$kind), j$classification[1] == "static_task_not_supported",
  j$disposition[2] == "Unresolved failure",
  j$classification[3] == "force_or_moment_units_unverified")
cat("Stress classification preserves unresolved walking failures and unit warnings\n")

# Forked maps inherit one source/runtime snapshot from their parent.
old <- Sys.getenv("GAITR_VALIDATION_WORKERS", unset = NA_character_)
Sys.setenv(GAITR_VALIDATION_WORKERS = "2")
keys <- validation_lapply(1:2, function(i) validation_source()$runtime)
stopifnot(length(unique(unlist(keys))) == 1L)
if (is.na(old)) Sys.unsetenv("GAITR_VALIDATION_WORKERS") else Sys.setenv(GAITR_VALIDATION_WORKERS = old)
cat("Bounded workers inherit the same runtime fingerprint\n")
