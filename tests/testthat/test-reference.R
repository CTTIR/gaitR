test_that("Gait Profile Score follows Baker et al. (2009)", {
  vars <- data.frame(
    variable = c("PelvisAngles", "PelvisAngles", "PelvisAngles", "HipAngles", "HipAngles",
                 "HipAngles", "KneeAngles", "AnkleAngles", "FootProgressAngles"),
    component = c("x", "y", "z", "x", "y", "z", "x", "x", "z"))
  pct <- seq(0, 100, by = 2)
  ref <- do.call(rbind, lapply(seq_len(nrow(vars)), function(i) {
    data.frame(variable = vars$variable[i], component = vars$component[i], percent = pct,
               mean = sin(pct / 10) * i, sd = 1, n = 10L)
  }))
  # constant offsets: GVS equals the offset
  off_l <- c(1, 2, 3, 4, 5, 6, 7, 8, 9)
  off_r <- c(10, 20, 30, 1, 1, 1, 1, 1, 1)
  dat <- do.call(rbind, lapply(seq_len(nrow(vars)), function(i) {
    rbind(
      data.frame(variable = paste0("L", vars$variable[i]), component = vars$component[i],
                 side = "left", cycle = 1L, percent = pct,
                 value = sin(pct / 10) * i + off_l[i]),
      data.frame(variable = paste0("R", vars$variable[i]), component = vars$component[i],
                 side = "right", cycle = 1L, percent = pct,
                 value = sin(pct / 10) * i - off_r[i]))
  }))
  g <- gait_profile_score(dat, ref)
  gv <- g[g$variable != "GPS", ]
  expect_equal(gv$gvs[gv$side == "left"], off_l)
  expect_equal(gv$gvs[gv$side == "right"], off_r)
  gps <- stats::setNames(g$gvs[g$variable == "GPS"], g$side[g$variable == "GPS"])
  expect_equal(gps[["left"]], sqrt(mean(off_l^2)))
  expect_equal(gps[["right"]], sqrt(mean(off_r^2)))
  # overall: 9 left + 6 right (pelvis once)
  expect_equal(gps[["both"]], sqrt(mean(c(off_l, off_r[4:9])^2)))
  one_pelvis <- dat[dat$variable != "RPelvisAngles", ]
  partial <- gait_profile_score(one_pelvis, ref, allow_partial = TRUE)
  overall <- partial[partial$side == "both", ]
  expect_true(overall$complete)
  expect_equal(overall$n_variables, 15L)
  expect_equal(overall$missing, "")
  expect_equal(overall$gvs, gps[["both"]])
})

test_that("incomplete profiles require explicit partial scoring", {
  d <- data.frame(variable = "LKneeAngles", component = "x", side = "left",
                   cycle = 1L, percent = 0:100, value = 5)
  ref <- data.frame(variable = "KneeAngles", component = "x", percent = 0:100,
                    mean = 0, sd = 1, n = 10)
  expect_error(gait_profile_score(d, ref), "incomplete")
  g <- gait_profile_score(d, ref, allow_partial = TRUE)
  p <- g[g$variable == "partial_GPS", ]
  expect_equal(nrow(p), 1L)
  expect_equal(p$side, "left")
  expect_equal(p$n_variables, 1L)
  expect_equal(p$n_expected, 9L)
  expect_false(p$complete)
  expect_equal(p$gvs, 5)
  expect_match(p$missing, "HipAngles")
  expect_false(any(g$variable == "GPS"))
})

test_that("partial waveform coverage is not silently extrapolated", {
  d <- data.frame(variable = "LKneeAngles", component = "x", side = "left",
                   percent = 10:90, value = 5)
  ref <- data.frame(variable = "KneeAngles", component = "x", percent = 0:100,
                    mean = 0, sd = 1, n = 10)
  vars <- data.frame(variable = "KneeAngles", component = "x")
  expect_error(gait_profile_score(d, ref, variables = vars), "coverage|incomplete")
  d <- data.frame(variable = "LKneeAngles", component = "x", side = "left",
                   percent = 0:100, value = 5)
  d$value[51] <- NA_real_
  expect_error(gait_profile_score(d, ref, variables = vars), "coverage|incomplete")
  expect_error(gait_profile_score(d[-51, ], ref, variables = vars), "coverage|incomplete")
  d$value <- 5
  expect_error(gait_profile_score(d, ref[-51, ], variables = vars), "coverage|incomplete")
})

test_that("normative references weight people equally and validate identities", {
  one <- data.frame(variable = "LKneeAngles", component = "x", side = "left",
                     percent = 0:100, value = 0)
  two <- transform(one, value = 10)
  ref <- gait_reference(list(A = rbind(one, one, one), B = two))
  expect_equal(ref$mean, rep(5, 101))
  expect_equal(ref$n, rep(2L, 101))
  expect_equal(ref$sd, rep(sqrt(50), 101))
  expect_error(gait_reference(list(A = one, A = two)), "subject|names")
  expect_error(gait_reference(), "input")
  mixed <- gait_reference(list(S2 = one, two))
  expect_equal(attr(mixed, "n_subjects"), 2L)
  expect_equal(mixed$mean, rep(5, 101))
})
