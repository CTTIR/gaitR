# Compare the independent ezc3d sample export with gaitR, and retain every error.
# GAITR_VALIDATION_DATA=/path/to/data GAITR_VALIDATION_OUTPUT=/path/to/run \
#   Rscript validation/fukuchi_independent.R
# First run fukuchi_independent.py against the same source data and output.
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "runtime.R"))
out <- validation_output()
input <- utils::read.csv(file.path(out, "fukuchi_ezc3d_samples.csv"))
rows <- lapply(split(input, input$file), function(d) {
  file <- file.path(validation_data_dir("fukuchi2018"), "c3d_with_events", d$file[1])
  x <- gait_read_c3d(file)
  plates <- gait_forceplates(x, zero = "none")
  do.call(rbind, lapply(split(d, d$plate), function(s) {
    p <- plates[[s$plate[1]]]
    f <- as.matrix(s[c("force_x", "force_y", "force_z")])
    c <- as.matrix(s[c("cop_x", "cop_y", "cop_z")])
    df <- sqrt(rowSums((p$force[s$sample, ] - f)^2))
    dc <- sqrt(rowSums((p$cop[s$sample, ] - c)^2))
    data.frame(file = d$file[1], plate = s$plate[1], force_samples = length(df),
      cop_samples = sum(is.finite(dc)), force_max_N = max(df),
      cop_max_mm = if (any(is.finite(dc))) max(dc, na.rm = TRUE) else NA_real_)
  }))
})
res <- do.call(rbind, rows)
utils::write.csv(res, file.path(out, "fukuchi_independent_comparison.csv"), row.names = FALSE)
print(data.frame(trials = length(unique(res$file)), force_samples = sum(res$force_samples),
                  cop_samples = sum(res$cop_samples), force_max_N = max(res$force_max_N),
                  cop_max_mm = max(res$cop_max_mm, na.rm = TRUE)))
validation_finish()
