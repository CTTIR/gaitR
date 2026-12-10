# Validation of gait event detection against manually labelled events
#
# Data: Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at
# different walking speeds established on injury-free adult participants.
# Scientific Data 6:111. doi:10.1038/s41597-019-0124-4. figshare 7734767
# (CC BY 4.0). 50 adults, five speed conditions (C1 0-0.4 m/s, C2 0.4-0.8,
# C3 0.8-1.2, C4 self-selected, C5 fast), Qualisys C3D, ISB marker set.
#
# The data are downloaded on demand into validation/data/ (not in the
# repository). Run from the package root:
#   Rscript validation/schreiber2019.R
# Results: validation/output/schreiber2019_*.csv and a summary on screen.
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- validation_data_dir("schreiber2019")
out <- validation_output()
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(file.path(dir, "c3d"))) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  zip <- file.path(dir, "schreiber.zip")
  options(timeout = 3600)
  utils::download.file("https://ndownloader.figshare.com/files/22295019", zip, mode = "wb")
  utils::unzip(zip, exdir = dir)
  file.rename(file.path(dir, "A multimodal dataset of human gait at different walking speeds"),
              file.path(dir, "c3d"))
  unlink(zip)
}
files <- list.files(file.path(dir, "c3d"), "[.]c3d$", recursive = TRUE, full.names = TRUE)
files <- files[grepl("_C[1-5]_", basename(files))]
cat(length(files), "trials\n")

# The threshold of the "velocity" method (0.35 x walking speed) was chosen on
# subjects 2014001-2014025 ("tuning"); subjects 2014026-2014050 ("test") were
# not used for any choice. Events within 0.1 s of the start or end of a trial
# are excluded: each trial holds about one stride and contacts at the very
# edge cannot be detected by any method that needs data on both sides.
#
# Each file event is matched to the nearest detected event of the same side
# and type within 150 ms. Detected events without a file event within the
# labelled window count as extra detections.
one <- function(f) {
  res <- compare_trial(f)
  if (is.null(res)) return(NULL)
  res$subject <- basename(dirname(f))
  subj <- as.integer(substr(res$subject, 5, 7))
  res$set <- ifelse(subj <= 25, "tuning", "test")
  res$condition <- sub(".*_(C[1-5])_.*", "\\1", basename(f))
  res$file <- basename(f)
  res
}
res <- do.call(rbind, validation_lapply(files, one, mc.cores = validation_workers()))
utils::write.csv(res, file.path(out, "schreiber2019_events.csv"), row.names = FALSE)

res$condition_all <- "all"
summarise <- function(res, by) {
  z <- summarise_events(res, by)
  names(z)[names(z) == by[4]] <- "condition"
  z
}
summ <- rbind(summarise(res, c("set", "method", "type", "condition")),
              summarise(res, c("set", "method", "type", "condition_all")))
summ <- summ[order(summ$set, summ$type, summ$method, summ$condition), ]
rownames(summ) <- NULL
utils::write.csv(summ, file.path(out, "schreiber2019_summary.csv"), row.names = FALSE)
print(summ[summ$set == "test", -1], row.names = FALSE)

validation_finish()
