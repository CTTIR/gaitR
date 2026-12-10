# Hash the non-C3D inputs used to define subgroups and force comparisons.
if (!exists("validation_output", mode = "function")) source(file.path("validation", "R", "runtime.R"))
inventory_auxiliary <- function(datasets = c("fukuchi2018", "samala2024", "vanderzee2022")) {
  files <- character()
  if ("fukuchi2018" %in% datasets) files <- c(files,
    list.files(validation_data_dir("fukuchi2018"), "grf[.]txt$", recursive = TRUE, full.names = TRUE),
    file.path(validation_data_dir("fukuchi2018"), "c3d_with_events", "WBDSinfo.csv"))
  if ("samala2024" %in% datasets) files <- c(files,
    file.path(validation_data_dir("samala2024"), "Participant_information.xlsx"))
  if ("vanderzee2022" %in% datasets) files <- c(files,
    file.path(validation_data_dir("vanderzee2022"), "trial_look_up.xlsx"))
  files <- files[file.exists(files)]
  hashes <- if (validation_workers() > 1L) parallel::mclapply(files,
    function(f) digest::digest(file = f, algo = "sha256"), mc.cores = validation_workers()) else
    lapply(files, function(f) digest::digest(file = f, algo = "sha256"))
  res <- data.frame(input_id = validation_trial_id(files), bytes = file.info(files)$size,
                     sha256 = as.character(unlist(hashes)), stringsAsFactors = FALSE)
  utils::write.csv(res, file.path(validation_output(), "auxiliary_inputs.csv"), row.names = FALSE)
  cat("Recorded", nrow(res), "auxiliary input checksums\n")
  invisible(res)
}
if (sys.nframe() == 0L) inventory_auxiliary()
