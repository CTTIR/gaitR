test_that("the example C3D file reads with points, angles and events", {
  tr <- gait_read_c3d(ext("walk_sim.c3d"))
  expect_equal(tr$rate, 100)
  expect_equal(gait_n_frames(tr), 451L)
  expect_true(all(c("LHEE", "RTOE", "LKneeAngles") %in% gait_point_names(tr)))
  expect_equal(sum(tr$events$type == "foot_strike"), 8L)
  expect_true(all(tr$events$source == "file"))
})

test_that("C3D round trip keeps data, events and drops names", {
  tr <- gait_simulate(n_strides = 3, noise = 0.3, seed = 4)
  tr$events <- tibble::tibble(side = "left", type = "foot_strike", time = 1.2,
                              frame = NA_integer_, source = "user", method = "test")
  tr$meta$subject_id <- "Jane Doe"
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, f)
  back <- gait_read_c3d(f)
  expect_equal(unname(back$points), unname(tr$points), tolerance = 1e-4)
  expect_equal(back$events$time, 1.2, tolerance = 1e-6)
  raw <- readBin(f, "raw", file.size(f))
  expect_length(grepRaw("Jane", raw), 0L)
})

test_that("DEC floats encode and decode", {
  v <- c(0, 1, -2.5, 1234.5678, 1e-3)
  expect_equal(gaitR:::.decode_floats(gaitR:::.encode_dec_floats(v), "dec"), v,
               tolerance = 1e-6)
})

test_that("the pure R reader matches c3dr", {
  skip_if_not_installed("c3dr")
  a <- gait_read_c3d(ext("walk_sim.c3d"))
  b <- gait_read_c3d(ext("walk_sim.c3d"), engine = "c3dr")
  expect_equal(unname(a$points), unname(b$points), tolerance = 1e-6)
  expect_equal(gait_point_names(a), gait_point_names(b))
})

test_that("the main subject prefix is removed and others are neutral", {
  pts <- array(1, dim = c(5, 4, 3),
               dimnames = list(NULL, c("Jane:LHEE", "Jane:RHEE", "Jane:SACR", "Prop:X"),
                               c("x", "y", "z")))
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(gait_trial(pts, rate = 100), f)
  back <- suppressMessages(gait_read_c3d(f))
  expect_equal(gait_point_names(back), c("LHEE", "RHEE", "SACR", "S2:X"))
})
