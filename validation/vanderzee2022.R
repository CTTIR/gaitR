# Validation of gait event detection on an instrumented treadmill
#
# Data: van der Zee TJ, Mundinger EM, Kuo AD (2022). A biomechanics dataset of
# healthy human walking at various speeds, step lengths and step widths.
# Scientific Data 9:704. doi:10.1038/s41597-022-01817-1. figshare collection
# 5897423 (Level 1 C3D, CC0). 10 adults, 33 conditions of 60 s each on a
# dual-belt treadmill with one force plate per belt (C3D type 4), markers at
# 120 Hz (heel LCAL/RCAL, toe L5TH/R5TH).
#
# Reference: the contacts on the belts from gait_events_forceplate() (20 N).
# On the treadmill the velocity method works on the trial with the belt
# movement added back (gait_treadmill_to_overground()).
#   Rscript validation/vanderzee2022.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "vanderzee2022")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  dir.create(dir, recursive = TRUE)
  zip <- file.path(dir, "level1.zip")
  utils::download.file("https://ndownloader.figshare.com/files/35020438", zip, mode = "wb")
  utils::unzip(zip, exdir = dir)
  unlink(zip)
  utils::download.file("https://ndownloader.figshare.com/files/35016340",
                       file.path(dir, "trial_look_up.xlsx"), mode = "wb")
}
files <- list.files(dir, "^p[0-9]+_trial[0-9]+[.]c3d$", recursive = TRUE, full.names = TRUE)
look <- as.data.frame(readxl::read_excel(file.path(dir, "trial_look_up.xlsx")))
names(look)[1:3] <- c("trial", "speed", "condition")
res <- do.call(rbind, parallel::mclapply(files, compare_trial, reference = "forceplate",
                                         mc.cores = max(1L, parallel::detectCores() - 2L)))
res$file <- basename(res$file)
tn <- as.integer(sub("^p[0-9]+_trial([0-9]+)[.]c3d$", "\\1", res$file))
res$speed <- paste(look$speed[match(tn, look$trial)], "m/s")
utils::write.csv(res, file.path(out, "vanderzee2022_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "speed"))
utils::write.csv(summ, file.path(out, "vanderzee2022_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(res$file)), "\n")
writeLines(markdown_table(summ))

# Belt speed estimated by gait_treadmill_to_overground() against the set speed
# of the treadmill, and walking speed from gait_spatiotemporal()
bs <- do.call(rbind, parallel::mclapply(files, function(f) {
  x <- tryCatch(suppressMessages(gait_read_c3d(f)), error = function(e) NULL)
  if (is.null(x) || !isTRUE(gait_axes(x)$treadmill)) return(NULL)
  est <- tryCatch(gait_treadmill_to_overground(x)$meta$treadmill_speed, error = function(e) NA_real_)
  st <- tryCatch(suppressMessages(gait_spatiotemporal(gait_cycles(gait_detect_events(x)))),
                 error = function(e) NULL)
  tn <- as.integer(sub("^p[0-9]+_trial([0-9]+)[.]c3d$", "\\1", basename(f)))
  data.frame(file = basename(f), set = look$speed[match(tn, look$trial)], estimated = est,
             walking = if (is.null(st)) NA_real_ else stats::median(st$speed, na.rm = TRUE))
}, mc.cores = max(1L, parallel::detectCores() - 2L)))
utils::write.csv(bs, file.path(out, "vanderzee2022_belt_speed.csv"), row.names = FALSE)
bss <- do.call(rbind, lapply(split(bs, bs$set), function(d) data.frame(
  set_m_s = d$set[1], trials = nrow(d),
  belt_estimate = sprintf("%.3f (%.3f to %.3f)", stats::median(d$estimated, na.rm = TRUE),
                          min(d$estimated, na.rm = TRUE), max(d$estimated, na.rm = TRUE)),
  walking_speed = sprintf("%.3f", stats::median(d$walking, na.rm = TRUE)))))
print(bss, row.names = FALSE)
