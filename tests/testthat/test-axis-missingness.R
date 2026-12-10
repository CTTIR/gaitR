test_that("wholly missing pelvis data cannot create empty gait axes", {
  x <- gait_simulate(n_strides = 2)
  x$points[] <- NA_real_
  expect_error(gait_axes(x), "no finite complete pelvis")
  expect_silent(tryCatch(gait_axes(x), error = function(e) NULL))
})

test_that("axis inference uses an observed contralateral foot when preferred labels are empty", {
  x <- gait_simulate(n_strides = 3)
  x$vertical <- NA_character_
  baseline <- gait_axes(x)
  left <- unique(c(gait_find_marker(x, "heel", "left"),
                   gait_find_marker(x, "ankle", "left")))
  x$points[, left[!is.na(left)], ] <- NA_real_
  axes <- gait_axes(x)
  expect_equal(axes$vertical, baseline$vertical)
  expect_equal(axes$vertical_sign, baseline$vertical_sign)
  expect_equal(axes$progression, baseline$progression)
  expect_length(axes$mediolateral, 1L)
})

test_that("a degenerate pelvis-foot height cannot define an upward direction", {
  x <- gait_simulate(n_strides = 2)
  heel <- gait_find_marker(x, "heel", "left")
  x$points[, heel, ] <- .pelvis_centre(x)
  expect_error(gait_axes(x), "Cannot determine an upward axis")
})
