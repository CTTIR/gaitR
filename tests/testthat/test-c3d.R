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

test_that("C3D writing rejects unsupported analog sampling ratios before writing", {
  pts <- array(1, c(60, 1, 3), dimnames = list(NULL, "M1", c("x", "y", "z")))
  for (analog_rate in c(1000, 30)) {
    tr <- gait_trial(pts, rate = 60,
      analogs = matrix(seq_len(analog_rate), ncol = 1,
                       dimnames = list(NULL, "A1")), analog_rate = analog_rate)
    f <- withr::local_tempfile(fileext = ".c3d")
    expect_error(gait_write_c3d(tr, f), "positive integer multiple")
    expect_false(file.exists(f))
  }
})

test_that("integer analog sampling ratios preserve samples and recording duration", {
  pts <- array(seq_len(60 * 3), c(60, 1, 3),
               dimnames = list(NULL, "M1", c("x", "y", "z")))
  an <- matrix(seq_len(1200), ncol = 1, dimnames = list(NULL, "A1"))
  tr <- gait_trial(pts, rate = 60, analogs = an, analog_rate = 1200)
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, f)
  back <- gait_read_c3d(f)
  expect_equal(back$rate, 60)
  expect_equal(back$analog_rate, 1200)
  expect_equal(back$points, tr$points)
  expect_equal(back$analogs, tr$analogs)
  expect_equal(gait_n_frames(back) / back$rate, 1)
  expect_equal(nrow(back$analogs) / back$analog_rate, 1)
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

test_that("readers keep the file name but never the directory path", {
  d <- file.path(withr::local_tempdir(), "Patient_Doe_John")
  dir.create(d)
  f <- file.path(d, "walk.c3d")
  file.copy(ext("walk_sim.c3d"), f)
  tr <- suppressMessages(gait_read_c3d(f))
  expect_false(any(grepl("Doe", c(tr$provenance$source, gait_history(tr)$details))))
  expect_true(any(grepl("walk.c3d", gait_history(tr)$details, fixed = TRUE)))
})

test_that("the C3D writer handles more than 255 points, channels and events", {
  n <- 50L
  pts <- array(rnorm(n * 300 * 3), dim = c(n, 300, 3),
               dimnames = list(NULL, sprintf("M%03d", 1:300), c("x", "y", "z")))
  an <- matrix(seq_len(n * 2 * 300), ncol = 300, dimnames = list(NULL, sprintf("A%03d", 1:300)))
  ev <- data.frame(side = rep(c("left", "right"), 150), type = "foot_strike",
                   time = seq(0, 0.49, length.out = 300))
  tr <- gait_trial(points = pts, rate = 100, analogs = an, analog_rate = 200, events = ev,
                   space = "lab", vertical = "z")
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, f)
  back <- suppressMessages(gait_read_c3d(f))
  expect_equal(dimnames(back$points)[[2]], sprintf("M%03d", 1:300))
  expect_equal(unname(back$analogs[, 300]), unname(an[, 300]), tolerance = 1e-6)
  expect_equal(nrow(back$events), 300)
})

test_that("the C3D writer converts metres to millimetres", {
  pts <- array(1.5, dim = c(10, 1, 3), dimnames = list(NULL, "M1", c("x", "y", "z")))
  tr <- gait_trial(points = pts, rate = 100, point_unit = "m", space = "lab", vertical = "z")
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, f)
  expect_equal(unname(suppressMessages(gait_read_c3d(f))$points[1, 1, 1]), 1500)
})

test_that("point types and units survive a C3D round trip", {
  tr <- gait_simulate(n_strides = 5, seed = 4)
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, f)
  back <- gait_read_c3d(f)
  ty <- stats::setNames(back$point_info$type, back$point_info$name)
  expect_identical(unname(ty[tr$point_info$name]), tr$point_info$type)
  expect_true(any(back$point_info$type == "angle"))
  expect_equal(unique(back$point_info$unit[back$point_info$type == "angle"]), "deg")
  # all model outputs are normalised by default
  cy <- gait_cycles(gait_detect_events(back))
  expect_true(all(c("LKneeAngles", "RKneeAngles") %in% gait_normalise(cy)$variable))
})

test_that("positions stored in metres are converted to millimetres", {
  tr <- gait_simulate(n_strides = 3, seed = 6)
  mk <- tr$point_info$type == "marker"
  m <- tr
  m$points[, mk, ] <- m$points[, mk, ] / 1000
  m$point_info$unit[mk] <- "m"
  f <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(m, f)
  back <- gait_read_c3d(f)
  expect_equal(unique(back$point_info$unit[back$point_info$type == "marker"]), "mm")
  expect_equal(gait_point(back, "LHEE"), gait_point(tr, "LHEE"), tolerance = 1e-4,
               ignore_attr = TRUE)
  expect_equal(unique(back$point_info$unit[back$point_info$type == "angle"]), "deg")
})

test_that("force plates and kinetic units survive writing", {
  tr <- gait_simulate(n_strides = 3, seed = 4)
  n <- gait_n_frames(tr) * 10L
  load <- seq_len(n) > n / 4 & seq_len(n) < n / 2
  w <- matrix(0, n, 6, dimnames = list(NULL, paste0(c("Fx", "Fy", "Fz", "Mx", "My", "Mz"), 1)))
  w[load, ] <- rep(c(30, -10, 650, 650 * 20, -650 * 50, 0), each = sum(load))
  tr$analogs <- w
  tr$analog_rate <- tr$rate * 10
  tr$analog_info <- tibble::tibble(name = colnames(w), unit = c("N", "N", "N", "Nmm", "Nmm", "Nmm"))
  tr$provenance$c3d_parameters <- list(FORCE_PLATFORM = list(
    USED = 1L, TYPE = 2L, CHANNEL = 1:6, ORIGIN = c(0, 0, -40),
    CORNERS = c(1250, 300, 0, 1250, -100, 0, 750, -100, 0, 750, 300, 0)))
  out <- withr::local_tempfile(fileext = ".c3d")
  gait_write_c3d(tr, out)
  back <- suppressMessages(gait_read_c3d(out))
  a <- gait_forceplates(tr)
  b <- gait_forceplates(back)
  expect_length(b, 1L)
  expect_equal(b[[1]]$cop, a[[1]]$cop, tolerance = 1e-3)
  expect_equal(b[[1]]$force, a[[1]]$force, tolerance = 1e-3)
  u <- function(t) unique(t$point_info$unit[t$point_info$type == "moment"])
  if (length(u(tr))) expect_equal(u(back), u(tr))
})
