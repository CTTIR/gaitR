test_that("de-identification replaces names consistently", {
  tr <- gait_simulate(n_strides = 2)
  tr$meta$subject_id <- "Jane Doe"
  a <- gait_deidentify(tr, salt = "s1")
  b <- gait_deidentify(tr, salt = "s1")
  c <- gait_deidentify(tr, salt = "s2")
  expect_equal(a$meta$subject_id, b$meta$subject_id)
  expect_false(identical(a$meta$subject_id, c$meta$subject_id))
  expect_false(grepl("Jane", paste(unlist(a$meta), collapse = " ")))
  expect_error(gait_deidentify(tr), "salt")
  expect_equal(gait_deidentify(tr, id = "P01")$meta$subject_id, "P01")
})

test_that("Python layout round trip works without Python", {
  tr <- gait_detect_events(gait_simulate(n_strides = 2))
  d <- gait_to_python(tr, convert = TRUE)
  back <- gait_from_python(d)
  expect_equal(unname(back$points), unname(tr$points))
  expect_equal(back$events$time, tr$events$time)
})

test_that("2D angles and foot progression are computed", {
  tr <- gait_simulate(n_strides = 3)
  tr <- gait_angle_2d(tr, "LASI", "LKNE", "LANK", name = "knee_l")
  expect_true("knee_l" %in% colnames(tr$signals))
  expect_true(all(tr$signals[, "knee_l"] >= 0 & tr$signals[, "knee_l"] <= 180, na.rm = TRUE))
  tr <- gait_foot_progression(tr)
  expect_true(all(c("foot_progression_left", "foot_progression_right") %in%
                    colnames(tr$signals)))
})

test_that("plots are built", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5)))
  nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
  expect_s3_class(plot_gait_curves(nd, x = tr), "ggplot")
  expect_s3_class(plot_gait_events(tr), "ggplot")
  expect_s3_class(plot_spatiotemporal(gait_spatiotemporal(tr)), "ggplot")
  expect_s3_class(plot_stick(tr, time = c(0.5, 1)), "ggplot")
  expect_named(gait_colours(), c("left", "right", "both", "accent", "band"))
  expect_s3_class(theme_gait(), "theme")
})
