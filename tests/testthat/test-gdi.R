# Artificial coordinate features test the arithmetic only. They are not the
# original GDI basis and must never be used as a clinical reference.
gdi_test_inputs <- function() {
  layout <- gait_gdi_layout()
  basis <- matrix(0, 459, 15, dimnames = list(layout$key, paste0("f", 1:15)))
  rows <- c(seq(1, 409, by = 51), c(2, 53, 104, 155, 206, 257))
  basis[cbind(rows, 1:15)] <- 1
  kinematics <- matrix(0, 459, 2, dimnames = list(layout$key, c("one", "four")))
  kinematics[1, ] <- c(1, 4)
  list(basis = basis, control_mean = stats::setNames(rep(0, 15), paste0("f", 1:15)),
       control_log_mean = log(2), control_log_sd = log(2),
       provenance = list(basis = "Artificial coordinate vectors; arithmetic test only",
         controls = "Analytical log-distance parameters; not a control cohort",
         verification = "Distances 1 and 4 yield scores 110 and 90 by direct algebra"),
       verification = list(kinematics = kinematics, gdi = c(one = 110, four = 90)))
}

gdi_test_curves <- function(value = 2, side = "left", cycle = 1L) {
  d <- as.data.frame(gait_gdi_layout())
  d$value <- 0
  d$value[1] <- value
  d$side <- side
  d$cycle <- cycle
  d$key <- NULL
  d
}

test_that("GDI layout fixes all nine variable blocks and 51 degree-curve phases", {
  d <- gait_gdi_layout()
  expect_equal(nrow(d), 459L)
  expect_equal(d$percent, rep(seq(0, 100, 2), 9))
  expect_equal(d$key[c(1, 52, 103, 154, 205, 256, 307, 358, 409)],
    c("PelvisAngles:x:0", "PelvisAngles:y:0", "PelvisAngles:z:0", "HipAngles:x:0",
      "HipAngles:y:0", "HipAngles:z:0", "KneeAngles:x:0", "AnkleAngles:x:0",
      "FootProgressAngles:z:0"))
  expect_false(anyDuplicated(d$key) > 0)
})

test_that("conditional GDI uses the published distance and logarithmic scaling", {
  ref <- do.call(gait_gdi_reference, gdi_test_inputs())
  expect_s3_class(ref, "gait_gdi_reference")
  expect_lt(ref$verification_error, 1e-12)
  expect_output(print.gait_gdi_reference(ref), "Verification cases: 2")
  d <- gdi_test_curves()
  z <- gait_deviation_index(d, ref, unit = "deg")
  expect_equal(z$gdi, 100)
  expect_equal(z$distance, 2)
  expect_equal(z$log_distance, log(2))
  expect_true(z$complete)
  expect_identical(attr(z, "reference_provenance"), ref$provenance)
  d$value[1] <- 3
  d$value[52] <- 4
  z <- gait_deviation_index(d, ref, unit = "degrees")
  expect_equal(z$distance, 5)
  expect_equal(z$gdi, 100 - 10 * log(5 / 2) / log(2))
  expect_equal(gait_deviation_index(gdi_test_curves(.5), ref, "deg")$gdi, 120)
  expect_equal(gait_deviation_index(gdi_test_curves(4096), ref, "deg")$gdi, -10)
})

test_that("row order, anatomical side and cycle groups are explicit", {
  ref <- do.call(gait_gdi_reference, gdi_test_inputs())
  a <- gdi_test_curves(2)
  b <- gdi_test_curves(4, "right", 3L)
  a$variable <- paste0("L", a$variable)
  b$variable <- paste0("R", b$variable)
  d <- rbind(a, b)
  d <- d[rev(seq_len(nrow(d))), ]
  z <- gait_deviation_index(d, ref, "deg")
  expect_equal(z$gdi[z$side == "left"], 100)
  expect_equal(z$gdi[z$side == "right"], 90)
  expect_equal(z$cycle[z$side == "right"], 3L)
  a$percent <- a$percent + 1e-10
  expect_equal(gait_deviation_index(a, ref, "deg")$gdi, 100)
  a$side <- "right"
  expect_error(gait_deviation_index(a, ref, "deg"), "conflict")
  b$subject <- "second"; a$subject <- "first"
  expect_error(gait_deviation_index(rbind(a, b), ref, "deg"), "one person")
})

test_that("zero feature distance is undefined and scores are never clipped", {
  ref <- do.call(gait_gdi_reference, gdi_test_inputs())
  z <- gait_deviation_index(gdi_test_curves(0), ref, "deg")
  expect_true(is.na(z$gdi))
  expect_equal(z$distance, 0)
  expect_equal(z$log_distance, -Inf)
  expect_match(z$status, "zero feature distance")
  # A nonzero curve entirely outside the retained feature space also has zero
  # feature distance; the projection is deliberately not a full-curve norm.
  d <- gdi_test_curves(0); d$value[459] <- 10
  expect_true(is.na(gait_deviation_index(d, ref, "deg")$gdi))
})

