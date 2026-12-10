test_that("one camera translation preserves distances between landmarks", {
  x <- gait_simulate(n_strides = 3, seed = 12)
  im <- gait_to_image(x, rate = x$rate, px_per_mm = 0.3)
  expect_equal(gait_point(im, "foot_index_left")[, "x"] -
                 gait_point(im, "heel_left")[, "x"],
               0.3 * (gait_point(x, "LTOE")[, "x"] -
                        gait_point(x, "LHEE")[, "x"]), tolerance = 1e-8)
  front <- gait_to_image(x, view = "frontal", rate = x$rate, px_per_mm = 0.3)
  expect_equal(gait_point(front, "hip_left")[, "x"] -
                 gait_point(front, "hip_right")[, "x"],
               0.3 * (gait_point(x, "LASI")[, "y"] -
                        gait_point(x, "RASI")[, "y"]), tolerance = 1e-8)
})

test_that("projection preserves missing intervals and the acquisition clock", {
  x <- gait_simulate(n_strides = 3)
  x$points[50:60, "LHEE", ] <- NA_real_
  x$start_time <- 10
  x$events$time <- x$events$time + 10
  im <- gait_to_image(x, rate = x$rate)
  expect_equal(im$start_time, 10)
  expect_true(all(is.na(gait_point(im, "heel_left")[50:60, 1:2])))
  expect_true(all(is.finite(gait_point(im, "heel_left")[c(49, 61), 1:2])))
  expect_equal(im$confidence[50:60, "heel_left"], rep(0, 11))
})

test_that("projection rejects invalid camera settings", {
  x <- gait_simulate(n_strides = 2)
  expect_error(gait_to_image(x, rate = Inf), "rate")
  expect_error(gait_to_image(x, px_per_mm = 0), "px_per_mm")
  expect_error(gait_to_image(x, image_size = c(1920, NA)), "image_size")
  expect_error(gait_to_image(x, noise = -1), "noise")
})
