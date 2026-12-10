test_that("Zeni events agree with the simulated truth", {
  tr <- gait_simulate(n_strides = 6, passes = 2, noise = 0.5, seed = 11)
  tr <- gait_detect_events(gait_filter(tr, 6), method = "zeni")
  fs <- event_errors(tr$events, tr$truth$events, "foot_strike")
  fo <- event_errors(tr$events, tr$truth$events, "foot_off")
  # Events at the very start of a pass may be missed; all others within 20 ms.
  expect_gte(mean(abs(fs) < 0.02, na.rm = TRUE), 0.9)
  expect_gte(mean(abs(fo) < 0.02, na.rm = TRUE), 0.9)
})

test_that("velocity events agree with the simulated truth", {
  tr <- gait_simulate(n_strides = 6, passes = 2, noise = 0.5, seed = 11)
  tr <- gait_detect_events(gait_filter(tr, 6), method = "velocity")
  fs <- event_errors(tr$events, tr$truth$events, "foot_strike")
  fo <- event_errors(tr$events, tr$truth$events, "foot_off")
  # The simulated landing has no terminal deceleration, which delays the
  # velocity criterion by about one frame.
  expect_gte(mean(abs(fs) < 0.03, na.rm = TRUE), 0.9)
  expect_gte(mean(abs(fo) < 0.02, na.rm = TRUE), 0.9)
})

test_that("event names from different systems are harmonised", {
  expect_equal(gaitR:::.norm_event_type(c("Foot Strike1", "Foot Off", "Heel Strike",
                                          "Initial Contact", "Toe Off2", "General")),
               c("foot_strike", "foot_off", "foot_strike", "foot_strike", "foot_off",
                 "general"))
})

test_that("O'Connor events are found for every stride", {
  tr <- gait_simulate(n_strides = 6, seed = 12)
  tr <- gait_detect_events(tr, method = "oconnor")
  fs <- event_errors(tr$events, tr$truth$events, "foot_strike")
  expect_gte(mean(abs(fs) < 0.07, na.rm = TRUE), 0.9)
})

test_that("events work with markerless keypoints", {
  tr <- gait_simulate(n_strides = 6, seed = 13)
  kp <- gait_to_image(tr, view = "sagittal", rate = 60, noise = 0.5)
  kp <- gait_detect_events(kp)
  fs <- event_errors(kp$events, tr$truth$events, "foot_strike")
  expect_gte(mean(abs(fs) < 0.04, na.rm = TRUE), 0.8)
})

test_that("cycles, normalisation and spatiotemporal parameters match the truth", {
  tr <- gait_simulate(n_strides = 6, passes = 2, speed = 1.2, cadence = 105, seed = 3)
  tr <- gait_cycles(gait_detect_events(tr))
  expect_gte(sum(tr$cycles$valid), 14L)
  st <- gait_spatiotemporal(tr)
  ss <- gait_spatiotemporal_summary(st)
  both <- function(p) ss$mean[ss$side == "both" & ss$parameter == p]
  truth <- tr$truth$parameters
  expect_equal(both("speed"), truth$speed, tolerance = 0.02)
  expect_equal(both("cadence"), truth$cadence, tolerance = 0.02)
  expect_equal(both("stride_length"), truth$stride_length, tolerance = 0.02)
  expect_equal(both("step_width"), truth$step_width, tolerance = 0.05)
  expect_equal(both("stance_pct"), truth$stance_pct, tolerance = 0.05)
  nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
  expect_equal(sort(unique(nd$percent)), 0:100)
  expect_setequal(unique(nd$side), c("left", "right"))
})

test_that("events from files are used when no algorithm ran", {
  tr <- gait_cycles(gait_read(ext("walk_sim.c3d")))
  expect_gte(sum(tr$cycles$valid), 4L)
})

test_that("velocity method copes with trials without foot strikes", {
  tr <- gait_simulate(n_strides = 6, seed = 3)
  truth <- tr$truth$events
  fs <- truth$time[truth$type == "foot_strike"]
  short <- gait_window(tr, from = fs[2] + 0.05, to = fs[2] + 0.30)
  expect_no_error(ev <- gait_detect_events(short, method = "velocity", replace = TRUE))
  expect_true(is.numeric(ev$events$time))
})
