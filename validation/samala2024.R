# Validation of gait event detection in people with a transtibial prosthesis
#
# Data: Samala M, et al. (2024). A dataset of optical camera and IMU sensor
# derived kinematics of thirty transtibial prosthesis wearers. figshare,
# doi:10.6084/m9.figshare.25698006 (CC BY 4.0). 30 adults, five overground
# walking trials each, motion capture at 200 Hz with two force plates (C3D
# type 4); markers HEEL_L/R and MTH1_L/R.
#
# Reference: the contacts on the force plates from gait_events_forceplate()
# (20 N); results per limb (prosthetic or intact).
#   Rscript validation/samala2024.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "samala2024")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  dir.create(dir, recursive = TRUE)
  fl <- jsonlite::fromJSON("https://api.figshare.com/v2/articles/25698006/files?page_size=100")
  for (i in seq_len(nrow(fl))) {
    dest <- file.path(dir, gsub(" ", "_", fl$name[i]))
    utils::download.file(fl$download_url[i], dest, mode = "wb")
    if (grepl("[.]zip$", dest)) {
      utils::unzip(dest, exdir = dir)
      unlink(c(dest, file.path(dir, "__MACOSX")), recursive = TRUE)
    }
  }
}
files <- list.files(dir, "Walking[0-9][.]c3d$", recursive = TRUE, full.names = TRUE)
info <- as.data.frame(readxl::read_excel(file.path(dir, "Participant_information.xlsx"), skip = 2))
amp <- stats::setNames(tolower(trimws(info[[7]])), trimws(info[[1]]))
res <- do.call(rbind, parallel::mclapply(files, compare_trial, reference = "forceplate",
                                         mc.cores = max(1L, parallel::detectCores() - 2L)))
res$subject <- basename(dirname(res$file))
res$limb <- ifelse(res$side == amp[res$subject], "prosthetic", "intact")
res$file <- basename(res$file)
utils::write.csv(res, file.path(out, "samala2024_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "limb"))
utils::write.csv(summ, file.path(out, "samala2024_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(res$file)), " subjects:", length(unique(res$subject)), "\n")
writeLines(markdown_table(summ))
