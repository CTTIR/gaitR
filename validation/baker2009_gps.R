# Gait Profile Score against Baker's GDI-GPS calculator (version 3.2)
#
# Baker R, McGinley JL, Schwartz MH, et al. (2009). The Gait Profile Score and
# Movement Analysis Profile. Gait & Posture 30:265-269.
# doi:10.1016/j.gaitpost.2009.05.020. Calculator: R. Baker,
# https://wwrichard.net/ (gdi-gps-calculator-v-3-2.xlsx). The workbook has no
# stated licence: it is downloaded on demand into validation/data/ and never
# redistributed.
#
# The reference is the mean of the control subjects in the workbook (both
# sides pooled), the subjects' curves are read as they are, and gaitR's GVS
# and GPS are compared with the values the workbook computes.
# Run from the package root: Rscript validation/baker2009_gps.R
devtools::load_all(".", quiet = TRUE)
source(file.path("validation", "R", "helpers.R"))
rlang::check_installed("readxl")
dir <- validation_data_dir("baker2009")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)
f <- file.path(dir, "gdi-gps-calculator-v-3-2.xlsx")
if (!file.exists(f)) {
  utils::download.file("https://wwrichard.net/wp-content/uploads/2017/03/gdi-gps-calculator-v-3-2.xlsx",
                       f, mode = "wb")
}
read <- function(sh) suppressMessages(readxl::read_excel(f, sh, col_names = FALSE))
sk <- read("Subject Kinematics")
ck <- read("Control Kinematics")
res <- read("Subject Analysis (results)")
key <- list("Pelvis Ant/Pst" = c("PelvisAngles", "x"), "Pelvic Up/Dn" = c("PelvisAngles", "y"),
            "Pelvic Int/Ext" = c("PelvisAngles", "z"), "Hip Flx/Ext" = c("HipAngles", "x"),
            "Hip Add/Abd" = c("HipAngles", "y"), "Hip Int/Ext" = c("HipAngles", "z"),
            "Knee Flx/Ext" = c("KneeAngles", "x"), "Ankle Dor/Pla" = c("AnkleAngles", "x"),
            "Foot Int/Ext" = c("FootProgressAngles", "z"))
L <- 2:460
R <- 461:919
to_long <- function(d, col, side, rows) {
  k <- t(vapply(d[[1]][rows], function(l) key[[l]], character(2)))
  data.frame(variable = paste0(if (side == "left") "L" else "R", k[, 1]), component = k[, 2],
             side = side, cycle = 1L, percent = as.numeric(d[[2]][rows]) * 100,
             value = suppressWarnings(as.numeric(d[[col]][rows])))
}
n_ok <- function(d, j, rows) sum(is.finite(suppressWarnings(as.numeric(d[[j]][rows]))))
# subject columns only (the sheets end with "Average" and "SD" columns)
is_subject <- function(d, j) j > 2 && !unlist(d[1, j]) %in% c("Average", "SD")
ctl_cols <- which(vapply(seq_along(ck), function(j) is_subject(ck, j) && n_ok(ck, j, c(L, R)) == 918,
                         TRUE))
ctl <- do.call(rbind, lapply(ctl_cols, function(j) rbind(to_long(ck, j, "left", L),
                                                         to_long(ck, j, "right", R))))
ctl$variable <- sub("^[LR]", "", ctl$variable)
ref <- stats::aggregate(value ~ variable + component + percent, ctl, mean)
names(ref)[4] <- "mean"
cat(length(ctl_cols), "control subjects\n")

# results columns are one to the left of the kinematics columns
subj <- which(vapply(seq_along(sk), function(j) is_subject(sk, j) && n_ok(sk, j, L) == 459, TRUE))
out <- do.call(rbind, lapply(subj, function(col) {
  both <- n_ok(sk, col, R) == 459
  d <- to_long(sk, col, "left", L)
  if (both) d <- rbind(d, to_long(sk, col, "right", R))
  g <- gait_profile_score(d, ref)
  gp <- stats::setNames(g$gvs[g$variable == "GPS"], g$side[g$variable == "GPS"])
  b <- as.numeric(res[[col - 1L]][4:6])
  data.frame(column = col, sides = if (both) "both" else "left",
             gps_left = gp[["left"]], baker_left = b[1],
             gps_right = if (both) gp[["right"]] else NA, baker_right = if (both) b[2] else NA,
             gps_overall = if (both) gp[["both"]] else NA, baker_overall = if (both) b[3] else NA)
}))
print(format(out, digits = 6), row.names = FALSE)
d <- abs(c(out$gps_left - out$baker_left, out$gps_right - out$baker_right,
           out$gps_overall - out$baker_overall))
cat(sprintf("\nmaximum absolute difference over %d scores: %.2g degrees\n", sum(is.finite(d)),
            max(d, na.rm = TRUE)))
dir.create(validation_output(), showWarnings = FALSE)
utils::write.csv(out, file.path(validation_output(), "baker2009_gps.csv"), row.names = FALSE)

validation_finish()
