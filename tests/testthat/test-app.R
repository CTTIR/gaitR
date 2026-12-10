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
