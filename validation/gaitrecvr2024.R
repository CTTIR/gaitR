# Validation of gait event detection against manually checked events
#
# Data: Simonlehner M, Dumphart B, Horsak B, et al. (2024). GaitRec-VR: 3D gait
# analysis for walking overground with and without a head-mounted display in
# virtual reality. Phaidra, https://phaidra.ustp.at/o:5587 (CC BY 4.0).
# 20 healthy adults, Vicon (Plug-in Gait), 150 Hz; condition A = real
# laboratory, B to D = virtual replicas of it. The gait events in the C3D
# files were checked by hand and serve as reference.
#   Rscript validation/gaitrecvr2024.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "gaitrecvr2024")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  dir.create(dir, recursive = TRUE)
  zip <- file.path(dir, "GaitRec-VR.zip")
  utils::download.file("https://phaidra.ustp.at/api/object/o:5587/download", zip, mode = "wb")
  utils::unzip(zip, exdir = dir)
  unlink(zip)
}
files <- list.files(dir, "^Dynamic.*[.]c3d$", recursive = TRUE, full.names = TRUE)
res <- do.call(rbind, parallel::mclapply(files, compare_trial,
                                         mc.cores = max(1L, parallel::detectCores() - 2L)))
res$subject <- basename(dirname(res$file))
res$condition <- ifelse(substr(basename(res$file), 8, 8) == "A", "real", "VR")
res$file <- basename(res$file)
utils::write.csv(res, file.path(out, "gaitrecvr2024_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "condition"))
utils::write.csv(summ, file.path(out, "gaitrecvr2024_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(paste(res$subject, res$file))),
    " subjects:", length(unique(res$subject)), "\n")
writeLines(markdown_table(summ))
