# Generate exact denominators and participant summaries from event-level results.
# GAITR_VALIDATION_OUTPUT=/path/to/run Rscript validation/summary.R
source(file.path("validation", "R", "helpers.R"))
out <- validation_output()
sets <- list(
  schreiber2019 = c("Schreiber 2019", "healthy, 5 speeds (test subjects)", "file (manual)"),
  vancriekinge2023 = c("Van Criekinge 2023", "healthy and stroke", "file (checked)"),
  gaitrecvr2024 = c("GaitRec-VR 2024", "healthy, real and VR", "file (manual)"),
  vielemeyer2026 = c("Vielemeyer 2026", "healthy, level and ramps", "file (plates and video)"),
  viglialoro2025 = c("Viglialoro 2025", "Parkinson's disease", "file (checked)"),
  bertaux2022 = c("Bertaux 2022", "hip osteoarthritis", "file (algorithmic)"),
  samala2024 = c("Samala 2024", "transtibial prosthesis", "force plates"),
  fukuchi2018_events_forceplate = c("Fukuchi 2018", "healthy, overground and treadmill", "force plates"),
  vanderzee2022 = c("van der Zee 2022", "healthy, treadmill", "force plates")
)
source(file.path("validation", "R", "reporting.R"))
rows <- subjects <- list()
for (id in names(sets)) {
  filename <- paste0(if (grepl("_events", id)) id else paste0(id, "_events"), ".csv")
  f <- file.path(out, filename)
  if (!file.exists(f)) next
  d <- utils::read.csv(f, stringsAsFactors = FALSE)
  if ("set" %in% names(d)) d <- d[d$set != "tuning", ]
  report <- report_event_subset(d, id, sets[[id]][1], sets[[id]][2], sets[[id]][3])
  rows[[id]] <- report$summary
  subjects[[id]] <- report$participants
}
res <- do.call(rbind, rows)
if (is.null(res)) stop("No event results found in ", out)
utils::write.csv(res, file.path(out, "summary_all.csv"), row.names = FALSE)
utils::write.csv(do.call(rbind, subjects), file.path(out, "summary_participants.csv"), row.names = FALSE)
cat("Generated ", nrow(res), " dataset/reference/method/event summaries.\n", sep = "")
print(res[res$method == "velocity", c("dataset", "reference", "event", "trials", "participants", "n", "n_missed", "mae_ms")], row.names = FALSE)
