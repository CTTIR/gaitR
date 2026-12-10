test_that("image stick figures include hips and respect missing landmarks", {
  x <- gait_to_image(gait_simulate(n_strides = 2), rate = 100)
  p <- plot_stick(x, time = 1)
  pts <- p$layers[[3]]$data
  hip <- gait_point(x, "hip_left")[101, ]
  expect_true(any(abs(pts$h - hip["x"]) < 1e-8 & abs(pts$v + hip["y"]) < 1e-8))
  x$points[, "knee_left", ] <- NA_real_
  p <- plot_stick(x, time = 1)
  seg <- p$layers[[2]]$data
  ankle <- gait_point(x, "ankle_left")[101, ]
  expect_false(any(seg$side == "left" & abs(seg$h - hip["x"]) < 1e-8 &
                     abs(seg$h2 - ankle["x"]) < 1e-8, na.rm = TRUE))
})
