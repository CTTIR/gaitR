test_that("the Butterworth filter matches signal::filtfilt with corrected cutoff", {
  skip_if_not_installed("signal")
  tr <- gait_simulate(n_strides = 3, noise = 2, seed = 7)
  f <- gait_filter(tr, cutoff = 6)
  # Winter correction for a dual-pass second-order filter.
  wc <- 6 / ((2^(1 / 2) - 1)^(1 / 4))
  bf <- signal::butter(2, wc / (tr$rate / 2))
  v <- gait_point(tr, "LHEE")[, "z"]
  ref <- as.numeric(signal::filtfilt(bf, v))
  got <- gait_point(f, "LHEE")[, "z"]
  mid <- 50:(length(v) - 50)
  expect_lt(max(abs(got[mid] - ref[mid])), 0.5)
  # Filtering removes most of the added noise.
  truth <- gait_point(gait_simulate(n_strides = 3, seed = 7), "LHEE")[, "z"]
  expect_lt(stats::sd(got[mid] - truth[mid]), stats::sd(v[mid] - truth[mid]))
})

test_that("gaps are filled and residual analysis suggests a cutoff", {
  tr <- gait_simulate(n_strides = 3, noise = 1, seed = 8)
  tr$points[100:105, "LHEE", ] <- NA
  g <- gait_fill_gaps(tr, max_gap = 10)
  expect_false(anyNA(g$points[100:105, "LHEE", ]))
  fc <- gait_residual_cutoff(g, points = "LHEE")
  expect_true(is.numeric(fc$cutoff) && all(fc$cutoff > 1 & fc$cutoff < 20))
})

test_that("axes and passes are detected", {
  tr <- gait_simulate(n_strides = 4, passes = 2, seed = 1)
  ax <- gait_axes(tr)
  expect_equal(ax$vertical, "z")
  expect_equal(ax$progression, "x")
  ps <- gait_passes(tr)
  expect_setequal(stats::na.omit(unique(ps$pass)), 1:2)
  expect_true(any(is.na(ps$pass)))
  expect_equal(gait_find_marker(tr, "heel", "left"), "LHEE")
})

test_that("the pelvis centre bridges single missing markers", {
  tr <- gait_simulate(n_strides = 3)
  ref <- gaitR:::.pelvis_centre(tr)
  nm <- gait_find_marker(tr, "psis", "left")
  skip_if(is.na(nm))
  i <- match(nm, gait_point_names(tr))
  tr$points[10:20, i, ] <- NA
  pc <- gaitR:::.pelvis_centre(tr)
  expect_false(anyNA(pc[10:20, ]))
  expect_equal(pc[1:9, ], ref[1:9, ])
})

test_that("short overground windows are not taken for treadmill walking", {
  tr <- gait_simulate(n_strides = 6, speed = 1.3)
  short <- gait_window(tr, 1, 1.3)
  expect_false(gait_axes(short)$treadmill)
})
