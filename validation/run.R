# Run the registered studies in isolated output storage, preserving input data.
# GAITR_VALIDATION_DATA=/path/to/data GAITR_VALIDATION_WORKERS=2 \
#   Rscript validation/run.R /path/to/new-run [dataset ...]
# Resume: use the same path. A changed input, parameter or source hash invalidates
# that trial's checkpoint. Existing results from other runs are never changed.
source(file.path("validation", "R", "runtime.R"))
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) stop("Usage: Rscript validation/run.R OUTPUT_DIRECTORY [dataset ...]")
Sys.setenv(GAITR_VALIDATION_OUTPUT = args[1])
registry <- utils::read.csv(file.path("validation", "registry.csv"), stringsAsFactors = FALSE)
requested <- if (length(args) > 1L) args[-1L] else registry$id[registry$run_default]
if (any(!requested %in% registry$id)) stop("Unknown dataset: ", paste(setdiff(requested, registry$id), collapse = ", "))
registry <- registry[match(requested, registry$id), ]
out <- validation_output()
configuration <- list(datasets = requested, workers = validation_workers(),
  sampling_limit = Sys.getenv("GAITR_VALIDATION_LIMIT", "none"),
  started_utc = format(Sys.time(), tz = "UTC", usetz = TRUE))
jsonlite::write_json(configuration, file.path(out, "run-configuration.json"), pretty = TRUE, auto_unbox = TRUE)
invisible(validation_source())
inventory <- do.call(rbind, lapply(seq_len(nrow(registry)), function(i) {
  row <- registry[i, ]
  pattern <- if (row$id == "gait120_2025") "[.](trc|mot)$" else
    if (row$id == "baker2009_gps") "[.]xlsx$" else "[.]c3d$"
  files <- list.files(validation_data_dir(row$data_directory), pattern,
                      recursive = TRUE, full.names = TRUE, ignore.case = TRUE)
  cat(sprintf("Hashing %d inputs: %s\n", length(files), row$id))
  if (!length(files)) return(NULL)
  data.frame(dataset = row$id, trial_id = validation_trial_id(files),
    bytes = file.info(files)$size,
    sha256 = unlist(if (validation_workers() > 1L) parallel::mclapply(files,
      function(f) digest::digest(file = f, algo = "sha256"), mc.cores = validation_workers()) else
      lapply(files, function(f) digest::digest(file = f, algo = "sha256"))),
    task = ifelse(grepl("static|calib|standing", files, ignore.case = TRUE),
                  "calibration_or_standing", "recording"))
}))
utils::write.csv(inventory, file.path(out, "input_inventory.csv"), row.names = FALSE)
source(file.path("validation", "inventory_auxiliary.R"))
inventory_auxiliary(requested)
utils::write.csv(registry, file.path(out, "datasets.csv"), row.names = FALSE)
status <- list()
for (i in seq_len(nrow(registry))) {
  row <- registry[i, ]
  if (!dir.exists(validation_data_dir(row$data_directory))) {
    status[[row$id]] <- data.frame(dataset = row$id, status = "missing_data", exit = NA_integer_)
    next
  }
  Sys.setenv(GAITR_VALIDATION_DATASET = row$id)
  log <- file.path(out, paste0(row$id, "_run.log"))
  cat("Running ", row$id, "; log: ", log, "\n", sep = "")
  code <- system2(file.path(R.home("bin"), "Rscript"),
                  shQuote(file.path("validation", paste0(row$id, ".R"))), stdout = log, stderr = log)
  status[[row$id]] <- data.frame(dataset = row$id,
                                 status = if (code == 0L) "completed" else "failed", exit = code)
  utils::write.csv(do.call(rbind, status), file.path(out, "run_status.csv"), row.names = FALSE)
}
Sys.unsetenv("GAITR_VALIDATION_DATASET")
validation_finish()
if (any(vapply(status, function(x) x$status != "completed", TRUE))) quit(status = 1L)
