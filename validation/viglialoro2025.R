# Validation of gait event detection in Parkinson's disease
#
# Data: Viglialoro RM, et al. (2025). Dataset on gait analysis of Parkinsonian
# subjects: effect of Nordic walking. Scientific Data 12:1937.
# doi:10.1038/s41597-025-06209-9. figshare 29371769 (CC BY 4.0).
# 24 people with Parkinson's disease (Nordic walking or traditional training),
# three walking trials before and after training; Vicon Nexus 2.16 at 100 Hz,
# two AMTI force plates at 1000 Hz. Events in the C3D files were detected by
# Nexus and refined by experts against video and force plates.
#
# Two references are used: the curated events in the files and events derived
# by gait_events_forceplate() (only clean single-foot plate contacts).
# Nothing was tuned on these data.
#   Rscript validation/viglialoro2025.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "viglialoro2025")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!length(list.files(dir, "[.]c3d$", recursive = TRUE))) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  zip <- file.path(dir, "data.zip")
  options(timeout = 3600)
  utils::download.file("https://ndownloader.figshare.com/files/55530800", zip, mode = "wb")
  utils::unzip(zip, exdir = dir)
  unlink(zip)
}
files <- list.files(dir, "_T[1-3]_c3d[.]c3d$", recursive = TRUE, full.names = TRUE)
cat(length(files), "walking trials\n")
cores <- max(1L, parallel::detectCores() - 2L)
res <- do.call(rbind, lapply(c("file", "forceplate"), function(ref) {
  do.call(rbind, parallel::mclapply(files, compare_trial, reference = ref, mc.cores = cores))
}))
res$group <- ifelse(grepl("Group_Study", res$file), "Nordic walking", "traditional")
res$phase <- ifelse(grepl("_Pre_", res$file), "pre", "post")
res$subject <- sub(".*/(ID[0-9]+)/.*", "\\1", res$file)
res$file <- basename(res$file)
utils::write.csv(res, file.path(out, "viglialoro2025_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "reference"))
utils::write.csv(summ, file.path(out, "viglialoro2025_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(res$file)), " subjects:", length(unique(res$subject)), "\n")
writeLines(markdown_table(summ))
