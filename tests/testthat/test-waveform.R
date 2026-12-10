test_that("waveform summaries match independent analytical examples", {
  # Difference [0,1,2,3,4]: sum=10, absolute sum=10, square sum=30.
  z <- gait_compare_waveforms(c(0, 2, 4, 6, 8), 0:4, unit = "degrees")
  expect_equal(z$summary$bias, 2)
  expect_equal(z$summary$mae, 2)
  expect_equal(z$summary$rmse, sqrt(6))
  expect_equal(z$summary$max_absolute_error, 4)
  expect_equal(z$summary$max_error_percent, 100)
  expect_equal(z$summary$correlation, 1)
  offset <- gait_compare_waveforms(0:4 + 5, 0:4)$summary
  expect_equal(c(offset$bias, offset$mae, offset$rmse, offset$correlation), c(5,5,5,1))
  # Orthogonal, mean-zero finite vectors; dot product zero, square-error sum 4.
  orthogonal <- gait_compare_waveforms(c(-1,0,1,0), c(0,1,0,-1))$summary
  expect_equal(orthogonal$correlation, 0)
  expect_equal(orthogonal$rmse, 1)
  large <- gait_compare_waveforms(c(1,2,3) * 1e307, c(1,2,3) * 1e307)$summary
  expect_equal(c(large$rmse, large$correlation), c(0, 1))
  expect_s3_class(plot_gait_waveforms(z), "ggplot")
})

test_that("waveform comparison exposes missing phases and invalid alignment", {
  a <- 0:4; a[3] <- NA_real_
  expect_error(gait_compare_waveforms(a, 0:4), "Incomplete")
  z <- gait_compare_waveforms(a, 0:4, allow_partial = TRUE)
  expect_false(z$summary$complete)
  expect_equal(z$summary$coverage_pct, 80)
  expect_equal(z$summary$n_paired, 4L)
  expect_true(is.na(z$curves$difference[3]))
  expect_equal(z$summary$rmse, 0)
  expect_error(gait_compare_waveforms(0:4, 0:4, percent = c(0,25,30,75,100)), "regular")
  expect_error(gait_compare_waveforms(0:4, 0:4, percent = 1:5), "regular")
  expect_error(gait_compare_waveforms(c(NA, NA, 1), 1:3, allow_partial = TRUE), "two finite")
  expect_error(gait_compare_waveforms(c(0,1,Inf), 1:3), "Infinite")
  constant <- gait_compare_waveforms(rep(2, 5), rep(1, 5))$summary
  expect_true(is.na(constant$correlation))
  expect_match(constant$correlation_status, "constant")
})

test_that("symmetry formulas have explicit direction and analytical values", {
  z <- gait_symmetry(c(1, 3, 10), c(1, 1, 8), unit = "s")
  expect_equal(z$symmetry_index, c(0, 100, 200 / 9))
  expect_equal(z$absolute_symmetry_index, c(0, 100, 200 / 9))
  expect_equal(z$ratio, c(1, 3, 1.25))
  expect_equal(z$log_ratio, c(0, 100 * log(3), 100 * log(1.25)))
  swapped <- gait_symmetry(z$right, z$left)
  expect_equal(swapped$symmetry_index, -z$symmetry_index)
  expect_equal(swapped$absolute_symmetry_index, z$absolute_symmetry_index)
  expect_equal(swapped$ratio, 1 / z$ratio)
  expect_equal(swapped$log_ratio, -z$log_ratio)
  scaled <- gait_symmetry(z$left * 1000, z$right * 1000)
  expect_equal(scaled$symmetry_index, z$symmetry_index)
  expect_equal(scaled$log_ratio, z$log_ratio)
})

test_that("zero, missing and unsuitable symmetry domains remain explicit", {
  z <- gait_symmetry(c(0, 1, 0, NA), c(0, 0, 1, 1))
  expect_equal(z$symmetry_index, c(NA, 200, -200, NA))
  expect_equal(z$ratio, c(NA, NA, 0, NA))
  expect_true(all(is.na(z$log_ratio)))
  expect_match(z$status[1], "both zero")
  expect_match(z$status[4], "missing")
  expect_error(gait_symmetry(-1, 1), "nonnegative")
  expect_error(gait_symmetry(c(1,2), 1), "equally sized")
  expect_error(gait_symmetry(Inf, 1), "Infinite")
  expect_error(gait_symmetry(1 + 1i, 1), "real numeric")
  huge <- gait_symmetry(1e308, 1e308)
  expect_equal(huge$symmetry_index, 0)
  expect_equal(huge$ratio, 1)
})
