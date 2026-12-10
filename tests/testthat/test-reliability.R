.sf_ratings <- function() matrix(c(9,2,5,8, 6,1,3,2, 8,4,6,8,
                                    7,1,2,6, 10,5,6,9, 6,2,4,7), ncol = 4, byrow = TRUE)

test_that("the published Shrout-Fleiss example matches independent psych estimates", {
  # Published Table 2; golden intervals from psych::ICC(..., lmer=FALSE).
  expected <- matrix(c(
    .28976377952755894, .018786513374711974, .76108436964895265,
    .62005054759898892, .071136815302503223, .92723204016772187,
    .71484071484071465, .342464765033924978, .94585825995535944,
    .90931554237706935, .675674713816304395, .98589167816906231), ncol = 3, byrow = TRUE)
  i <- 0L
  for (type in c("agreement", "consistency")) for (unit in c("single", "average")) {
    i <- i + 1L
    a <- gait_reliability(.sf_ratings(), type = type, unit = unit)
    expect_equal(unlist(a[c("estimate", "lower", "upper")], use.names = FALSE),
                  expected[i, ], tolerance = 1e-7)
    expect_equal(a$n_participants, 6L)
    expect_equal(a$n_measurements, 4L)
  }
  a <- gait_reliability(.sf_ratings(), type = "consistency")
  # Published residual MS = 1.0194444444444446; SEM uses that error component.
  expect_equal(a$sem, sqrt(1.0194444444444446), tolerance = 1e-12)
  expect_equal(a$mdc, 1.95996398454005 * sqrt(2 * 1.0194444444444446), tolerance = 1e-12)
  b <- gait_reliability(.sf_ratings(), type = "agreement")
  expect_equal(b$sem, sqrt(1.0194444444444446 + 5.24444444444444), tolerance = 1e-12)
})

test_that("ICC handling distinguishes systematic offsets, missingness and degeneracy", {
  m <- cbind(1:10, 1:10 + 3)
  expect_equal(gait_reliability(m, type = "consistency")$estimate, 1)
  expect_lt(gait_reliability(m, type = "agreement")$estimate, 1)
  perfect <- cbind(1:10, 1:10)
  g <- gait_reliability(perfect)
  expect_equal(c(g$estimate, g$lower, g$upper, g$sem, g$mdc), c(1,1,1,0,0))
  expect_match(g$ci_method, "degenerate")
  m[1, 1] <- NA_real_
  expect_error(gait_reliability(m), "Incomplete")
  g <- gait_reliability(m, na_action = "complete")
  expect_equal(g$n_omitted, 1L)
  expect_equal(g$n_participants, 9L)
  expect_equal(g$estimate, gait_reliability(m[-1, ])$estimate)
  expect_error(gait_reliability(matrix(1, 5, 2)), "zero variance")
  expect_error(gait_reliability(cbind(1:4, c(1,2,3,Inf))), "Infinite")
  expect_error(gait_reliability(matrix("x", 5, 2)), "numeric matrix")
  expect_error(gait_reliability(matrix(1 + 1i, 5, 2)), "numeric matrix")
  expect_error(gait_reliability(m, conf_level = 1), "conf_level")
})

test_that("negative ICCs remain negative and meaningful invariances hold", {
  m <- cbind(c(1,2,3,4,5), c(4,5,2,1,3))
  a <- gait_reliability(m, type = "consistency")
  expect_lt(a$estimate, 0)
  expect_true(a$negative_variance_component)
  b <- gait_reliability(m * 10 + 100, type = "consistency")
  expect_equal(a$estimate, b$estimate)
  expect_equal(a$lower, b$lower)
  expect_equal(a$upper, b$upper)
  expect_equal(b$sem, 10 * a$sem)
  expect_equal(b$mdc, 10 * a$mdc)
  expect_equal(gait_reliability(m[5:1, 2:1], type = "consistency")$estimate, a$estimate)
  expect_s3_class(plot_gait_reliability(rbind(a, b)), "ggplot")
})

test_that("average ICC intervals crossing a transformation pole are explicit", {
  m <- matrix(c(1.01933862,-.15071776,-.15265217,-.05439328,
                 -1.3790112,1.4779372,-1.0754282,-.4230737),4,2)
  a <- gait_reliability(m, type = "agreement", unit = "average")
  expect_lt(a$estimate, -2)
  expect_true(is.na(a$lower))
  expect_true(is.na(a$upper))
  expect_match(a$ci_method, "transformation boundary")
  expect_true(a$negative_variance_component)
})
