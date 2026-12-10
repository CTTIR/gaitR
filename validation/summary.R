# One table over all datasets: agreement of each event method with the
# reference of each dataset, pooled over conditions (from the event files the
# dataset scripts write to validation/output/).
#   Rscript validation/summary.R
out <- file.path("validation", "output")
sets <- list(
  schreiber2019 = c("Schreiber 2019", "healthy, 5 speeds (test subjects)", "file (manual)"),
  vancriekinge2023 = c("Van Criekinge 2023", "healthy and stroke", "file (checked)"),
  gaitrecvr2024 = c("GaitRec-VR 2024", "healthy, real and VR", "file (manual)"),
  vielemeyer2026 = c("Vielemeyer 2026", "healthy, level and ramps", "file (FP and video)"),
  viglialoro2025 = c("Viglialoro 2025", "Parkinson's disease", "file (checked)"),
  bertaux2022 = c("Bertaux 2022", "hip osteoarthritis", "file (algorithmic)"),
  samala2024 = c("Samala 2024", "transtibial prosthesis", "force plates"),
  fukuchi2018_events_forceplate = c("Fukuchi 2018", "healthy, overground and treadmill", "force plates"),
  vanderzee2022 = c("van der Zee 2022", "healthy, treadmill", "force plates")
)
rows <- list()
for (id in names(sets)) {
  f <- file.path(out, paste0(if (grepl("_events", id)) id else paste0(id, "_events"), ".csv"))
  if (!file.exists(f)) next
  d <- utils::read.csv(f)
  # Schreiber: only the test subjects (the velocity threshold was chosen on the others)
  if ("set" %in% names(d)) d <- d[d$set != "tuning", ]
  if (!"reference" %in% names(d)) d$reference <- "file"
  for (rf in unique(d$reference)) for (m in unique(d$method)) for (ty in c("foot_strike", "foot_off")) {
    sel <- d$reference == rf & d$method == m & d$type == ty
    e <- d$error[sel]
    ok <- e[!is.na(e)] * 1000
    rows[[length(rows) + 1L]] <- data.frame(
      dataset = sets[[id]][1], population = sets[[id]][2],
      reference = if (rf == "forceplate") "force plates" else sets[[id]][3],
      trials = length(unique(if ("subject" %in% names(d)) paste(d$subject, d$file)[sel] else d$file[sel])),
      method = m, event = sub("_", " ", ty), n = length(e),
      detected_pct = round(100 * mean(!is.na(e)), 1), bias_ms = round(mean(ok), 1),
      sd_ms = round(stats::sd(ok), 1), mae_ms = round(mean(abs(ok)), 1),
      within_20ms_pct = round(100 * mean(abs(ok) <= 20), 1))
  }
}
res <- do.call(rbind, rows)
utils::write.csv(res, file.path(out, "summary_all.csv"), row.names = FALSE)
for (m in c("velocity", "zeni", "oconnor")) {
  cat("\n", m, "\n", sep = "")
  s <- res[res$method == m, ]
  writeLines(sprintf("| %s | %s | %s | %s | %d | %.1f | %+.1f | %.1f | %.1f | %.1f |", s$dataset,
                     s$population, s$reference, s$event, s$n, s$detected_pct, s$bias_ms, s$sd_ms,
                     s$mae_ms, s$within_20ms_pct))
}
