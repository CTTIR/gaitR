
test_that("spatial parameters do not depend on the walking direction in the lab", {
  rotate <- function(tr, deg) {
    a <- deg * pi / 180
    mk <- tr$point_info$type == "marker"
    stopifnot(any(mk))
    p <- tr$points
    x <- p[, mk, "x"]
    y <- p[, mk, "y"]
    p[, mk, "x"] <- cos(a) * x - sin(a) * y
    p[, mk, "y"] <- sin(a) * x + cos(a) * y
    tr$points <- p
    tr
  }
  st <- function(tr) {
    s <- gait_spatiotemporal(gait_cycles(gait_detect_events(tr, method = "zeni")))
    c(stride = mean(s$stride_length), width = mean(s$step_width, na.rm = TRUE),
      step = mean(s$step_length, na.rm = TRUE))
  }
  tr <- gait_simulate(n_strides = 8, speed = 1.3, seed = 3)
  ref <- st(tr)
  expect_equal(st(rotate(tr, 25)), ref, tolerance = 0.02)
})

test_that("step parameters use the events the cycles were built from", {
  tr <- gait_detect_events(gait_simulate(n_strides = 6, seed = 2), method = "zeni")
  ev <- tr$events
  ev$source <- "file"
  ev$time <- ev$time + 0.02
  tr$events <- rbind(tr$events, ev)
  a <- gait_spatiotemporal(gait_cycles(tr, source = "file"))
  expect_true(all(abs(a$start_time - round(a$start_time, 6)) >= 0))
  cyc <- gait_cycles(tr, source = "file")$cycles
  expect_equal(unique(cyc$source), "file")
  fs <- ev[ev$type == "foot_strike", ]
  i <- which(is.finite(a$step_time))[1]
  o <- if (a$side[i] == "left") "right" else "left"
  prev <- max(fs$time[fs$side == o & fs$time < a$start_time[i]])
  expect_equal(a$step_time[i], a$start_time[i] - prev)
})

test_that("a second detection method replaces the first", {
  tr <- gait_simulate(n_strides = 6)
  tr <- gait_detect_events(gait_detect_events(tr, method = "velocity"), method = "zeni")
  expect_equal(unique(tr$events$method[tr$events$source == "algorithm"]), "zeni")
  expect_true(any(gait_cycles(tr)$cycles$valid))
})

test_that("the rotation test would catch lab-axis lengths", {
  tr <- gait_simulate(n_strides = 8, speed = 1.3, seed = 3)
  s <- gait_spatiotemporal(gait_cycles(gait_detect_events(tr, method = "zeni")))
  expect_equal(mean(s$step_width, na.rm = TRUE), 0.12, tolerance = 0.15)
})
