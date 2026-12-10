# Validation of force plate processing and gait events on overground and
# treadmill walking
#
# Data: Fukuchi CA, Fukuchi RK, Duarte M (2018). A public data set of
# overground and treadmill walking kinematics and kinetics in healthy
# individuals. PeerJ 6:e4640. doi:10.7717/peerj.4640. figshare 5722711
# (CC BY 4.0). Young and older adults (51 in the release, 42 in the paper);
# overground at three speeds over two Kistler plates (C3D force platform type
# 3) and treadmill at eight speeds on an instrumented dual-belt treadmill (type
# 4 with calibration matrix), 150 Hz.
#
# 1. Force plates: ground reaction force and centre of pressure from
#    gait_forceplates() against those exported by the authors from Visual3D
#    (*grf.txt). Visual3D zeroed the overground plates but not the treadmill
#    belts, so the treadmill is compared with zero = "none".
# 2. Gait events: the methods against the heel strike and toe off events in
#    the C3D files.
#   Rscript validation/fukuchi2018.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "fukuchi2018")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!dir.exists(dir)) {
  options(timeout = 7200)
  for (p in list(c("12403928", "c3d_with_events"), c("68194516", "ascii"))) {
    dir.create(file.path(dir, p[2]), recursive = TRUE)
    zip <- file.path(dir, paste0(p[2], ".zip"))
    utils::download.file(paste0("https://ndownloader.figshare.com/files/", p[1]), zip, mode = "wb")
    utils::unzip(zip, exdir = file.path(dir, p[2]))
    unlink(zip)
  }
}
cores <- max(1L, parallel::detectCores() - 2L)
c3d <- list.files(file.path(dir, "c3d_with_events"), "walk.*[.]c3d$", full.names = TRUE)
grf_dir <- dirname(list.files(file.path(dir, "ascii"), "grf[.]txt$", recursive = TRUE,
                              full.names = TRUE)[1])

# 1. force plates
plate_cmp <- function(f) {
  id <- sub("[.]c3d$", "", basename(f))
  g <- file.path(grf_dir, paste0(id, "grf.txt"))
  if (!file.exists(g)) return(NULL)
  x <- tryCatch(suppressMessages(gait_read_c3d(f)), error = function(e) NULL)
  if (is.null(x)) return(NULL)
  tm <- grepl("walkT", id)
  fp <- gait_forceplates(x, zero = if (tm) "none" else "unloaded")
  ref <- utils::read.delim(g)
  do.call(rbind, lapply(fp, function(p) {
    i <- p$plate
    rf <- cbind(ref[[paste0("Fx", i)]], ref[[paste0("Fy", i)]], ref[[paste0("Fz", i)]])
    rc <- cbind(ref[[paste0("COPx", i)]], ref[[paste0("COPy", i)]], ref[[paste0("COPz", i)]])
    n <- min(nrow(rf), nrow(p$force))
    ld <- which(abs(rf[seq_len(n), 2]) > 200 & is.finite(p$cop[seq_len(n), 1]))
    if (!length(ld) || is.null(p$cop)) return(NULL)
    df <- sqrt(rowSums((p$force[ld, ] - rf[ld, ])^2))
    dc <- sqrt(rowSums((p$cop[ld, ] - rc[ld, ])^2))
    data.frame(file = id, setting = if (tm) "treadmill" else "overground", plate = i,
               type = p$type, n = length(ld), force_med = stats::median(df),
               force_p95 = stats::quantile(df, 0.95), cop_med = stats::median(dc),
               cop_p95 = stats::quantile(dc, 0.95))
  }))
}
pl <- do.call(rbind, parallel::mclapply(c3d, plate_cmp, mc.cores = cores))
utils::write.csv(pl, file.path(out, "fukuchi2018_plates.csv"), row.names = FALSE)
ps <- do.call(rbind, lapply(split(pl, pl$setting), function(d) data.frame(
  setting = d$setting[1], type = paste(unique(d$type), collapse = ","), trials = length(unique(d$file)),
  samples = sum(d$n), force_med_N = round(stats::median(d$force_med), 2),
  force_p95_N = round(stats::quantile(d$force_p95, 0.95), 2),
  cop_med_mm = round(stats::median(d$cop_med), 2), cop_p95_mm = round(stats::quantile(d$cop_p95, 0.95), 2))))
utils::write.csv(ps, file.path(out, "fukuchi2018_plates_summary.csv"), row.names = FALSE)
print(ps, row.names = FALSE)

# 2. gait events: once against all reference events, once without those that
# cannot be right (swing or stance shorter than 250 ms, see plausible_reference())
ref_check <- do.call(rbind, parallel::mclapply(c3d, function(f) {
  x <- tryCatch(suppressMessages(gait_read_c3d(f)), error = function(e) NULL)
  if (is.null(x)) return(NULL)
  r <- x$events[x$events$type %in% c("foot_strike", "foot_off"), ]
  p <- plausible_reference(r)
  data.frame(file = basename(f), n = nrow(r), implausible = attr(p, "n_implausible"))
}, mc.cores = cores))
cat(sprintf("reference events: %d, implausible: %d (%.1f%%) in %d of %d trials\n",
            sum(ref_check$n), sum(ref_check$implausible),
            100 * sum(ref_check$implausible) / sum(ref_check$n),
            sum(ref_check$implausible > 0), nrow(ref_check)))
utils::write.csv(ref_check, file.path(out, "fukuchi2018_reference_check.csv"), row.names = FALSE)
for (clean in c(FALSE, TRUE)) {
  res <- do.call(rbind, parallel::mclapply(c3d, compare_trial, plausible_only = clean,
                                           mc.cores = cores))
  res$setting <- ifelse(grepl("walkT", res$file), "treadmill", "overground")
  res$file <- basename(res$file)
  tag <- if (clean) "_plausible" else ""
  utils::write.csv(res, file.path(out, paste0("fukuchi2018_events", tag, ".csv")), row.names = FALSE)
  summ <- summarise_events(res, c("method", "type", "setting"))
  utils::write.csv(summ, file.path(out, paste0("fukuchi2018_summary", tag, ".csv")), row.names = FALSE)
  cat(if (clean) "\nplausible reference events only" else "\nall reference events",
      "- trials:", length(unique(res$file)), "\n")
  writeLines(markdown_table(summ))
}

# 3. gait events against the contacts on the force plates (gait_events_forceplate(),
# 20 N; the plate signals are checked against Visual3D in part 1)
res <- do.call(rbind, parallel::mclapply(c3d, compare_trial, reference = "forceplate",
                                         mc.cores = cores))
res$setting <- ifelse(grepl("walkT", res$file), "treadmill", "overground")
res$file <- basename(res$file)
utils::write.csv(res, file.path(out, "fukuchi2018_events_forceplate.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "setting"))
utils::write.csv(summ, file.path(out, "fukuchi2018_summary_forceplate.csv"), row.names = FALSE)
cat("\nforce plate reference - trials:", length(unique(res$file)), "\n")
writeLines(markdown_table(summ))
