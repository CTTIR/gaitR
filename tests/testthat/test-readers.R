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

test_that("TRC unknown spatial units cannot silently become millimetres", {
  text <- readLines(ext("walk_sim.trc"))
  header <- grep("^DataRate", text)[1]
  keys <- strsplit(text[header], "\t")[[1]]
  values <- strsplit(text[header + 1L], "\t")[[1]]
  values[match("Units", keys)] <- "furlong"
  text[header + 1L] <- paste(values, collapse = "\t")
  path <- withr::local_tempfile(fileext = ".trc")
  writeLines(text, path)
  expect_error(gait_read_trc(path), "Unsupported TRC coordinate unit")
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

test_that("keypoint tables counted from frame 0 keep landmarks and frames apart", {
  df <- data.frame(frame = rep(0:2, each = 2), landmark = rep(c("heel_left", "heel_right"), 3),
                   x = c(10, 20, 11, 21, 12, 22), y = 5, confidence = c(0.9, 0.9, 0.1, 0.9, 0.9, 0.9))
  tr <- gait_keypoints_from_table(df, rate = 30)
  expect_equal(unname(gait_point(tr, "heel_left")[, 1]), c(10, 11, 12))
  expect_equal(unname(gait_point(tr, "heel_right")[, 1]), c(20, 21, 22))
  lo <- gait_keypoints_from_table(df, rate = 30, min_confidence = 0.5)
  expect_true(is.na(gait_point(lo, "heel_left")[2, 1]))
  expect_error(gait_keypoints_from_table(df), "rate")
  expect_error(gait_keypoints_from_table(rbind(df, df), rate = 30), "once")
})

test_that("normalised keypoints slightly outside the image are still converted", {
  df <- data.frame(frame = rep(1:20, each = 2), landmark = rep(c("a", "b"), 20),
                   x = c(-0.004, rep(0.5, 39)), y = 0.5)
  tr <- gait_keypoints_from_table(df, rate = 30, image_size = c(1000, 800))
  expect_equal(unname(gait_point(tr, "b")[1, 1:2]), c(500, 400))
})

test_that("MOT/STO files convert only rotational coordinates", {
  f <- withr::local_tempfile(fileext = ".sto")
  writeLines(c("so", "inDegrees=no", "endheader",
               "time\thip_flexion_r\tpelvis_tx\tsoleus_r\tground_force_vy",
               "0\t0.5\t1.0\t1200\t700", "0.01\t0.6\t1.01\t1210\t710"), f)
  tr <- gait_read_mot(f)
  expect_equal(unname(tr$signals[1, ]), c(0.5 * 180 / pi, 1.0, 1200, 700))
  expect_equal(tr$signal_info$unit, c("deg", "m", "", "N"))
  g <- withr::local_tempfile(fileext = ".mot")
  writeLines(c("ik", "endheader", "time\tknee_angle_r", "0\t30", "0.01\t31"), g)
  expect_equal(unname(gait_read_mot(g)$signals[, 1]), c(30, 31))
})
