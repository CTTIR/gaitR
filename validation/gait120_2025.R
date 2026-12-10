# Reading OpenSim files (TRC markers, MOT joint angles) of a large dataset
#
# Data: Gait120: Comprehensive Human Locomotion and Electromyography Dataset.
# figshare (2025), doi:10.6084/m9.figshare.27677016 (CC BY 4.0; S. Koo et al.).
# 120 healthy adults; Plug-in Gait markers at 100 Hz exported as one TRC file
# per step and OpenSim joint angles as MOT, for level walking, ramps, stairs and
# sit to stand. Only subjects S011 to S020 and S111 to S120 (2 of 12 archives)
# are used. There are no reference events: the script checks that every file is
# read, that its axes are recognised and, for level walking, that foot strikes
# are found in the single-step windows.
#   Rscript validation/gait120_2025.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- validation_data_dir("gait120")
out <- validation_output()
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  dir.create(dir, recursive = TRUE)
  for (id in c("53167643", "53167679")) {
    zip <- file.path(dir, paste0(id, ".zip"))
    utils::download.file(paste0("https://ndownloader.figshare.com/files/", id), zip, mode = "wb")
    utils::unzip(zip, exdir = dir)
    unlink(zip)
  }
}
files <- list.files(dir, "[.](trc|mot)$", recursive = TRUE, full.names = TRUE)
one <- function(f) {
  rel <- sub(paste0("^", dir, "/"), "", f)
  parts <- strsplit(rel, "/")[[1]]
  row <- data.frame(trial_id = validation_trial_id(f), subject = parts[1], kind = parts[2], task = tolower(gsub("([a-z])([A-Z])", "\\1 \\2", parts[3])),
                    format = tolower(tools::file_ext(f)), ok = FALSE, frames = NA_integer_,
                    vertical = NA_character_, foot_strikes = NA_integer_, error = "")
  x <- tryCatch(suppressMessages(gait_read(f)), error = function(e) e)
  if (inherits(x, "error")) {
    row$error <- conditionMessage(x)
    return(row)
  }
  row$ok <- TRUE
  row$frames <- gait_n_frames(x)
  if (row$format == "trc") {
    ax <- tryCatch(gait_axes(x), error = function(e) NULL)
    row$vertical <- if (is.null(ax)) NA_character_ else ax$vertical
    if (row$task == "level walking") {
      e <- tryCatch(suppressMessages(suppressWarnings(gait_detect_events(x))), error = function(e) NULL)
      row$foot_strikes <- if (is.null(e)) 0L else sum(e$events$type == "foot_strike")
    }
  }
  row
}
res <- do.call(rbind, validation_lapply(files, one,
                                         mc.cores = validation_workers()))
utils::write.csv(res, file.path(out, "gait120_2025_files.csv"), row.names = FALSE)
summ <- do.call(rbind, lapply(split(res, list(res$format, res$task), drop = TRUE), function(d) {
  data.frame(format = d$format[1], task = d$task[1], files = nrow(d), read = sum(d$ok),
             median_frames = stats::median(d$frames, na.rm = TRUE),
             vertical = paste(names(table(d$vertical)), collapse = ","),
             with_foot_strike = if (all(is.na(d$foot_strikes))) NA_integer_ else
               sum(d$foot_strikes > 0, na.rm = TRUE))
}))
utils::write.csv(summ, file.path(out, "gait120_2025_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
if (any(!res$ok)) print(utils::head(res[!res$ok, c("subject", "task", "error")], 10))

validation_finish()
