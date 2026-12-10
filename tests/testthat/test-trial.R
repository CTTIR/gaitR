test_that("gait_trial builds and validates the data model", {
  pts <- array(stats::rnorm(10 * 2 * 3), dim = c(10, 2, 3),
               dimnames = list(NULL, c("A", "B"), c("x", "y", "z")))
  tr <- gait_trial(pts, rate = 50)
  expect_s3_class(tr, "gait_trial")
  expect_equal(gait_n_frames(tr), 10L)
  expect_equal(gait_point_names(tr), c("A", "B"))
  expect_equal(gait_time(tr)[2] - gait_time(tr)[1], 1 / 50)
  expect_no_error(validate_gait_trial(tr))
  expect_error(gait_trial(pts, rate = -1), "rate")
  expect_output(print(tr), "50 Hz")
})

test_that("points can be added, windowed and reshaped", {
  tr <- gait_simulate(n_strides = 2, seed = 1)
  n <- gait_n_frames(tr)
  tr2 <- gait_set_point(tr, "MID", (gait_point(tr, "LHEE") + gait_point(tr, "RHEE")) / 2)
  expect_true("MID" %in% gait_point_names(tr2))
  w <- gait_window(tr, 0.5, 1.0)
  expect_lte(gait_n_frames(w), 52L)
  expect_gte(min(gait_time(w)), 0.5 - 1e-9)
  long <- gait_points_long(tr, "LHEE")
  expect_equal(nrow(long), n)
  expect_equal(long$x, unname(gait_point(tr, "LHEE")[, "x"]))
  expect_s3_class(gait_history(tr2), "data.frame")
})

test_that("analog-only trials keep a complete point table and their length", {
  an <- matrix(rnorm(1000 * 6), 1000, 6, dimnames = list(NULL, paste0("F", 1:6)))
  tr <- gait_trial(rate = 100, analogs = an, analog_rate = 1000)
  expect_named(tr$point_info, c("name", "type", "unit"))
  expect_equal(gait_n_frames(tr), 100L)
  expect_silent(gait_fill_gaps(tr))
  expect_error(gait_trial(rate = 100, analogs = an), "analog_rate")
})

test_that("trial clocks, stream metadata and confidence are validated", {
  pts <- array(0, c(10, 1, 3), dimnames = list(NULL, "LHEE", c("x", "y", "z")))
  for (rate in c(NA_real_, NaN, Inf, -Inf, 0)) {
    expect_error(gait_trial(pts, rate = rate), "rate")
  }
  expect_error(gait_trial(pts, rate = 100, start_time = Inf), "start_time")
  expect_error(gait_trial(pts, rate = 100, vertical = "height"), "vertical")
  expect_error(gait_trial(pts, rate = 100, point_type = "unknown"), "type")
  expect_error(gait_trial(pts, rate = 100, confidence = matrix(1.1, 10, 1)), "confidence")
  expect_error(gait_trial(pts, rate = 100, confidence = matrix("unknown", 10, 1)), "confidence")
  expect_error(gait_trial(pts, rate = 100, signals = matrix(1, 9, 1)), "signals")
  expect_error(gait_trial(rate = 100, analogs = matrix(1, 100, 1), analog_rate = Inf),
               "analog_rate")
  tr <- gait_trial(pts, rate = 100)
  tr$point_info$name <- "RHEE"
  expect_error(validate_gait_trial(tr), "point_info")
  sig <- matrix(1, 10, 2, dimnames = list(NULL, c("angle", "angle")))
  expect_error(gait_trial(rate = 100, signals = sig), "signal")
  expect_error(gait_trial(rate = 100, signals = sig[, 1, drop = FALSE], signal_unit = c("N", "V")),
               "signal_unit")
})

