# Validation of gait event detection in hip osteoarthritis
#
# Data: Bertaux A, et al. (2022). Gait analysis dataset of healthy volunteers
# and patients before and 6 months after total hip arthroplasty. Scientific
# Data 9:399. doi:10.1038/s41597-022-01483-3. figshare 13656233 (metadata),
# 14420645, 14420756, 15022827 (CC BY 4.0).
# 80 patients with hip osteoarthritis (before = M0, six months after
# arthroplasty = M6) and 80 healthy volunteers; Vicon Nexus 1.8.5 at 100 Hz,
# two force plates at 1000 Hz. The events in the files were set by an
# algorithm, so the main reference here is the force plate
# (gait_events_forceplate(), clean single-foot contacts only); the file events
# are compared as well. Nothing was tuned on these data.
#   Rscript validation/bertaux2022.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
dir <- file.path("validation", "data", "bertaux2022")
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
if (!length(list.files(dir, "[.]c3d$", recursive = TRUE))) {
  stop("Download the healthy and patient archives from figshare ",
       "(doi:10.6084/m9.figshare.14420645, .14420756, .15022827) into ", dir)
}
files <- list.files(dir, "^gait[0-9]+[.]c3d$", recursive = TRUE, full.names = TRUE)
cat(length(files), "walking trials\n")
cores <- max(1L, parallel::detectCores() - 2L)
safe <- function(f, ref) {
  tryCatch(compare_trial(f, reference = ref), error = function(e) conditionMessage(e))
}
runs <- lapply(c("forceplate", "file"), function(ref) {
  parallel::mclapply(files, safe, ref = ref, mc.cores = cores)
})
fail <- unlist(lapply(runs, function(r) vapply(r, is.character, logical(1))))
if (any(fail)) {
  msgs <- unlist(lapply(runs, function(r) r[vapply(r, is.character, logical(1))]))
  cat(sum(fail), "trial runs failed:\n"); print(table(msgs))
}
res <- do.call(rbind, unlist(lapply(runs, function(r) r[!vapply(r, is.character, logical(1))]),
                             recursive = FALSE))
res$group <- ifelse(grepl("/Healthy/", res$file), "healthy",
                    ifelse(grepl("/M0/", res$file), "hip OA before THA", "hip OA after THA"))
res$subject <- sub(".*/((HEA|HOA)[0-9]+)/.*", "\\1", res$file)
res$file <- sub(".*/((HEA|HOA)[0-9]+)/", "\\1/", res$file)
utils::write.csv(res, file.path(out, "bertaux2022_events.csv"), row.names = FALSE)
summ <- summarise_events(res, c("method", "type", "reference", "group"))
utils::write.csv(summ, file.path(out, "bertaux2022_summary.csv"), row.names = FALSE)
cat("trials:", length(unique(res$file)), " subjects:", length(unique(res$subject)), "\n")
writeLines(markdown_table(summ[summ$reference == "forceplate", ]))
