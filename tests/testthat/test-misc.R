test_that("de-identification replaces names consistently", {
  tr <- gait_simulate(n_strides = 2)
  tr$meta$subject_id <- "Jane Doe"
  a <- gait_deidentify(tr, salt = "s1")
  b <- gait_deidentify(tr, salt = "s1")
  c <- gait_deidentify(tr, salt = "s2")
  expect_equal(a$meta$subject_id, b$meta$subject_id)
  expect_false(identical(a$meta$subject_id, c$meta$subject_id))
  expect_false(grepl("Jane", paste(unlist(a$meta), collapse = " ")))
  expect_error(gait_deidentify(tr), "salt")
  expect_equal(gait_deidentify(tr, id = "P01")$meta$subject_id, "P01")
})

test_that("Python layout round trip works without Python", {
  tr <- gait_detect_events(gait_simulate(n_strides = 2))
  d <- gait_to_python(tr, convert = TRUE)
  back <- gait_from_python(d)
  expect_equal(unname(back$points), unname(tr$points))
  expect_equal(back$events$time, tr$events$time)
})

test_that("2D angles and foot progression are computed", {
  tr <- gait_simulate(n_strides = 3)
  tr <- gait_angle_2d(tr, "LASI", "LKNE", "LANK", name = "knee_l")
  expect_true("knee_l" %in% colnames(tr$signals))
  expect_true(all(tr$signals[, "knee_l"] >= 0 & tr$signals[, "knee_l"] <= 180, na.rm = TRUE))
  tr <- gait_foot_progression(tr)
  expect_true(all(c("foot_progression_left", "foot_progression_right") %in%
                    colnames(tr$signals)))
})

test_that("plots are built", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5)))
  nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
  expect_s3_class(plot_gait_curves(nd, x = tr), "ggplot")
  expect_s3_class(plot_gait_events(tr), "ggplot")
  expect_s3_class(plot_spatiotemporal(gait_spatiotemporal(tr)), "ggplot")
  expect_s3_class(plot_stick(tr, time = c(0.5, 1)), "ggplot")
  expect_named(gait_colours(), c("left", "right", "both", "accent", "band"))
  expect_s3_class(theme_gait(), "theme")
})

test_that("pseudonyms need an identifier and do not keep the file hash", {
  tr <- gait_simulate(n_strides = 2)
  tr$meta$subject_id <- NA_character_
  tr$provenance$md5 <- "abc"
  expect_error(gait_deidentify(tr, salt = "s"), "id")
  out <- gait_deidentify(tr, id = "P02")
  expect_null(out$provenance$md5)
  tr$meta$subject_id <- "Jane Doe"
  expect_match(gait_deidentify(tr, salt = "s")$meta$subject_id, "^S[0-9a-f]{16}$")
})

test_that("identifiers are removed from every C3D text parameter", {
  params <- list(
    SUBJECTS = list(NAMES = "Jane_Doe", LABEL_PREFIXES = "Jane_Doe:"),
    EVENT = list(SUBJECTS = c("Jane_Doe", "Jane_Doe"), LABELS = c("Foot Strike", "Foot Off")),
    ANALYSIS = list(SUBJECTS = "19500101_20230101F", NAMES = "Speed"),
    POINT = list(LABELS = c("Jane_Doe:LHEE", "Jane_Doe:RHEE"),
                 ANGLES = c("Jane_Doe:LKneeAngles", "Jane_Doe:RKneeAngles"),
                 MODELED_MARKERS = "Jane_Doe:LKJC"),
    PROCESSING = list(NOTE = "recorded with Jane_Doe present")
  )
  out <- gaitR:::.c3d_strip_identifiers(params, "Jane_Doe")
  txt <- unlist(out)
  expect_false(any(grepl("Jane|19500101", txt)))
  expect_equal(out$POINT$ANGLES, c("LKneeAngles", "RKneeAngles"))
  expect_equal(out$EVENT$LABELS, c("Foot Strike", "Foot Off"))
})

test_that("the pseudonym hash is HMAC-SHA-256", {
  expect_equal(gaitR:::.hmac_sha256("key", "The quick brown fox jumps over the lazy dog"),
               "f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8")
})

test_that("the Python layout keeps event sources, the vertical axis and meta", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4)))
  back <- gait_from_python(gait_to_python(tr, convert = TRUE))
  expect_equal(back$events$source, tr$events$source)
  expect_equal(back$vertical, tr$vertical)
  expect_equal(back$meta$subject_id, tr$meta$subject_id)
  expect_true(any(gait_cycles(back)$cycles$valid))
})

test_that("pseudonymisation redacts planted identifiers while preserving measurements", {
  tr <- gait_simulate(n_strides = 2)
  tr$meta$subject_id <- "Person_472"
  tr$meta$subject_name <- "Example Person"
  tr$meta$custom <- list(note = "Person_472 attended with Example Person",
                         email = "person@example.test", value = 42,
                         nested = list(birth_date = "1999-01-02", speed = 1.2),
                         unlabelled = list("Person_472", "Example Person"))
  tr$provenance$source <- "/records/Person_472, Example Person/walk.c3d"
  tr$provenance$log$details[1] <- paste("source =", tr$provenance$source)
  tr$provenance$export_path <- "/records/Person_472/walk.c3d"
  nm <- paste0("Person_472:", gait_point_names(tr))
  dimnames(tr$points)[[2]] <- nm
  tr$point_info$name <- nm
  original <- unname(tr$points)
  out <- gait_deidentify(tr, id = "P01")
  text <- paste(c(unlist(out$meta), unlist(out$provenance), gait_point_names(out)), collapse = " ")
  expect_false(grepl("Person_472|Example Person|person@example|1999-01-02", text))
  expect_equal(out$meta$custom$value, 42)
  expect_equal(out$meta$custom$nested$speed, 1.2)
  expect_equal(unname(out$points), original)
  expect_equal(out$meta$subject_id, "P01")
  expect_true("LHEE" %in% gait_point_names(out))
  expect_silent(validate_gait_trial(out))
  expect_error(gait_deidentify(tr, id = NA_character_), "id")
})
