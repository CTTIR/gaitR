# Reconcile the complete input inventory with explicit event protocol attempts.
# GAITR_VALIDATION_OUTPUT=/path/to/run Rscript validation/disposition.R
source(file.path("validation", "R", "runtime.R"))
out <- validation_output()
inventory <- utils::read.csv(file.path(out, "input_inventory.csv"))
audit <- utils::read.csv(file.path(out, "trial_accounting.csv"))
attempts <- split(audit, audit$trial_id)
protocol <- c(schreiber2019 = "Conditions C1-C5 only",
  gaitrecvr2024 = "Dynamic recordings only", vielemeyer2026 = "Non-static recordings only",
  viglialoro2025 = "Walking trials T1-T3 only", bertaux2022 = "gait<number>.c3d recordings only",
  samala2024 = "Walking<number>.c3d recordings only", fukuchi2018 = "walk recordings only",
  vanderzee2022 = "p<number>_trial<number>.c3d recordings only")
reader <- utils::read.csv(file.path(out, "gait120_2025_files.csv"))
rows <- lapply(seq_len(nrow(inventory)), function(i) {
  x <- inventory[i, ]; a <- attempts[[x$trial_id]]
  x$attempted_references <- if (is.null(a)) "" else paste(unique(a$reference), collapse = ";")
  x$eligible_reference_protocols <- if (is.null(a)) 0L else sum(a$eligible)
  x$analysed_reference_protocols <- if (is.null(a)) 0L else sum(a$analysed)
  if (!is.null(a)) {
    x$disposition <- if (any(a$analysed)) "event_analysis" else "event_protocol_exclusion"
    x$reason <- paste(unique(a$exclusion[nzchar(a$exclusion)]), collapse = " | ")
  } else if (x$dataset == "gait120_2025") {
    r <- reader[reader$trial_id == x$trial_id, ]
    x$disposition <- if (nrow(r) && all(r$ok)) "reader_check_passed" else "reader_check_failed"
    x$reason <- "No event timing reference; reader protocol only"
  } else if (x$dataset == "baker2009_gps") {
    x$disposition <- "calculator_oracle"; x$reason <- "Published GPS score comparison"
  } else {
    x$disposition <- "not_selected_by_protocol"
    x$reason <- if (x$dataset %in% names(protocol)) protocol[[x$dataset]] else "Review required: no recorded attempt"
  }
  x
})
res <- do.call(rbind, rows)
utils::write.csv(res, file.path(out, "input_disposition.csv"), row.names = FALSE)
print(with(res, table(dataset, disposition)))
if (any(grepl("Review required", res$reason, fixed = TRUE))) stop("Unexplained input exclusions remain.")
