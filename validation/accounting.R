# Convert per-trial checkpoints to auditable inclusion/exclusion tables.
# GAITR_VALIDATION_OUTPUT=/path/to/run Rscript validation/accounting.R
source(file.path("validation", "R", "runtime.R"))
out <- validation_output()
files <- list.files(file.path(out, "checkpoints"), "[.]rds$", full.names = TRUE)
rows <- lapply(files, function(f) {
  r <- readRDS(f)
  a <- r$result$audit
  if (is.null(a)) return(NULL)
  a$warnings <- paste(unique(a$warnings), collapse = " | ")
  e <- r$result$events
  a$detector_failures <- if (is.null(e)) 0L else length(unique(e$method[e$detector_failed]))
  a$detector_messages <- if (is.null(e)) "" else paste(unique(e$detector_error[nzchar(e$detector_error)]), collapse = " | ")
  a$file_sha256 <- r$file_sha256
  a$source_sha256 <- r$source_sha256
  a$plausible_only <- r$parameters$plausible_only
  a$elapsed_s <- r$elapsed_s
  as.data.frame(a, stringsAsFactors = FALSE)
})
res <- dplyr::bind_rows(rows)
if (!nrow(res)) stop("No event checkpoints found in ", out)
# Multiple source versions can coexist on resume. Report each version, never
# silently pool an old result with a recomputation of the same input.
res$dataset <- sub("/.*", "", res$trial_id)
res <- res[order(res$dataset, res$trial_id, res$reference, res$plausible_only), ]
utils::write.csv(res, file.path(out, "trial_accounting.csv"), row.names = FALSE)
summ <- do.call(rbind, lapply(split(res, res[c("dataset", "reference", "plausible_only", "source_sha256")]), function(d) {
  if (!nrow(d)) return(NULL)
  data.frame(dataset = d$dataset[1], reference = d$reference[1], plausible_only = d$plausible_only[1],
    source_sha256 = d$source_sha256[1], attempted = nrow(d), read = sum(d$read),
    eligible = sum(d$eligible), analysed = sum(d$analysed), excluded = sum(!d$analysed),
    duplicate_references = sum(d$duplicate_references),
    files_with_warnings = sum(nzchar(d$warnings)),
    edge_excluded_events = sum(d$n_edge_excluded),
    implausible_excluded_events = sum(d$n_implausible_excluded))
}))
utils::write.csv(summ, file.path(out, "accounting_summary.csv"), row.names = FALSE)
print(summ, row.names = FALSE)
