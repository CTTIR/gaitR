test_that("mean curves retain all-missing phases and finite contributors", {
  d <- expand.grid(percent = seq(0, 100, 25), cycle = 1:2,
    side = c("left", "right"), stringsAsFactors = FALSE)
  d$variable <- ifelse(d$side == "left", "LKneeAngles", "RKneeAngles")
  d$component <- "x"
  d$value <- d$percent + 2 * d$cycle
  d$value[d$percent == 50] <- NA_real_
  d$value[d$percent == 25 & d$cycle == 1] <- NA_real_
  plot <- plot_gait_curves(d, band = FALSE)
  mean_layer <- ggplot2::ggplot_build(plot)$data[[length(plot$layers)]]
  expect_equal(sum(mean_layer$x == 50), 2)
  expect_true(all(is.na(mean_layer$y[mean_layer$x == 50])))
  expect_equal(unname(mean_layer$y[mean_layer$x == 25]), c(29, 29))
  expect_equal(unname(mean_layer$y[mean_layer$x == 0]), c(3, 3))
  expect_setequal(mean_layer$linetype, c("solid", "22"))
})