test_that("missing, partial, duplicated and off-grid curves cannot produce GDI", {
  ref <- do.call(gait_gdi_reference, gdi_test_inputs())
  d <- gdi_test_curves()
  expect_error(gait_deviation_index(d[-31, ], ref, "deg"), "nine complete")
  bad <- d; bad$value[31] <- NA_real_
  expect_error(gait_deviation_index(bad, ref, "deg"), "nine complete")
  bad <- d; bad$value[31] <- Inf
  expect_error(gait_deviation_index(bad, ref, "deg"), "nine complete")
  bad <- d; bad$percent[31] <- 59
  expect_error(gait_deviation_index(bad, ref, "deg"), "exactly")
  bad <- d; bad[31, ] <- bad[30, ]
  expect_error(gait_deviation_index(bad, ref, "deg"), "duplicated or missing")
  expect_error(gait_deviation_index(d, ref), "unit")
  expect_error(gait_deviation_index(d, ref, "rad"), "unit")
  expect_error(gait_deviation_index(d, NULL, "deg"), "no default")
  expect_error(gait_deviation_index(d, unit = "deg"), "no default")
  bad <- d; bad$unit <- "rad"
  expect_error(gait_deviation_index(bad, ref, "deg"), "unit column")
  bad <- d; bad$value <- bad$value + 1i
  expect_error(gait_deviation_index(bad, ref, "deg"), "real numeric")
  unrelated <- d[1, ]; unrelated$variable <- "UnrelatedSignal"; unrelated$value <- NA_real_
  expect_equal(gait_deviation_index(rbind(d, unrelated), ref, "deg")$gdi, 100)
  unrelated$cycle <- 2L
  expect_error(gait_deviation_index(rbind(d, unrelated), ref, "deg"), "nine complete")
})

test_that("basis order, orthogonality and independent verification are required", {
  a <- gdi_test_inputs()
  bad <- a; rownames(bad$basis) <- NULL
  expect_error(do.call(gait_gdi_reference, bad), "layout row keys")
  bad <- a; bad$basis <- bad$basis[459:1, ]
  expect_error(do.call(gait_gdi_reference, bad), "layout row keys")
  bad <- a; bad$basis[, 2] <- bad$basis[, 1]
  expect_error(do.call(gait_gdi_reference, bad), "orthonormal")
  bad <- a; names(bad$control_mean) <- rev(names(bad$control_mean))
  expect_error(do.call(gait_gdi_reference, bad), "coefficients named")
  bad <- a; bad$control_log_sd <- 0
  expect_error(do.call(gait_gdi_reference, bad), "strictly positive")
  bad <- a; bad$control_log_sd <- 1 + 1i
  expect_error(do.call(gait_gdi_reference, bad), "strictly positive")
  bad <- a; bad$provenance$controls <- " "
  expect_error(do.call(gait_gdi_reference, bad), "provenance")
  bad <- a; bad$verification <- NULL
  expect_error(do.call(gait_gdi_reference, bad), "independent verification")
  bad <- a; bad$verification$gdi[2] <- 91
  expect_error(do.call(gait_gdi_reference, bad), "does not reproduce")
  bad <- a; bad$verification$gdi[] <- 100
  expect_error(do.call(gait_gdi_reference, bad), "distinct")
  bad <- a; bad$tolerance <- .1
  expect_error(do.call(gait_gdi_reference, bad), "tolerance")
  ref <- do.call(gait_gdi_reference, a)
  ref$control_log_mean <- ref$control_log_mean + 1
  expect_error(gait_deviation_index(gdi_test_curves(), ref, "deg"), "does not reproduce")
})

test_that("rotated orthogonal features reproduce all fifteen analytical coefficients", {
  layout <- gait_gdi_layout()
  h <- matrix(1, 1, 1)
  for (i in seq_len(4L)) h <- rbind(cbind(h, h), cbind(h, -h))
  basis <- matrix(0, 459, 15, dimnames = list(layout$key, paste0("f", 1:15)))
  basis[1:16, ] <- h[, 1:15] / 4
  centre <- stats::setNames(-7:7, colnames(basis))
  delta <- cbind(one = (1:15) / 10, two = (-15:-1) / 3, three = rep(2, 15))
  kinematics <- basis %*% sweep(delta, 1L, centre, "+")
  # Sum of squares 1^2 + ... + 15^2 = 1240. These exact distances do not
  # require projecting the curves or executing the implementation under test.
  expected_distance <- sqrt(c(one = 12.4, two = 1240 / 9, three = 60))
  expected_gdi <- 100 - 25 * (log(expected_distance) - 2)
  ref <- gait_gdi_reference(basis, centre, 2, .4,
    provenance = list(basis = "Artificial Hadamard features; not a clinical basis",
      controls = "Prescribed feature centre and logarithmic parameters; no cohort",
      verification = "Two independent algebraic distances from fifteen prescribed coefficients"),
    verification = list(kinematics = kinematics[, 1:2], gdi = expected_gdi[1:2]))
  curves <- do.call(rbind, lapply(1:3, function(i) {
    d <- as.data.frame(layout)
    d$value <- kinematics[, i]
    d$cycle <- i
    d$side <- "left"
    d
  }))
  actual <- gait_deviation_index(curves[rev(seq_len(nrow(curves))), ], ref, "deg")
  actual <- actual[order(actual$cycle), ]
  expect_equal(actual$distance, unname(expected_distance), tolerance = 1e-12)
  expect_equal(actual$gdi, unname(expected_gdi), tolerance = 1e-12)
})
