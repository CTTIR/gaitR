# Compare a targeted follow-up with the preserved full stress run.
# GAITR_STRESS_BASELINE_OUTPUT=/full/run GAITR_VALIDATION_OUTPUT=/followup/run \
#   Rscript validation/followup.R
source(file.path("validation", "R", "runtime.R"))
source(file.path("validation", "stress_summary.R"))
out <- validation_output()
baseline <- Sys.getenv("GAITR_STRESS_BASELINE_OUTPUT")
if (!nzchar(baseline)) stop("Set GAITR_STRESS_BASELINE_OUTPUT to the original run.")
before <- utils::read.csv(file.path(baseline, "stress_files.csv"))
before_issues <- utils::read.csv(file.path(baseline, "stress_issues.csv"))
after <- utils::read.csv(file.path(out, "stress_files.csv"))
issues <- classify_stress_issues(utils::read.csv(file.path(out, "stress_issues.csv")))
if (anyDuplicated(after$file) || !all(after$file %in% before$file))
  stop("Follow-up identities must be unique members of the original run.")
paired <- before[match(after$file, before$file), ]
summary <- do.call(rbind, lapply(split(seq_len(nrow(after)), after$dataset), function(idx) {
  a <- after[idx, ]; b <- paired[idx, ]
  i <- issues[issues$dataset == a$dataset[1], ]
  data.frame(dataset = a$dataset[1], attempted_files = nrow(a),
    read_files = sum(!is.na(a$frames)),
    prior_event_files = sum(b$n_velocity > 0, na.rm = TRUE),
    current_event_files = sum(a$n_velocity > 0, na.rm = TRUE),
    prior_static_3d_files = sum(!is.na(b$t_skeleton3d) &
      !b$file %in% before_issues$file[before_issues$step == "skeleton3d" & before_issues$kind == "error"]),
    current_static_3d_files = sum(!is.na(a$t_skeleton3d) &
      !a$file %in% i$file[i$step == "skeleton3d" & i$kind == "error"]),
    files_with_errors = length(unique(i$file[i$kind == "error"])),
    files_with_warnings = length(unique(i$file[i$kind == "warning"])),
    files_with_flags = length(unique(i$file[i$kind == "flag"])))
}))
utils::write.csv(summary, file.path(out, "followup_summary.csv"), row.names = FALSE)
utils::write.csv(issues, file.path(out, "followup_dispositions.csv"), row.names = FALSE)
print(summary, row.names = FALSE)
