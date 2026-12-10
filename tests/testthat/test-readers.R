test_that("all example formats give the same heel trajectory", {
  a <- gait_read(ext("walk_sim.c3d"))
  b <- gait_read(ext("walk_sim_nexus.csv"))
  c <- gait_read(ext("walk_sim.trc"))
  expect_equal(b$meta$system, "Vicon Nexus (CSV export)")
  expect_equal(unname(b$points[, "LHEE", ]), unname(a$points[, "LHEE", ]), tolerance = 1e-2)
  # TRC: Y up, Z right; converted from metres to millimetres.
  expect_equal(unname(c$points[, "LHEE", c(1, 2)]), unname(a$points[, "LHEE", c(1, 3)]),
               tolerance = 1e-2)
  expect_equal(gait_axes(c)$vertical, "y")
  expect_equal(nrow(b$events), 16L)
})

test_that("MOT files are read as signals in degrees", {
  m <- gait_read(ext("walk_sim_ik.mot"))
  expect_equal(ncol(m$signals), 6L)
  expect_true(all(m$signal_info$unit == "deg"))
  expect_lt(max(abs(m$signals[, "knee_angle_l"])), 90)
})

test_that("keypoint tables are read in image space", {
  k <- gait_read(ext("walk_sim_keypoints.csv"), rate = 30)
  expect_equal(k$space, "image")
  expect_equal(k$rate, 30)
  expect_true(all(c("heel_left", "foot_index_right") %in% gait_point_names(k)))
  expect_length(gait_skeleton("mediapipe33"), 33L)
  expect_length(gait_skeleton("body25"), 25L)
})

test_that("readers can be registered", {
  gait_register_reader("dummy_test", function(path, ...) gait_simulate(n_strides = 2),
                       extensions = "dummytest", description = "test")
  f <- withr::local_tempfile(fileext = ".dummytest")
  writeLines("x", f)
  expect_s3_class(gait_read(f), "gait_trial")
  expect_true("dummy_test" %in% gait_readers()$name)
  expect_error(gait_read(withr::local_tempfile(fileext = ".nothing")), "No reader")
})
