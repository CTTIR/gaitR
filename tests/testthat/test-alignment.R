test_that("paired anchors recover a known offset and clock drift", {
  x <- vancriekinge_trials$healthy_1
  y <- gait_synchronise(x, c(1, 2, 4), c(1, 2, 4) * 1.002 + 0.4, drift = TRUE)
  expect_equal(attr(y, "clock_fit")$offset, 0.4)
  expect_equal(attr(y, "clock_fit")$scale, 1.002)
  expect_equal(y$points, x$points)
  expect_equal(y$analogs, x$analogs)
  expect_equal(gait_time(y), 0.4 + 1.002 * gait_time(x))
  expect_equal(y$events$time, 0.4 + 1.002 * x$events$time)
  expect_equal(y$analog_rate, x$analog_rate / 1.002)
  expect_equal(y$rate, x$rate / 1.002)
  expect_equal(nrow(y$cycles), 0)
  expect_no_error(validate_gait_trial(y))
  offset <- gait_synchronise(x, c(1, 2, 3), c(1.19, 2.2, 3.21))
  expect_equal(attr(offset, "clock_fit")$offset, 0.2)
  expect_equal(attr(offset, "clock_fit")$anchors$residual_s, c(-0.01, 0, 0.01))
  expect_error(gait_synchronise(x, c(1, 1), c(2, 3)), "distinct")
  expect_error(gait_synchronise(x, 1, 2, drift = TRUE), "two anchors")
  expect_error(gait_synchronise(x, c(1, 2), c(2, 1), drift = TRUE), "positive scale")
})

test_that("resampling suppresses aliased energy and preserves the analog clock", {
  rate <- 200
  time <- (0:999) / rate
  signals <- cbind(low = sin(2 * pi * 2 * time), high = sin(2 * pi * 85 * time))
  x <- gait_trial(rate = rate, signals = signals,
                   analogs = matrix(1, 5000, 1, dimnames = list(NULL, "force")),
                   analog_rate = 1000, analog_unit = "N", start_time = 5)
  y <- gait_resample(x, 50)
  t <- gait_time(y) - y$start_time
  middle <- t >= 1 & t <= 4
  expect_equal(gait_n_frames(y), 250)
  expect_equal(y$start_time, 5)
  expect_lt(max(abs(y$signals[middle, "low"] - sin(2 * pi * 2 * t[middle]))), 0.03)
  expect_lt(max(abs(y$signals[middle, "high"])), 0.02)
  expect_equal(y$analogs, x$analogs)
  expect_equal(y$analog_rate, x$analog_rate)
  expect_no_error(validate_gait_trial(y))
  unfiltered <- gait_resample(x, 50, antialias = FALSE)
  expect_gt(max(abs(unfiltered$signals[middle, "high"])), 0.9)
})

test_that("resampling never hides gaps or extrapolates samples", {
  x <- gait_trial(rate = 100, signals = cbind(signal = 0:99))
  x$signals[52, 1] <- NA_real_
  y <- gait_resample(x, 10, antialias = FALSE)
  expect_true(is.na(y$signals[7, 1]))
  expect_equal(unname(y$signals[5, 1]), 40)
  z <- gait_resample(x, 1000)
  expect_equal(gait_n_frames(z), 1000)
  expect_true(all(is.na(tail(z$signals[, 1], 9))))
  expect_true(all(is.na(z$signals[502:520, 1])))
  expect_equal(gait_resample(x, 100), x)
  expect_error(gait_resample(x, Inf), "rate")
  expect_error(gait_resample(x, 0), "rate")
  expect_error(gait_resample(x, 20, antialias = NA), "antialias")
})

test_that("rigid alignment recovers a known rotation on held-out landmarks", {
  a <- rbind(c(0, 0, 0), c(3, 0, 0), c(0, 2, 0), c(0, 0, 5))
  # Independent exact 90-degree rotation about z plus translation.
  target <- cbind(-a[, 2] + 7, a[, 1] - 4, a[, 3] + 2)
  fit <- gait_align_landmarks(a, target)
  expect_equal(fit$rms, 0, tolerance = 1e-12)
  expect_equal(det(fit$rotation), 1)
  held <- rbind(c(1, 2, 3), c(-2, 5, 7))
  mapped <- sweep(held %*% fit$rotation, 2, fit$translation, "+")
  expect_equal(unname(mapped), unname(cbind(-held[, 2] + 7, held[, 1] - 4, held[, 3] + 2)))
  mirror <- a
  mirror[, 1] <- -mirror[, 1]
  reflected <- gait_align_landmarks(a, mirror)
  expect_equal(det(reflected$rotation), 1)
  expect_gt(reflected$rms, 0.1)
  fit_na <- gait_align_landmarks(rbind(a, c(NA, NA, NA)), rbind(target, c(0, 0, 0)))
  expect_equal(fit_na$excluded, 5L)
  expect_equal(fit_na$included, 1:4)
  expect_error(gait_align_landmarks(cbind(1:4, 0, 0), cbind(1:4, 0, 0)), "collinear")
})

test_that("calibrated projection follows the analytic pinhole model", {
  K <- matrix(c(800, 0, 320, 0, 600, 240, 0, 0, 1), 3, byrow = TRUE)
  p <- rbind(c(0, 0, 2), c(1, 1, 2), c(-2, 1, 4), c(1, 1, -1), c(NA, 0, 1))
  image <- gait_project_calibrated(p, K)
  expect_equal(image$x[1:3], c(320, 720, -80))
  expect_equal(image$y[1:3], c(240, 540, 390))
  expect_identical(image$visible, c(TRUE, TRUE, TRUE, FALSE, FALSE))
  expect_true(all(is.na(image$x[4:5])))
  shifted <- gait_project_calibrated(rbind(c(0, 0, 0)), K, translation = c(1, 2, 4))
  expect_equal(shifted$x, 520)
  expect_equal(shifted$y, 540)
  expect_error(gait_project_calibrated(p, K, rotation = diag(c(-1, 1, 1))), "reflection")
  expect_error(gait_project_calibrated(p, diag(c(-1, 1, 1))), "intrinsics")
})
