# Validation of gait event detection on level and ramp walking
#
# Data: Vielemeyer J, et al. Dataset ramp walking. figshare (2026),
# doi:10.6084/m9.figshare.29300888 (version 2, CC BY 4.0). 13 adults walking
# on the level and up and down ramps of 10 and 7.5 degrees with different
# shoes, Vicon at 200 Hz with three force plates in the walkway; the gait
# events stored in the C3D files serve as reference.
#   Rscript validation/vielemeyer2026.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "vielemeyer2026")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  dir.create(dir, recursive = TRUE)
  fl <- jsonlite::fromJSON("https://api.figshare.com/v2/articles/29300888/files?page_size=100")
  fl <- fl[fl$id >= 59344940 & fl$id <= 59345000, ]   # the C3D archives
  for (i in seq_len(nrow(fl))) {
    zip <- file.path(dir, fl$name[i])
    utils::download.file(fl$download_url[i], zip, mode = "wb")
    utils::unzip(zip, exdir = dir)
    unlink(zip)
  }
}
files <- list.files(dir, "[.]c3d$", recursive = TRUE, full.names = TRUE)
files <- files[!grepl("static", files, ignore.case = TRUE)]
res <- do.call(rbind, parallel::mclapply(files, compare_trial,
                                         mc.cores = max(1L, parallel::detectCores() - 2L)))
res$condition <- basename(dirname(res$file))
res$surface <- ifelse(grepl("^level", res$condition), "level",
                      ifelse(grepl("up$", res$condition), "ramp up", "ramp down"))
res$file <- basename(res$file)
utils::write.csv(res, file.path(out, "vielemeyer2026_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "surface"))
utils::write.csv(summ, file.path(out, "vielemeyer2026_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(paste(res$condition, res$file))), "\n")
writeLines(markdown_table(summ))
