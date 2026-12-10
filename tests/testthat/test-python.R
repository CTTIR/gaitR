test_that("Python dictionaries preserve clocks, units, analogs and processing history", {
  pts <- array(1:90, c(10, 3, 3), dimnames = list(NULL, c("A", "B", "C"), c("x", "y", "z")))
  tr <- gait_trial(pts, rate = 100, signals = matrix(1:20, 10, 2),
                   signal_unit = c("deg", "N"), analogs = matrix(1:400, 200, 2),
                   analog_rate = 2000, analog_unit = c("V", "N"), start_time = 17.5,
                   events = data.frame(side = "left", type = "foot_strike", time = 17.52))
  d <- gait_to_python(tr, convert = TRUE)
  back <- gait_from_python(d)
  expect_equal(back$points, tr$points)
  expect_equal(back$signals, tr$signals)
  expect_equal(back$signal_info, tr$signal_info)
  expect_equal(back$analogs, tr$analogs)
  expect_equal(back$analog_info, tr$analog_info)
  expect_equal(back$analog_rate, tr$analog_rate)
  expect_equal(back$start_time, tr$start_time)
  expect_equal(back$events$frame, 3L)
  expect_equal(back$provenance$source, tr$provenance$source)
  expect_equal(head(back$provenance$log$step, -1), tr$provenance$log$step)
  expect_equal(tail(back$provenance$log$step, 1), "from_python")
  expect_equal(nrow(back$cycles), 0L)
  d$meta$subject_id <- "P001"
  expect_equal(gait_from_python(d)$meta$subject_id, "P001")
  expect_error(gait_from_python(list()), "sampling rate")
  d$signal_names <- "one"
  expect_error(gait_from_python(d), "one name per channel")
})

test_that("actual NumPy arrays round trip without transposing their axes", {
  skip_if_not_installed("reticulate")
  skip_if(Sys.getenv("GAITR_TEST_PYTHON") != "true",
          "Set GAITR_TEST_PYTHON=true with a configured NumPy environment.")
  expect_true(reticulate::py_module_available("numpy"))
  pts <- array(seq_len(12 * 2 * 3), c(12, 2, 3),
                dimnames = list(NULL, c("LHEE", "RHEE"), c("x", "y", "z")))
  tr <- gait_trial(pts, rate = 120, start_time = 3.5,
                   signals = matrix(1:24, 12, 2), signal_unit = c("deg", "N"),
                   analogs = matrix(1:120, 60, 2), analog_rate = 600,
                   analog_unit = c("V", "V"))
  d <- gait_to_python(tr)
  expect_s3_class(d$points, "numpy.ndarray")
  back <- gait_from_python(d)
  expect_equal(back$points, tr$points)
  expect_equal(back$signals, tr$signals)
  expect_equal(back$analogs, tr$analogs)
  expect_equal(back$signal_info$unit, c("deg", "N"))
  expect_equal(back$analog_rate, 600)
  expect_equal(back$meta, tr$meta)
  expect_equal(gait_time(back), gait_time(tr))
  expect_equal(head(back$provenance$log$step, -1), tr$provenance$log$step)
})