test_that("signal-only and non-integer-rate analog trials retain aligned clocks", {
  sig <- matrix(1, 7, 1, dimnames = list(NULL, "knee"))
  tr <- gait_trial(rate = 60, signals = sig, analogs = matrix(1, 117, 1),
                   analog_rate = 1000, start_time = -1)
  expect_equal(gait_time(tr), -1 + (0:6) / 60)
  expect_silent(validate_gait_trial(tr))
  tr$signals <- sig[-1, , drop = FALSE]
  expect_error(validate_gait_trial(tr), "signals")
})

test_that("off-record annotations can be retained or explicitly rejected", {
  tr <- gait_trial(rate = 100, signals = matrix(1, 10, 1), start_time = 1,
                    events = data.frame(side = "left", type = "foot_strike", time = 0.9))
  expect_silent(validate_gait_trial(tr))
  expect_error(validate_gait_trial(tr, event_bounds = "error"), "outside")
  tr$events$time <- Inf
  expect_error(validate_gait_trial(tr), "finite times")
})

test_that("event-frame validation accepts nearest samples at half-frame ties", {
  # 1.5 s is exactly halfway between frames 3 and 4 on this shifted clock.
  tr <- gait_trial(rate = 10, signals = matrix(1, 10, 1), start_time = 1.25,
    events = data.frame(side = "left", type = "foot_strike", time = 1.5))
  for (frame in c(3L, 4L)) {
    tr$events$frame <- frame
    expect_silent(validate_gait_trial(tr))
  }
  for (frame in c(2L, 5L, 3.25, Inf)) {
    tr$events$frame <- frame
    expect_error(validate_gait_trial(tr), "Event frames")
  }
  tr$events$frame <- 3L
  tr$events$time <- 1.5 + .Machine$double.eps
  expect_silent(validate_gait_trial(tr))
  tr$events$time <- 1.5 + 1e-6
  expect_error(validate_gait_trial(tr), "Event frames")
  tr$events$frame <- 4L
  expect_silent(validate_gait_trial(tr))
})

test_that("constructor checks event frames before integer coercion", {
  trial <- function(frame) gait_trial(rate = 10, signals = matrix(1, 10, 1),
    events = data.frame(side = "left", type = "foot_strike", time = 0.25, frame = frame))
  for (frame in list(3.25, Inf, 2^31, "4")) {
    expect_error(trial(frame), "numeric whole-number")
  }
  for (frame in list(NA, NA_real_, NA_integer_)) {
    expect_identical(trial(frame)$events$frame, NA_integer_)
  }
  expect_identical(trial(4)$events$frame, 4L)
})

test_that("spatial units are canonical before metric analysis", {
  pts <- array(1.5, c(10, 3, 3), dimnames = list(NULL, c("heel", "centre", "angle"), c("x", "y", "z")))
  tr <- gait_trial(pts, rate = 100, point_type = c("marker", "virtual", "angle"),
    point_unit = c("m", "cm", "deg"))
  expect_equal(tr$point_info$unit, c("mm", "mm", "deg"))
  expect_equal(unname(tr$points[1, , 1]), c(1500, 15, 1.5))
  tr <- gait_set_point(tr, "centre", matrix(2, 10, 3), type = "virtual", unit = "cm")
  expect_equal(unname(tr$points[, 2, ]), matrix(20, 10, 3))
  for (unit in c("", "unknown", "px")) {
    expect_error(gait_trial(pts[, 1, , drop = FALSE], 100, point_unit = unit), "Spatial points")
  }
  expect_error(gait_trial(pts[, 1, , drop = FALSE], 100, space = "image", point_unit = "mm"), "Spatial points")
  expect_silent(gait_trial(pts[, 1, , drop = FALSE], 100, space = "image", point_unit = "px"))
  legacy <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 3)))
  spatial <- legacy$point_info$type == "marker"
  legacy$points[, spatial, ] <- legacy$points[, spatial, ] / 10
  legacy$point_info$unit[spatial] <- "cm"
  expect_error(gait_spatiotemporal(legacy), "Spatial points")
})
