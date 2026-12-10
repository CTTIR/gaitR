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
dir <- file.path("validation", "data", "schreiber2019")
out <- file.path("validation", "output")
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
match_events <- function(ref, det, tol = 0.15) {
  rows <- list()
  for (s in c("left", "right")) for (ty in c("foot_strike", "foot_off")) {
    r <- ref$time[ref$side == s & ref$type == ty]
    d <- det$time[det$side == s & det$type == ty]
    for (t in r) {
      e <- if (length(d)) d[which.min(abs(d - t))] - t else NA_real_
      if (!is.na(e) && abs(e) > tol) e <- NA_real_
      rows[[length(rows) + 1L]] <- data.frame(side = s, type = ty, ref_time = t, error = e)
    }
  }
  matched <- do.call(rbind, rows)
  lo <- min(ref$time) - tol
  hi <- max(ref$time) + tol
  inside <- det[det$time >= lo & det$time <= hi, ]
  extra <- nrow(inside) - sum(!is.na(matched$error))
  list(matched = matched, extra = max(0L, extra))
}

one <- function(f) {
  tr <- tryCatch(gait_read_c3d(f), error = function(e) NULL)
  if (is.null(tr)) return(NULL)
  ref <- tr$events[tr$events$source == "file" & tr$events$type %in% c("foot_strike", "foot_off"), ]
  tt <- gait_time(tr)
  ref <- ref[ref$time > min(tt) + 0.1 & ref$time < max(tt) - 0.1, ]
  if (!nrow(ref)) return(NULL)
  tr <- tryCatch(gait_filter(gait_fill_gaps(tr), cutoff = 6), error = function(e) tr)
  res <- list()
  for (m in c("zeni", "velocity", "oconnor")) {
    det <- tryCatch({
      x <- suppressWarnings(gait_detect_events(tr, method = m))
      x$events[x$events$source == "algorithm", ]
    }, error = function(e) NULL)
    if (is.null(det)) det <- tr$events[0, ]
    mm <- match_events(ref, det)
    subj <- as.integer(substr(basename(dirname(f)), 5, 7))
    res[[m]] <- cbind(file = basename(f), subject = basename(dirname(f)),
                      set = if (subj <= 25) "tuning" else "test",
                      condition = sub(".*_(C[1-5])_.*", "\\1", basename(f)), method = m,
                      mm$matched, extra = mm$extra)
  }
  do.call(rbind, res)
}
res <- do.call(rbind, parallel::mclapply(files, one, mc.cores = max(1L, parallel::detectCores() - 2L)))
utils::write.csv(res, file.path(out, "schreiber2019_events.csv"), row.names = FALSE)

res$condition_all <- "all"
summarise <- function(res, by) do.call(rbind, lapply(split(res, res[by], drop = TRUE),
  function(d) {
    e <- d$error[!is.na(d$error)] * 1000
    extra <- sum(d$extra[!duplicated(d$file)])
    data.frame(set = d$set[1], method = d$method[1], type = d$type[1], condition = d[[by[4]]][1],
               n_ref = nrow(d), detected_pct = round(100 * mean(!is.na(d$error)), 1),
               bias_ms = round(mean(e), 1), sd_ms = round(stats::sd(e), 1),
               mae_ms = round(mean(abs(e)), 1), within_20ms_pct = round(100 * mean(abs(e) <= 20), 1),
               extra = extra)
  }))
summ <- rbind(summarise(res, c("set", "method", "type", "condition")),
              summarise(res, c("set", "method", "type", "condition_all")))
summ <- summ[order(summ$set, summ$type, summ$method, summ$condition), ]
rownames(summ) <- NULL
utils::write.csv(summ, file.path(out, "schreiber2019_summary.csv"), row.names = FALSE)
print(summ[summ$set == "test", -1], row.names = FALSE)
