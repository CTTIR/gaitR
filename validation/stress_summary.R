# Classify saved stress issues without re-reading recordings or hiding severity.
# GAITR_VALIDATION_OUTPUT=/path/to/stress-run Rscript validation/stress_summary.R
classify_stress_issues <- function(issues) {
  if (!nrow(issues)) return(issues)
  static <- grepl("static|calib|standing", issues$file, ignore.case = TRUE)
  issues$task_source <- ifelse(static, "Explicit static/calibration/standing filename", "")
  protocols <- utils::read.csv(file.path("validation", "static-protocols.csv"))
  for (i in seq_len(nrow(protocols))) {
    hit <- issues$dataset == protocols$dataset[i] &
      grepl(protocols$pattern[i], basename(issues$file), ignore.case = TRUE)
    static[hit] <- TRUE
    issues$task_source[hit] <- protocols$source[i]
  }
  unloaded <- grepl("No loaded force plates", issues$message)
  missing_for_static <- static & grepl("No foot strike/foot off events|Could not locate the pelvis|No heel or toe point|No complete segments|No marker or keypoint", issues$message)
  missing_units <- grepl("Unknown (force|moment) unit", issues$message)
  missing_markers <- grepl("No heel or toe point found", issues$message)
  issues$classification <- ifelse(unloaded, "no_clean_plate_contact",
    ifelse(missing_for_static, "static_task_not_supported",
    ifelse(missing_units, "force_or_moment_units_unverified",
    ifelse(missing_markers, "incomplete_foot_marker_set",
    ifelse(issues$kind == "flag", paste0("plausibility_", issues$step), issues$kind)))))
  issues$disposition <- ifelse(unloaded | missing_for_static,
    "Expected limitation for this recording/task; retained in attempted denominator",
    ifelse(missing_units, "Review required; dimensional force interpretation is unverified",
    ifelse(issues$kind == "flag", "Review required; numerical plausibility flag",
    ifelse(issues$kind == "warning", "Review required; processing warning", "Unresolved failure"))))
  issues
}

if (sys.nframe() == 0L) {
  source(file.path("validation", "R", "runtime.R"))
  out <- validation_output()
  issues <- classify_stress_issues(utils::read.csv(file.path(out, "stress_issues.csv")))
  files <- utils::read.csv(file.path(out, "stress_files.csv"))
  summary <- do.call(rbind, lapply(split(issues, issues[c("dataset", "classification", "disposition")]), function(d) {
    if (!nrow(d)) return(NULL)
    data.frame(dataset = d$dataset[1], classification = d$classification[1],
      disposition = d$disposition[1], issues = nrow(d), files = length(unique(d$file)))
  }))
  datasets <- do.call(rbind, lapply(split(files, files$dataset), function(d) {
    i <- issues[issues$dataset == d$dataset[1], ]
    data.frame(dataset = d$dataset[1], attempted_files = nrow(d),
      read_files = sum(!is.na(d$frames)),
      files_with_errors = length(unique(i$file[i$kind == "error"])),
      files_with_warnings = length(unique(i$file[i$kind == "warning"])),
      files_with_flags = length(unique(i$file[i$kind == "flag"])),
      unresolved_failure_files = length(unique(i$file[i$disposition == "Unresolved failure"])),
      unverified_force_unit_files = length(unique(i$file[i$classification == "force_or_moment_units_unverified"])))
  }))
  utils::write.csv(issues, file.path(out, "stress_dispositions.csv"), row.names = FALSE)
  utils::write.csv(summary, file.path(out, "stress_issue_summary.csv"), row.names = FALSE)
  utils::write.csv(datasets, file.path(out, "stress_dataset_summary.csv"), row.names = FALSE)
  units <- issues[issues$classification == "force_or_moment_units_unverified", ]
  if (nrow(units)) {
    units$quantity <- sub('.*Unknown (force|moment) unit.*', '\\1', units$message)
    units$observed_unit <- sub('.*unit "([^"]*)".*', '\\1', units$message)
    unit_summary <- do.call(rbind, lapply(split(units, units[c("dataset", "quantity", "observed_unit")]), function(d) {
      if (!nrow(d)) return(NULL)
      data.frame(dataset = d$dataset[1], quantity = d$quantity[1], observed_unit = d$observed_unit[1],
        files = length(unique(d$file)), warnings = nrow(d))
    }))
    utils::write.csv(unit_summary, file.path(out, "stress_unit_summary.csv"), row.names = FALSE)
  }
  print(datasets, row.names = FALSE)
}
