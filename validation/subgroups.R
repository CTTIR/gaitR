# Preserve clinically relevant conditions instead of relying on pooled averages.
# GAITR_VALIDATION_OUTPUT=/path/to/run Rscript validation/subgroups.R
source(file.path("validation", "R", "reporting.R"))
out <- validation_output()
meta <- utils::read.csv(file.path(out, "summary_all.csv"))
strata <- c(schreiber2019 = "condition", vancriekinge2023 = "group",
  gaitrecvr2024 = "condition", vielemeyer2026 = "surface", bertaux2022 = "group",
  samala2024 = "limb", fukuchi2018_events_forceplate = "setting", vanderzee2022 = "speed")
rows <- subjects <- list()
for (id in names(strata)) {
  filename <- paste0(if (grepl("_events", id)) id else paste0(id, "_events"), ".csv")
  d <- utils::read.csv(file.path(out, filename), stringsAsFactors = FALSE)
  if ("set" %in% names(d)) d <- d[d$set != "tuning", ]
  field <- strata[[id]]
  info <- meta[meta$dataset_id == id, ][1, ]
  file_info <- meta[meta$dataset_id == id & meta$reference_source == "file", ]
  reference_label <- if (nrow(file_info)) file_info$reference[1] else info$reference[1]
  d[[field]][is.na(d[[field]]) | !nzchar(d[[field]])] <- "unknown"
  for (level in unique(d[[field]])) {
    selected <- d[d[[field]] == level & !is.na(d[[field]]), ]
    report <- report_event_subset(selected, id, info$dataset, info$population,
                                   reference_label)
    report$summary$stratum <- field
    report$summary$condition <- level
    report$participants$stratum <- field
    report$participants$condition <- level
    rows[[length(rows) + 1L]] <- report$summary
    subjects[[length(subjects) + 1L]] <- report$participants
  }
}
utils::write.csv(do.call(rbind, rows), file.path(out, "summary_subgroups.csv"), row.names = FALSE)
utils::write.csv(do.call(rbind, subjects), file.path(out, "subgroup_participants.csv"), row.names = FALSE)
cat("Generated subgroup summaries with participant bootstrap intervals\n")
