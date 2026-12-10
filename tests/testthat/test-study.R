test_that("study identity and ordering are explicit", {
  tr <- gait_simulate(n_strides = 3)
  m <- data.frame(trial_id = c("t2", "t1"), subject = "P1", visit = c("after", "before"))
  s <- gait_study(list(t1 = tr, t2 = tr), m)
  expect_equal(s$metadata$visit, c("before", "after"))
  expect_error(gait_study(list(tr), m), "unique")
  expect_error(gait_study(list(t1 = tr, t2 = tr), m[1, ]), "exactly once")
  m$subject[1] <- NA
  expect_error(gait_study(list(t1 = tr, t2 = tr), m), "non-missing")
})

test_that("study extraction preserves values, units and trial identity", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 3)))
  s <- gait_study(list(t1 = tr), data.frame(trial_id = "t1", subject = "P1", visit = "v1"))
  d <- gait_study_parameters(s)
  expect_setequal(d$parameter, c("stride_time", "step_time", "cadence", "stance_pct",
    "swing_pct", "double_support_pct", "stride_length", "step_length", "step_width", "speed"))
  expect_equal(d$value[d$parameter == "stride_time"], gait_spatiotemporal(tr)$stride_time)
  expect_true(all(d$trial_id == "t1"))
  expect_equal(unique(d$unit[d$parameter == "speed"]), "m/s")
  s$trials$t1$cycles <- s$trials$t1$cycles[0, ]
  expect_error(gait_study_parameters(s), "t1")
})

test_that("longitudinal means weight trials equally and preserve missing visits", {
  # Three cycles in A vs one in B: visit mean is (2 + 10)/2 = 6, not 4.
  d <- data.frame(subject = c(rep("P1", 6), "P2", "P3"),
    visit = c(rep("pre", 4), "post", "post", "pre", "post"),
    trial_id = c("A", "A", "A", "B", "C", "C", "D", "E"),
    side = "left", parameter = "speed", unit = "m/s", value = c(1, 2, 3, 10, 7, NA, 5, NA))
  z <- gait_longitudinal(d, "pre", "post")
  expect_equal(z$baseline_mean[1], 6)
  expect_equal(z$change[1], 1)
  expect_equal(z$baseline_n_values[1], 4)
  expect_equal(z$baseline_n_trials[1], 2)
  expect_equal(z$followup_n_missing[1], 1)
  expect_equal(z$status, c("paired", "followup unavailable", "neither visit available"))
  expect_true(all(is.na(z$change[-1])))
  bad <- d; bad$unit[1] <- "cm/s"
  expect_error(gait_longitudinal(bad, "pre", "post"), "one unit")
  bad <- d; bad$subject[1] <- "wrong"
  expect_error(gait_longitudinal(bad, "pre", "post"), "one participant")
  expect_error(gait_longitudinal(d, "pre", "pre"), "distinct")
  d$condition <- c(rep("level", 6), "ramp", "ramp")
  expect_equal(nrow(gait_longitudinal(d, "pre", "post", by = "condition")), 3)
})

test_that("stratified references retain equal participant weighting", {
  # P1 has ten cycles, P2 one: population mean remains (0 + 10)/2 = 5.
  d <- data.frame(subject = c(rep("P1", 10), "P2", "P3", "P4"),
    variable = "LKneeAngles", component = "x", side = "left", percent = 0,
    value = c(rep(0, 10), 10, 20, 40))
  p <- data.frame(subject = paste0("P", 1:4), group = c("a", "a", "b", "b"))
  refs <- gait_reference_stratified(d, p, "group", source = "synthetic v1")
  expect_equal(refs$references[[1]]$mean, 5)
  expect_equal(refs$references[[2]]$mean, 30)
  expect_equal(refs$references[[1]]$sd, sqrt(50))
  expect_equal(refs$strata$n_subjects_total, c(2L, 2L))
  expect_equal(refs$strata$n_subjects_finite, c(2L, 2L))
  expect_equal(attr(refs$references[[1]], "source"), "synthetic v1")
  expect_error(gait_reference_stratified(d, p, "group", min_subjects = 3), "fewer")
  expect_error(gait_reference_stratified(d, p[-1, ], "group"), "unmatched")
  p$group[1] <- NA
  expect_error(gait_reference_stratified(d, p, "group"), "non-missing")
})

test_that("stratum membership and finite contributors have separate denominators", {
  d <- data.frame(subject = c("P1", "P2", "P3"), variable = "LKneeAngles",
    component = "x", side = "left", percent = 0, value = c(0, 10, NA_real_))
  p <- data.frame(subject = d$subject, group = "a")
  refs <- gait_reference_stratified(d, p, "group")
  expect_equal(refs$strata$n_subjects_total, 3L)
  expect_equal(refs$strata$n_subjects_finite, 2L)
  expect_equal(attr(refs$references[[1]], "n_subjects"), 2L)
  expect_equal(refs$references[[1]]$n, 2L)
  expect_error(gait_reference_stratified(d, p, "group", min_subjects = 3), "finite curves")
})

test_that("longitudinal grouping cannot collide or hide missing trials", {
  d <- data.frame(subject = "P1", visit = c("pre", "post", "pre", "post"),
    trial_id = c("t1", "t2", "t3", "t4"), side = "left", parameter = "speed",
    unit = "m/s", value = c(1, 2, 10, 12), group = c("a/b", "a/b", "a", "a"),
    condition = c("c", "c", "b/c", "b/c"), cycle = 1)
  z <- gait_longitudinal(d, "pre", "post", by = c("group", "condition"))
  expect_equal(z$change, c(1, 2))
  expect_error(gait_longitudinal(rbind(d, d[1, ]), "pre", "post"), "occurs more than once")
  d$value[1] <- NA_real_
  z <- gait_longitudinal(d, "pre", "post", by = c("group", "condition"))
  expect_equal(z$baseline_n_trials[1], 0)
  expect_equal(z$baseline_n_trials_total[1], 1)
  expect_equal(z$baseline_n_missing[1], 1)
  expect_equal(z$status[1], "baseline unavailable")
})
