test_that("force-plate events are found for a clean contact", {
  tr <- gait_simulate(n_strides = 3, seed = 1)
  te <- tr$truth$events
  fs <- te$time[te$side == "left" & te$type == "foot_strike"][1]
  fo <- te$time[te$side == "left" & te$type == "foot_off" & te$time > fs][1]
  # A plate under the left foot of that stride, 1000 Hz, AMTI sign (negative Fz).
  heel <- gait_point(tr, "LHEE")[.time_to_frame(tr, fs), ]
  ar <- 1000
  ta <- tr$start_time + (seq_len(gait_n_frames(tr) * 10) - 1) / ar
  fz <- ifelse(ta >= fs & ta <= fo, -700 * sin(pi * (ta - fs) / (fo - fs))^0.3, 0)
  an <- matrix(0, length(ta), 6, dimnames = list(NULL, c("Fx1", "Fy1", "Fz1", "Mx1", "My1", "Mz1")))
  an[, 3] <- fz
  tr$analogs <- an
  tr$analog_rate <- ar
  tr$analog_info <- tibble::tibble(name = colnames(an), unit = c("N", "N", "N", "Nmm", "Nmm", "Nmm"))
  cx <- heel[["x"]] + 80
  tr$provenance$c3d_parameters <- list(FORCE_PLATFORM = list(
    USED = 1L, TYPE = 2L, CHANNEL = 1:6,
    CORNERS = c(cx + 250, heel[["y"]] + 200, 0, cx + 250, heel[["y"]] - 200, 0,
                cx - 250, heel[["y"]] - 200, 0, cx - 250, heel[["y"]] + 200, 0)))
  expect_length(gait_forceplates(tr), 1L)
  x <- gait_events_forceplate(tr)
  ev <- x$events[x$events$source == "forceplate", ]
  expect_equal(ev$side, c("left", "left"))
  expect_equal(ev$type, c("foot_strike", "foot_off"))
  expect_equal(ev$time, c(fs, fo), tolerance = 0.01)
  expect_length(gait_forceplates(gait_read_c3d(ext("walk_sim.c3d"))), 0L)
})

test_that("gait_cycles marks cycles that start on a force plate", {
  tr <- gait_cycles(gait_events_forceplate(vancriekinge_trials$stroke_1), source = "file")
  expect_type(tr$cycles$force_plate, "logical")
  expect_true(any(tr$cycles$force_plate))
  expect_false(all(tr$cycles$force_plate))
  expect_false("force_plate" %in% names(gait_cycles(gait_detect_events(gait_simulate(n_strides = 3)))$cycles))
})

test_that("type 2 plates give centre of pressure and force in the lab", {
  tr <- gait_simulate(n_strides = 2, seed = 2)
  ar <- 1000
  n <- gait_n_frames(tr) * 10
  load <- seq_len(n) > n / 4 & seq_len(n) < n / 2
  px <- 60
  py <- -40
  fz <- ifelse(load, -700, 0)
  an <- cbind(Fx1 = 0, Fy1 = 0, Fz1 = fz, Mx1 = py * fz, My1 = -px * fz, Mz1 = 0)
  tr$analogs <- an
  tr$analog_rate <- ar
  tr$analog_info <- tibble::tibble(name = colnames(an), unit = c("N", "N", "N", "Nmm", "Nmm", "Nmm"))
  cx <- 1000
  cy <- 100
  tr$provenance$c3d_parameters <- list(FORCE_PLATFORM = list(
    USED = 1L, TYPE = 2L, CHANNEL = 1:6, ORIGIN = c(0, 0, 0),
    CORNERS = c(cx + 250, cy + 200, 0, cx + 250, cy - 200, 0,
                cx - 250, cy - 200, 0, cx - 250, cy + 200, 0)))
  p <- gait_forceplates(tr)[[1]]
  expect_equal(dim(p$cop), c(n, 3L))
  k <- which(load)[10]
  # plate x axis = lab y, plate y axis = lab x for these corners
  expect_equal(unname(p$cop[k, ]), c(cx + py, cy + px, 0), tolerance = 1e-8)
  expect_equal(unname(p$force[k, ]), c(0, 0, 700), tolerance = 1e-8)
  expect_true(all(is.na(p$cop[!load & seq_len(n) < n / 4, 1])))
})

