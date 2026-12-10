events_fixture <- function(time, side = "left", type = "foot_strike") {
  data.frame(time = time, side = rep(side, length.out = length(time)),
             type = rep(type, length.out = length(time)))
}

test_that("assignment never reuses a detection and preserves duplicate references", {
  r <- events_fixture(c(1, 1.1))
  d <- events_fixture(1.05)
  z <- gaitR:::.match_gait_events(r, d)
  expect_equal(sum(is.finite(z$matched$error)), 1L)
  expect_equal(gaitR:::.event_match_summary(z$matched)$detected_pct, 50)
  z <- gaitR:::.match_gait_events(events_fixture(c(1, 1)), events_fixture(1))
  expect_equal(z$duplicate_references, 1L)
  expect_equal(z$matched$detected_index, c(1L, NA_integer_))
})

test_that("assignment maximises matches before minimising timing cost", {
  # Greedy nearest-neighbour gives only one match; both are feasible.
  r <- events_fixture(c(0, 0.1))
  d <- events_fixture(c(-0.09, 0.04))
  z <- gaitR:::.match_gait_events(r, d, 0.1)$matched
  expect_equal(z$detected_time, c(-0.09, 0.04))
  # Among two-match assignments the minimum absolute error is 0.03.
  z <- gaitR:::.match_gait_events(events_fixture(c(1, 2)),
                                 events_fixture(c(0.9, 1.01, 2.02)), 0.2)
  expect_equal(sum(abs(z$matched$error)), 0.03)
  expect_equal(z$extra, 1L)
})

test_that("matching is order independent, side specific and inclusive at tolerance", {
  r <- events_fixture(c(0.1, 0), c("right", "left"))
  d <- events_fixture(c(0.2, 0.1), c("right", "left"))
  a <- gaitR:::.match_gait_events(r, d, 0.1)$matched
  b <- gaitR:::.match_gait_events(r[2:1, ], d[2:1, ], 0.1)$matched
  expect_equal(a$detected_time, rev(b$detected_time))
  expect_equal(a$error, c(0.1, 0.1))
  expect_error(gaitR:::.match_gait_events(r, d, Inf), "finite")
  expect_error(gaitR:::.match_gait_events(r, d, -1), "non-negative")
})

test_that("empty detections count as misses and empty windows have defined output", {
  z <- gaitR:::.match_gait_events(events_fixture(c(1, 2)), events_fixture(numeric()))
  s <- gaitR:::.event_match_summary(z$matched)
  expect_equal(s$n_missed, 2L)
  expect_equal(s$all_reference_within_20ms_pct, 0)
  expect_true(is.na(s$within_20ms_pct))
  z <- gaitR:::.match_gait_events(events_fixture(numeric()), events_fixture(1))
  expect_equal(nrow(z$matched), 0L)
  expect_length(z$extra, 0L)
  expect_equal(nrow(gaitR:::.event_match_summary(z$matched)), 0L)
})

test_that("timing accuracy distinguishes matched events from all references", {
  z <- gaitR:::.match_gait_events(events_fixture(c(1, 2)), events_fixture(1.01))
  s <- gaitR:::.event_match_summary(z$matched)
  expect_equal(s$within_20ms_pct, 100)
  expect_equal(s$all_reference_within_20ms_pct, 50)
})

test_that("dynamic assignment agrees with exhaustive small independent oracle", {
  # Enumerate every injective assignment including misses, without ordering.
  oracle <- function(r, d, tol) {
    grid <- expand.grid(rep(list(seq.int(0L, length(d))), length(r)))
    best <- c(-1, Inf)
    for (i in seq_len(nrow(grid))) {
      a <- as.integer(grid[i, ])
      if (anyDuplicated(a[a > 0])) next
      delta <- abs(r[a > 0] - d[a[a > 0]])
      if (any(delta > tol + 1e-12)) next
      score <- c(length(delta), sum(delta))
      if (score[1] > best[1] || (score[1] == best[1] && score[2] < best[2])) best <- score
    }
    best
  }
  set.seed(87)
  for (i in seq_len(30)) {
    r <- round(runif(3), 1)
    d <- round(runif(4), 1)
    hit <- gaitR:::.match_event_times(r, d, 0.3)
    expect_equal(c(sum(!is.na(hit)), sum(abs(r - d[hit]), na.rm = TRUE)), oracle(r, d, 0.3))
  }
})

test_that("public comparison preserves row identities and reports missing detections", {
  events <- data.frame(side = "left", type = "foot_strike", time = c(0.5, 0.51, 1.5),
                       source = c("file", "algorithm", "file"))
  x <- gait_trial(signals = matrix(0, 21, 1), rate = 10, events = events)
  z <- gait_compare_events(x)
  expect_equal(z$reference_index, c(1L, 3L))
  expect_equal(z$detected_index, c(2L, NA_integer_))
  expect_equal(attr(z, "summary")$n_missed, 1L)
  expect_equal(attr(z, "summary")$all_reference_within_20ms_pct, 50)
  x$events <- x$events[x$events$source == "file", ]
  z <- gait_compare_events(x)
  expect_equal(attr(z, "summary")$n_missed, 2L)
  expect_equal(attr(z, "summary")$detected_pct, 0)
  expect_equal(nrow(attr(z, "extra")), 0L)
})

test_that("public comparison has defined empty edge windows and validates parameters", {
  x <- gait_trial(signals = matrix(0, 21, 1), rate = 10,
    events = data.frame(side = "left", type = "foot_strike", time = c(0.2, 0.21),
                         source = c("file", "algorithm")))
  z <- gait_compare_events(x, edge = 0.5)
  expect_equal(nrow(z), 0L)
  expect_equal(nrow(attr(z, "summary")), 0L)
  expect_equal(nrow(attr(z, "extra")), 0L)
  expect_error(gait_compare_events(x, edge = Inf), "finite")
  expect_error(gait_compare_events(x, reference = "file", detected = "file"), "different")
})

test_that("detections in unlabelled groups remain visible without counting as assessed extras", {
  r <- events_fixture(c(1, 2))
  d <- events_fixture(c(1.5, 1.6), c("right", "left"))
  z <- gaitR:::.match_gait_events(r, d)
  expect_equal(z$extra, 2L)
  expect_equal(z$unassessed, 1L)
  expect_equal(sum(is.finite(z$matched$error)), 0L)
})
