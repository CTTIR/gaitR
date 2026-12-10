# Stress run: every local C3D file of every validation dataset through the
# whole chain, recording errors, warnings, timings and implausible values.
#
# Run from the package root:  Rscript validation/stress.R [n_per_dataset]
# Results: validation/output/stress_files.csv (one row per file) and
# validation/output/stress_issues.csv (one row per error, warning or flag).
devtools::load_all(".", quiet = TRUE)
args <- commandArgs(trailingOnly = TRUE)
n_max <- if (length(args)) as.integer(args[1]) else Inf
out <- file.path("validation", "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)

datasets <- c("schreiber2019", "vancriekinge2023", "bertaux2022", "viglialoro2025")
files <- do.call(rbind, lapply(datasets, function(d) {
  f <- list.files(file.path("validation", "data", d), "[.][cC]3[dD]$", recursive = TRUE,
                  full.names = TRUE)
  if (is.finite(n_max) && length(f) > n_max) f <- sort(sample(f, n_max))
  if (length(f)) data.frame(dataset = d, file = f) else NULL
}))
set.seed(1)
cat(nrow(files), "files\n")

# point-in-polygon for the plate outline (corners in order), 2D
in_poly <- function(px, py, vx, vy) {
  inside <- logical(length(px))
  j <- length(vx)
  for (i in seq_along(vx)) {
    cross <- ((vy[i] > py) != (vy[j] > py)) &
      (px < (vx[j] - vx[i]) * (py - vy[i]) / (vy[j] - vy[i]) + vx[i])
    inside <- xor(inside, cross)
    j <- i
  }
  inside
}

one <- function(dataset, f) {
  issues <- list()
  add <- function(step, kind, msg) {
    issues[[length(issues) + 1L]] <<- data.frame(dataset = dataset, file = basename(f), step = step,
                                                 kind = kind, message = substr(msg, 1, 300))
  }
  row <- list(dataset = dataset, file = basename(f))
  step <- function(name, expr) {
    t0 <- proc.time()[["elapsed"]]
    val <- withCallingHandlers(
      tryCatch(expr, error = function(e) { add(name, "error", conditionMessage(e)); NULL }),
      warning = function(w) { add(name, "warning", conditionMessage(w)); invokeRestart("muffleWarning") },
      message = function(m) invokeRestart("muffleMessage"))
    row[[paste0("t_", name)]] <<- round(proc.time()[["elapsed"]] - t0, 3)
    val
  }
  x <- step("read", gait_read_c3d(f))
  if (is.null(x)) return(list(row = as.data.frame(row), issues = do.call(rbind, issues)))
  row$frames <- gait_n_frames(x)
  row$rate <- x$rate
  row$n_points <- length(gait_point_names(x))
  row$file_events <- sum(x$events$source == "file")
  step("validate", validate_gait_trial(x))
  x <- step("fill", gait_fill_gaps(x)) %||% x
  x <- step("filter", gait_filter(x, cutoff = 6)) %||% x
  ps <- step("passes", gait_passes(x))
  row$passes <- if (is.null(ps)) NA else nrow(ps)
  for (m in c("velocity", "zeni", "oconnor")) {
    e <- step(paste0("events_", m), gait_detect_events(x, method = m))
    row[[paste0("n_", m)]] <- if (is.null(e)) NA else sum(e$events$source == "algorithm")
    if (m == "velocity" && !is.null(e)) xv <- e
  }
  fp <- step("forceplates", gait_forceplates(x))
  row$n_plates <- length(fp)
  xe <- step("events_forceplate", gait_events_forceplate(x))
  row$n_fp_events <- if (is.null(xe)) NA else sum(xe$events$source == "forceplate")
  # centre of pressure inside the plate while clearly loaded
  if (length(fp)) {
    out_frac <- vapply(fp, function(p) {
      if (is.null(p$cop)) return(NA_real_)
      # a partial load at the edge of a plate (a foot across two plates) puts
      # the CoP of that plate slightly outside: only clear loads, 25 mm margin
      ld <- which(p$fz > 200)
      if (!length(ld)) return(NA_real_)
      cn <- p$corners
      c0 <- colMeans(cn)
      d <- sweep(cn, 2L, c0, "-")
      grow <- d + sign(d) * 25
      grow <- sweep(grow, 2L, c0, "+")
      ax <- order(apply(cn, 2L, function(v) diff(range(v))), decreasing = TRUE)[1:2]
      mean(!in_poly(p$cop[ld, ax[1]], p$cop[ld, ax[2]], grow[, ax[1]], grow[, ax[2]]))
    }, numeric(1))
    row$cop_outside <- suppressWarnings(max(out_frac, na.rm = TRUE))
    if (is.finite(row$cop_outside) && row$cop_outside > 0.05) {
      add("cop", "flag", sprintf("CoP outside plate in %.0f%% of loaded samples", 100 * row$cop_outside))
    }
    vf <- vapply(fp, function(p) if (is.null(p$force)) NA_real_ else max(p$fz, na.rm = TRUE), 0)
    row$max_fz <- suppressWarnings(max(vf, na.rm = TRUE))
  }
  if (exists("xv")) {
    cy <- step("cycles", gait_cycles(xv, source = "algorithm"))
    row$n_cycles <- if (is.null(cy)) NA else sum(cy$cycles$valid)
    if (!is.null(cy) && any(cy$cycles$valid)) {
      st <- step("spatiotemporal", gait_spatiotemporal(cy))
      if (!is.null(st) && nrow(st)) {
        row$speed <- round(stats::median(st$speed, na.rm = TRUE), 3)
        row$stance <- round(stats::median(st$stance_pct, na.rm = TRUE), 1)
        row$cadence <- round(stats::median(st$cadence, na.rm = TRUE), 1)
        row$step_width <- round(stats::median(st$step_width, na.rm = TRUE), 1)
        if (is.finite(row$stance) && (row$stance < 50 || row$stance > 80)) {
          add("spatiotemporal", "flag", paste("median stance", row$stance, "%"))
        }
        if (is.finite(row$speed) && (row$speed < 0.05 || row$speed > 2.5)) {
          add("spatiotemporal", "flag", paste("median speed", row$speed))
        }
      }
      v <- intersect(c("LKneeAngles", "RKneeAngles"), gait_point_names(cy))
      if (length(v)) step("normalise", gait_normalise(cy, variables = v))
    }
  }
  if (is.null(xe)) xe <- x
  g <- step("skeleton3d", ggplot2::ggplot_build(plot_skeleton_3d(xe)))
  if (length(fp) && any(vapply(fp, function(p) !is.null(p$cop), TRUE))) {
    step("butterfly", ggplot2::ggplot_build(plot_butterfly(xe)))
  }
  list(row = as.data.frame(row), issues = if (length(issues)) do.call(rbind, issues) else NULL)
}

res <- parallel::mclapply(seq_len(nrow(files)), function(i) {
  tryCatch(one(files$dataset[i], files$file[i]), error = function(e)
    list(row = data.frame(dataset = files$dataset[i], file = basename(files$file[i])),
         issues = data.frame(dataset = files$dataset[i], file = basename(files$file[i]),
                             step = "runner", kind = "error", message = conditionMessage(e))))
}, mc.cores = max(1L, min(48L, parallel::detectCores() - 8L)), mc.preschedule = FALSE)

rows <- dplyr::bind_rows(lapply(res, `[[`, "row"))
issues <- dplyr::bind_rows(lapply(res, `[[`, "issues"))
# Static, standing and calibration trials have no walking and often no loaded
# plate: those messages are correct answers, not failures.
na_msg <- "No loaded force plates|No foot strike/foot off events|Could not locate the pelvis|No heel or toe point"
issues$kind[issues$kind == "error" & grepl(na_msg, issues$message)] <- "not_applicable"
utils::write.csv(rows, file.path(out, "stress_files.csv"), row.names = FALSE)
utils::write.csv(issues, file.path(out, "stress_issues.csv"), row.names = FALSE)
cat("files:", nrow(rows), " issues:", nrow(issues), " files with errors:",
    length(unique(paste(issues$dataset, issues$file)[issues$kind == "error"])), "\n")
if (nrow(issues)) {
  issues$key <- paste(issues$dataset, issues$step, issues$kind,
                      sub("[0-9.]+", "#", substr(issues$message, 1, 80)))
  print(utils::head(sort(table(issues$key), decreasing = TRUE), 40))
}
tcols <- grep("^t_", names(rows), value = TRUE)
print(round(sapply(rows[tcols], stats::quantile, c(0.5, 0.99), na.rm = TRUE), 2))
