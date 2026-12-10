# Validation of gait event detection on Vicon 'Plug-in Gait' data
#
# Data: Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A
# (2023). A full-body motion capture gait dataset of 138 able-bodied adults
# across the life span and 50 stroke survivors. Scientific Data 10:852.
# doi:10.1038/s41597-023-02767-y. figshare collection 6503791; C3D files
# CC0. Vicon Nexus, full-body 'Plug-in Gait' (HEE, TOE), 100 Hz, overground
# walking at self-selected speed, gait events stored in the files.
#
# The velocity threshold was fixed on Schreiber and Moissenet (2019) before
# these data were opened; nothing was tuned here.
#   Rscript validation/vancriekinge2023.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- validation_data_dir("vancriekinge2023")
out <- validation_output()
dir.create(out, recursive = TRUE, showWarnings = FALSE)
urls <- c(healthy = "https://ndownloader.figshare.com/files/42450060",
          stroke = "https://ndownloader.figshare.com/files/42450069")
options(timeout = 3600)
for (g in names(urls)) {
  if (dir.exists(file.path(dir, g))) next
  dir.create(file.path(dir, g), recursive = TRUE)
  zip <- file.path(dir, paste0(g, ".zip"))
  utils::download.file(urls[[g]], zip, mode = "wb")
  utils::unzip(zip, exdir = file.path(dir, g))
  unlink(zip)
}
res <- list()
for (g in names(urls)) {
  files <- list.files(file.path(dir, g), "[.]c3d$", recursive = TRUE, full.names = TRUE)
  r <- do.call(rbind, validation_lapply(files, compare_trial,
                                         mc.cores = validation_workers()))
  if (is.null(r) || !nrow(r)) next
  r$group <- g
  r$subject <- basename(dirname(r$file))
  r$file <- basename(r$file)
  res[[g]] <- r
}
res <- do.call(rbind, res)
utils::write.csv(res, file.path(out, "vancriekinge2023_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "group"))
utils::write.csv(summ, file.path(out, "vancriekinge2023_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(paste(res$group, res$subject, res$file))),
    " subjects:", length(unique(paste(res$group, res$subject))), "\n")
writeLines(markdown_table(summ))

validation_finish()
