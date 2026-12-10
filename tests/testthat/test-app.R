test_that("the app object builds", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib", "0.6.0")
  expect_s3_class(gait_app_object(), "shiny.appobj")
})

test_that("the app server processes example, simulated and uploaded trials", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib", "0.6.0")
  base <- list(max_gap = 10, filter_mode = "fixed", cutoff = 6, method = "velocity",
               use_fp = TRUE, cycle_source = "algorithm", example_trial = "1",
               sim_speed = 1.2, sim_cadence = 105, sim_asym = 0.1, sim_noise = 0.5,
               sim_seed = 2, kp_rate = 30, component = "x",
               variables = c("LKneeAngles", "RKneeAngles"), compare_ref = "forceplate",
               show_ref = TRUE, show_band = TRUE, show_cycles = FALSE, deid = "S01",
               stick_mode = "cycle", stick_n = 5, stick_plane = "sagittal")
  shiny::testServer(.app_server(), {
    do.call(session$setInputs, c(base, source = "stroke"))
    x <- trial()
    expect_s3_class(x, "gait_trial")
    expect_true(any(x$events$source == "forceplate"))
    expect_true(any(x$cycles$valid))
    expect_s3_class(st(), "data.frame")
    expect_true(is.data.frame(curves()))
    expect_match(code(), "vancriekinge_trials\\$stroke_1")
    session$setInputs(source = "sim")
    expect_true(any(trial()$cycles$valid))
    expect_false(grepl("forceplate", code()))
    suppressWarnings(session$setInputs(
      source = "upload", variables = character(0),
      upload = data.frame(name = "walk_sim.trc", size = 1, type = "",
                          datapath = ext("walk_sim.trc"))))
    expect_s3_class(trial(), "gait_trial")
  })
})

test_that("the spatiotemporal table is parameter by side", {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5)))
  tab <- .st_table(gait_spatiotemporal_summary(gait_spatiotemporal(tr)))
  expect_named(tab, c("Parameter", "Left", "Right", "Both"))
  expect_true("Speed (m/s)" %in% tab$Parameter)
})

test_that("export uses the resolved source and only applied processing", {
  settings <- list(source = "given", filter_mode = "fixed", variables = character(0))
  raw <- gait_simulate(n_strides = 5, seed = 41)
  raw$events <- .empty_events()
  actual <- .app_process(raw, max_gap = 0, cutoff = 100, use_fp = TRUE,
                         method = "velocity", cycle_source = "file")
  config <- actual$provenance$app_config
  expect_equal(config$cycle_source, "algorithm")
  expect_true(is.na(config$cutoff))
  expect_false(config$forceplate)
  code <- .app_code(settings, config)
  expect_match(code, 'source = "algorithm"', fixed = TRUE)
  expect_false(grepl("gait_events_forceplate|gait_filter", code))
  env <- new.env(parent = asNamespace("gaitR"))
  env$my_trial <- raw
  suppressMessages(invisible(capture.output(eval(parse(text = code), env))))
  expect_equal(env$x$events, actual$events)
  expect_equal(env$x$cycles, actual$cycles)
  expect_equal(env$st, gait_spatiotemporal(actual))
})

test_that("keypoint export keeps the rate needed by its reader", {
  raw <- .app_read_upload(ext("walk_sim_keypoints.csv"), rate = 30)
  actual <- .app_process(raw, max_gap = 0, cutoff = NA_real_, use_fp = FALSE,
                         method = "velocity", cycle_source = "file")
  settings <- list(source = "upload", upload = list(name = ext("walk_sim_keypoints.csv")),
                    filter_mode = "none", variables = character(0))
  code <- .app_code(settings, actual$provenance$app_config)
  expect_match(code, "rate = 30", fixed = TRUE)
  env <- new.env(parent = asNamespace("gaitR"))
  suppressMessages(invisible(capture.output(eval(parse(text = code), env))))
  expect_equal(env$x$rate, actual$rate)
  expect_equal(env$x$events, actual$events)
  expect_equal(env$x$cycles, actual$cycles)
})

test_that("signal-only MOT imports remain inspectable and exportable", {
  raw <- gait_read_mot(ext("walk_sim_ik.mot"))
  actual <- .app_process(raw, max_gap = 10, cutoff = 6, use_fp = TRUE,
                         method = "velocity", cycle_source = "algorithm")
  expect_s3_class(actual, "gait_trial")
  expect_equal(actual$signals, raw$signals)
  expect_false(actual$provenance$app_config$detect)
  settings <- list(source = "given", filter_mode = "auto", variables = character(0))
  code <- .app_code(settings, actual$provenance$app_config)
  expect_false(grepl("gait_detect_events|gait_cycles|gait_spatiotemporal", code))
  env <- new.env(parent = asNamespace("gaitR"))
  env$my_trial <- raw
  suppressMessages(eval(parse(text = code), env))
  expect_equal(env$signals, actual$signals)
  expect_equal(env$time, gait_time(actual))
})
