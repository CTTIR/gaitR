test_that("independent agreement reproduces the Bland-Altman PEFR example", {
  large <- c(494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427)
  small <- c(512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451)
  a <- gait_agreement(large, small)$summary
  expect_equal(a$bias, -2.117647058823529)
  expect_equal(a$sd_difference, 38.765129873607378, tolerance = 1e-10)
  expect_equal(a$bias_low, -22.048837696642877, tolerance = 1e-8)
  expect_equal(a$bias_high, 17.813543578995819, tolerance = 1e-8)
  expect_equal(a$n_participants, 17L)
  expect_equal(a$n_pairs, 17L)
  expect_equal(a$lower, -78.095905467111749, tolerance = 1e-8)
  expect_equal(a$upper, 73.860611349464662, tolerance = 1e-8)
})

test_that("unequal repeated pairs reproduce the published 2007 variance decomposition", {
  d <- read.csv(test_path("fixtures", "statistics", "bland-altman-2007.csv"))
  a <- gait_agreement(d$rv, d$ic, subject = d$subject, bootstrap = 0)$summary
  expect_equal(a$n_pairs, 60L)
  expect_equal(a$n_participants, 12L)
  expect_equal(c(a$min_repeats, a$max_repeats), c(3L, 6L))
  expect_equal(a$bias, .602166666666667, tolerance = 1e-12)
  expect_equal(a$within_variance, .170714026, tolerance = 1e-6)
  expect_equal(a$between_variance, .81062203, tolerance = 1e-6)
  expect_equal(a$sd_difference, .99062408, tolerance = 1e-6)
  # Published endpoints round z to1.96; gaitR uses the precise normal quantile.
  expect_equal(a$lower, -1.3394565, tolerance = 5e-5)
  expect_equal(a$upper, 2.5437899, tolerance = 5e-5)
  expect_equal(a$participant_mean_bias, .709236111111111, tolerance = 1e-12)
  expect_false(a$variance_truncated)
})

test_that("cluster bootstrap preserves participants and restores RNG state", {
  d <- read.csv(test_path("fixtures", "statistics", "bland-altman-2007.csv"))
  set.seed(87)
  before <- .Random.seed
  a <- gait_agreement(d$rv, d$ic, d$subject, bootstrap = 300, seed = 41)
  expect_identical(.Random.seed, before)
  b <- gait_agreement(d$rv, d$ic, d$subject, bootstrap = 300, seed = 41)
  expect_identical(a$bootstrap, b$bootstrap)
  expect_true(all(is.finite(unlist(a$summary[c("bias_low", "bias_high", "lower_low", "upper_high")]))))
  expect_equal(a$summary$n_bootstrap_valid, 300L)
  # Resampling 12 whole participants should give a much wider bias CI than
  # pretending these 60 correlated pairs were independent participants.
  independent <- gait_agreement(d$rv, d$ic)$summary
  expect_gt(a$summary$bias_high - a$summary$bias_low,
            independent$bias_high - independent$bias_low)
  expect_s3_class(plot_gait_agreement(a, unit = "%"), "ggplot")
})

test_that("agreement exposes exclusions and variance-boundary cases", {
  a <- gait_agreement(rep(2, 4), rep(1, 4))$summary
  expect_equal(c(a$bias, a$lower, a$upper), c(1,1,1))
  expect_equal(a$sd_difference, 0)
  expect_error(gait_agreement(c(1,NA,3), 1:3), "Missing")
  b <- gait_agreement(c(1,NA,3), 1:3, na_action = "complete")$summary
  expect_equal(b$n_omitted_pairs, 1L)
  expect_equal(b$n_participants, 2L)
  expect_error(gait_agreement(1:4, 1:4, subject = rep("one", 4)), "two independent")
  expect_error(gait_agreement(1:4, 1:4, bootstrap = 1), "200")
  expect_error(gait_agreement(1:4, c(1,2,3,Inf)), "Infinite")
  d <- rep(c(-1,1), 4)
  c <- gait_agreement(d, rep(0,8), rep(1:4, each=2), bootstrap=0)$summary
  expect_true(c$variance_truncated)
  expect_lt(c$between_variance_untruncated, 0)
  expect_equal(c$between_variance, 0)
  expect_equal(c$sd_difference, sqrt(2))
  rare <- gait_agreement(c(0,1,3), c(0,0,0), c("A","B","B"), bootstrap = 200)
  expect_match(rare$summary$ci_method, "not estimable")
  expect_true(is.na(rare$summary$bias_low))
})
test_that("agreement requires real vectors rather than multichannel arrays", {
  expect_error(gait_agreement(matrix(1:4, 2), 1:4), "numeric vectors")
  expect_error(gait_agreement(c(1 + 1i, 2 + 1i), 1:2), "numeric vectors")
})
