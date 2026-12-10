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