plate_trial <- function(an, units, type, origin, cal = NULL) {
  tr <- gait_simulate(n_strides = 2, seed = 2)
  tr$analogs <- an
  tr$analog_rate <- 1000
  tr$analog_info <- tibble::tibble(name = colnames(an), unit = units)
  cx <- 1000
  cy <- 100
  fpp <- list(USED = 1L, TYPE = type, CHANNEL = seq_len(ncol(an)), ORIGIN = origin,
              CORNERS = c(cx + 250, cy + 200, 0, cx + 250, cy - 200, 0,
                          cx - 250, cy - 200, 0, cx - 250, cy + 200, 0))
  if (!is.null(cal)) fpp$CAL_MATRIX <- as.numeric(cal)
  tr$provenance$c3d_parameters <- list(FORCE_PLATFORM = fpp)
  tr
}
# lab position of plate point (px, py) for the corners above: plate x = lab y,
# plate y = lab x
lab_cop <- function(px, py) c(1000 + py, 100 + px, 0)

point_load <- function(n, load, f, px, py, depth) {
  # moments about the transducer origin of force f (on the plate, plate axes,
  # z down) acting on the surface at (px, py), which lies `depth` above it
  r <- c(px, py, -depth)
  m <- c(r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1])
  w <- matrix(0, n, 6)
  w[load, ] <- rep(c(f, m), each = sum(load))
  w
}

test_that("both ORIGIN sign conventions give the same centre of pressure", {
  n <- 2000
  load <- seq_len(n) > 500 & seq_len(n) < 1500
  w <- point_load(n, load, f = c(80, -30, 650), px = 60, py = -40, depth = 40)
  colnames(w) <- c("Fx1", "Fy1", "Fz1", "Mx1", "My1", "Mz1")
  u <- c("N", "N", "N", "Nmm", "Nmm", "Nmm")
  k <- which(load)[20]
  for (og in list(c(0, 0, -40), c(0, 0, 40))) {
    p <- gait_forceplates(plate_trial(w, u, 2L, og))[[1]]
    expect_equal(unname(p$cop[k, ]), lab_cop(60, -40), tolerance = 1e-8)
    expect_equal(p$free_moment[k], 0, tolerance = 1e-8)
  }
  # moments in N.m are recognised
  w2 <- w
  w2[, 4:6] <- w2[, 4:6] / 1000
  p2 <- gait_forceplates(plate_trial(w2, c("N", "N", "N", "N.m", "N.m", "N.m"), 2L, c(0, 0, -40)))[[1]]
  expect_equal(unname(p2$cop[k, ]), lab_cop(60, -40), tolerance = 1e-8)
})

test_that("Kistler (type 3) plates give the centre of pressure", {
  n <- 2000
  load <- seq_len(n) > 500 & seq_len(n) < 1500
  a <- 210
  b <- 120
  P <- 700
  px <- 50
  py <- -30
  sx <- c(1, -1, -1, 1)
  sy <- c(1, 1, -1, -1)
  fz <- P * (1 / 4 + px * sx / (4 * a) + py * sy / (4 * b))
  an <- matrix(0, n, 8, dimnames = list(NULL, c("Fx12", "Fx34", "Fy14", "Fy23",
                                                 "Fz1", "Fz2", "Fz3", "Fz4")))
  an[load, 5:8] <- rep(fz, each = sum(load))
  p <- gait_forceplates(plate_trial(an, rep("N", 8), 3L, c(a, b, -45)))[[1]]
  k <- which(load)[20]
  expect_equal(unname(p$cop[k, ]), lab_cop(px, py), tolerance = 1e-8)
  expect_equal(unname(p$force[k, 3]), P, tolerance = 1e-8)
})

test_that("type 4 plates apply the calibration matrix", {
  n <- 2000
  load <- seq_len(n) > 500 & seq_len(n) < 1500
  w <- point_load(n, load, f = c(-60, 20, 600), px = -70, py = 90, depth = 35)
  cal <- diag(c(500, 500, 1000, 8e4, 8e4, 5e4))
  cal[1, 3] <- 4
  cal[2, 3] <- -3
  volts <- w %*% t(solve(cal))
  colnames(volts) <- paste0("V", 1:6)
  p <- gait_forceplates(plate_trial(volts, rep("V", 6), 4L, c(0, 0, -35), cal))[[1]]
  k <- which(load)[20]
  expect_equal(unname(p$cop[k, ]), lab_cop(-70, 90), tolerance = 1e-6)
  expect_equal(max(p$fz), 600, tolerance = 1e-6)
})

test_that("type 1 plates use the stored centre of pressure", {
  n <- 2000
  load <- seq_len(n) > 500 & seq_len(n) < 1500
  an <- matrix(0, n, 6, dimnames = list(NULL, c("Fx", "Fy", "Fz", "Px", "Py", "Tz")))
  an[load, ] <- rep(c(10, 5, 600, 40, -20, 0), each = sum(load))
  p <- gait_forceplates(plate_trial(an, c("N", "N", "N", "mm", "mm", "Nmm"), 1L, c(0, 0, 0)))[[1]]
  k <- which(load)[20]
  expect_equal(unname(p$cop[k, ]), lab_cop(40, -20), tolerance = 1e-8)
})
