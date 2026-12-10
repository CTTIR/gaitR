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

test_that("velocity refinement brackets crossings and respects observed heel gaps", {
  # Isolate refinement around a known candidate while retaining the actual
  # smoothing and differentiation of analytic position trajectories.
  detector <- gaitR:::.events_velocity
  environment(detector) <- list2env(list(.events_zeni = function(...) {
    data.frame(type = c("foot_strike", "foot_off"), index = c(50, 80))
  }), parent = environment(detector))
  frame <- seq_len(100)
  pel <- cbind(x = 10 * frame, y = 0, z = 1000)
  passes <- data.frame(pass = rep(1L, 100), direction = 1)
  detect <- function(h) detector(h, h, pel,
    list(progression = "x", vertical = "z"), passes,
    rate = 100, min_stride_time = 0.7, threshold = 250)

  # Quadratic position gives linearly falling speed: 300 mm/s at frame 47
  # and 200 mm/s at frame 48, hence an exact 250 mm/s crossing at 47.5.
  crossing <- cbind(x = -(frame - 50)^2 / 2, y = 0, z = 0)
  expect_equal(detect(crossing)$index, c(47.5, 80), tolerance = 1e-10)

  # Nearly equal subthreshold speeds must not be extrapolated to a remote
  # time. The 100 ms pre-candidate search starts at frame 40.
  slow <- cbind(x = 0.1 * frame + 1e-10 * frame^2, y = 0, z = 0)
  expect_equal(detect(slow)$index, c(40, 80))
  gap <- slow
  gap[40:60, "x"] <- NA_real_
  expect_equal(detect(gap)$index, c(61, 80))
  gap <- slow
  gap[40:60, "z"] <- NA_real_
  expect_equal(detect(gap)$index, c(61, 80))
  gap[40:75, "z"] <- NA_real_
  expect_equal(detect(gap)$type, "foot_off")
  expect_equal(detect(gap)$index, 80)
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

test_that("a missed foot strike does not give a valid double stride", {
  tr <- gait_simulate(n_strides = 6, seed = 1)
  tt <- gait_time(tr)
  tr$points[tt >= 2 & tt <= 3.2, c("LHEE", "LTOE"), ] <- NA
  cy <- gait_cycles(gait_detect_events(tr))$cycles
  left <- cy[cy$side == "left", ]
  dur <- left$end_time - left$start_time
  expect_true(all(dur[left$valid] < 1.5))
  expect_true(any(grepl("opposite_events|long", left$reason)))
})

test_that("normalisation does not bridge long gaps", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5, seed = 2)))
  cy <- tr$cycles[tr$cycles$side == "left" & tr$cycles$valid, ][1, ]
  tt <- gait_time(tr)
  k <- tt > cy$start_time + 0.1 & tt < cy$end_time - 0.1
  tr$points[k, "LKneeAngles", ] <- NA
  expect_message(nd <- gait_normalise(tr, variables = "LKneeAngles"), "set to")
  c1 <- nd[nd$cycle == cy$cycle & nd$component == "x", ]
  expect_true(all(is.na(c1$value)))
  other <- nd[nd$cycle != cy$cycle & nd$component == "x", ]
  expect_true(all(is.finite(other$value)))
  # a short gap is bridged
  tr2 <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5, seed = 2)))
  k2 <- which(tt > cy$start_time + 0.3)[1:3]
  tr2$points[k2, "LKneeAngles", ] <- NA
  nd2 <- gait_normalise(tr2, variables = "LKneeAngles")
  expect_true(all(is.finite(nd2$value)))
})

test_that("treadmill walking is detected and the belt movement added back", {
  tr <- gait_simulate(n_strides = 6, seed = 5)
  tt <- gait_time(tr)
  mk <- tr$point_info$type == "marker"
  tm <- tr
  tm$points[, mk, "x"] <- tm$points[, mk, "x"] - 1300 * (tt - tt[1])
  expect_true(gait_axes(tm)$treadmill)
  ov <- gait_treadmill_to_overground(tm)
  expect_false(gait_axes(ov)$treadmill)
  ref <- gait_detect_events(tr)
  expect_message(x <- gait_detect_events(tm), "belt speed")
  a <- ref$events[ref$events$source == "algorithm", ]
  b <- x$events[x$events$source == "algorithm", ]
  expect_equal(nrow(b), nrow(a))
  expect_lt(max(abs(b$time - a$time)), 0.02)
  # lengths and speed as overground, up to the belt speed estimate
  s0 <- gait_spatiotemporal(gait_cycles(ref))
  s1 <- suppressMessages(gait_spatiotemporal(gait_cycles(x)))
  expect_equal(median(s1$stride_length, na.rm = TRUE), median(s0$stride_length, na.rm = TRUE),
               tolerance = 0.05)
  expect_error(gait_treadmill_to_overground(tm, speed = -1), "positive")
})

test_that("side markers are parsed the same way everywhere", {
  v <- c("LKneeAngles", "L_IAS", "hip_flexion_l", "knee_left", "left_knee", "knee_left_angle",
         "Right_Ankle", "CentreOfMass", "Rotation")
  expect_equal(unname(vapply(v, gaitR:::.variable_side, "")),
               c(rep("left", 6), "right", NA, NA))
  expect_equal(gaitR:::.panel_name(v), c("KneeAngles", "IAS", "hip_flexion", "knee", "knee",
                                         "knee_angle", "Ankle", "CentreOfMass", "Rotation"))
  expect_equal(gaitR:::.swap_side_names(gaitR:::.swap_side_names(v)), v)
  expect_equal(gaitR:::.swap_side_names("knee_left_angle"), "knee_right_angle")
})
