test_that("interactive geometry agrees with the static scene and retains clocks", {
  tr <- gait_simulate(n_strides = 2, seed = 12)
  scene <- .widget_scene(tr, max_frames = 23)
  sk <- .skeleton_points(tr)
  bf <- .body_frame(tr)
  p <- length(scene$names)
  for (i in c(1, 12, 23)) {
    actual <- matrix(scene$positions[(i - 1) * p * 3 + seq_len(p * 3)], ncol = 3, byrow = TRUE)
    expected <- .to_body(sk$points[scene$frames[i], , ], bf)
    expect_equal(unname(actual), unname(expected))
  }
  expect_equal(scene$times, gait_time(tr)[scene$frames])
  expect_equal(scene$colours$left, unname(gait_colours()["left"]))
  expect_equal(scene$colours$right, unname(gait_colours()["right"]))
  expect_equal(scene$original_frames, gait_n_frames(tr))
  expect_equal(length(scene$times), 23)
  expect_equal(scene$frames[c(1, 23)], c(1, gait_n_frames(tr)))
  expect_equal(det(scene$transform$rotation), 1)
})

test_that("render subsampling retains a break across omitted missing data", {
  tr <- gait_simulate(n_strides = 2, seed = 4)
  tr$points[30:35, "LHEE", ] <- NA_real_
  scene <- .widget_scene(tr, max_frames = 5)
  p <- match("LHEE", scene$names)
  b <- matrix(scene$breaks, nrow = 5, byrow = TRUE)
  expect_false(30 %in% scene$frames)
  expect_true(b[2, p])
  expect_false(b[3, p])
  fine <- .widget_scene(tr)
  arr <- array(fine$positions, c(3, length(fine$names), length(fine$times)))
  expect_true(all(is.na(arr[, p, 30:35])))
  expect_equal(tr$points[30:35, "LHEE", ], matrix(NA_real_, 6, 3,
    dimnames = list(NULL, c("x", "y", "z"))))
})

test_that("force vectors use the analog clock and the shared body transform", {
  tr <- vancriekinge_trials$healthy_1
  scene <- .widget_scene(tr, from = 2.76, to = 3.74, max_frames = 20)
  bf <- .body_frame(tr)
  pl <- gait_forceplates(tr)[[1]]
  k <- round((scene$times - tr$start_time) * tr$analog_rate) + 1L
  expected <- .to_body(pl$force[k, ], bf, translate = FALSE)
  actual <- matrix(scene$plates[[1]]$force, ncol = 3, byrow = TRUE)
  used <- complete.cases(actual)
  expect_true(any(used))
  expect_equal(unname(actual[used, ]), unname(expected[used, ]))
  expect_equal(scene$plates[[1]]$fz, pl$fz[k])
  expect_true(all(is.na(actual[pl$fz[k] <= 20, , drop = FALSE])))
  expect_equal(scene$plates[[1]]$corners[3, ], rep(0, 4))
})

test_that("float32 boundary annotations retain their exact recorded times", {
  tr <- gait_cycles(vancriekinge_trials$healthy_1, source = "file")
  scene <- .widget_scene(tr, from = 2.76, to = 3.75)
  times <- vapply(scene$events, `[[`, numeric(1), "time")
  expect_equal(times[1], tr$events$time[2], tolerance = 0)
  expect_length(scene$cycles, 1)
  expect_equal(scene$cycles[[1]]$start_time, tr$cycles$start_time[2], tolerance = 0)
})

test_that("curves retain missingness, units and unknown names are rejected", {
  tr <- gait_simulate(n_strides = 2)
  tr$points[30:35, "LKneeAngles", 1] <- NA_real_
  scene <- .widget_scene(tr, variables = "LKneeAngles", max_frames = 5)
  expect_equal(scene$curves[[1]]$unit, "deg")
  expect_true(scene$curves[[1]]$breaks[2])
  expect_error(.widget_scene(tr, variables = "does_not_exist"), "Unknown curve")
  expect_error(.widget_scene(tr, variables = c("LKneeAngles", "LKneeAngles")), "distinct")
})

test_that("invalid display windows and options fail early", {
  tr <- gait_simulate(n_strides = 2)
  expect_error(.widget_scene(tr, max_frames = 1), "max_frames")
  expect_error(.widget_scene(tr, from = Inf), "from")
  expect_error(.widget_scene(tr, from = 1, to = 0), "increasing window")
  expect_error(.widget_scene(tr, from = -1), "inside the trial")
  expect_error(.widget_scene(tr, force_scale = 0), "force_scale")
  expect_error(.widget_scene(tr, trail = -1), "trail")
  expect_error(.widget_scene(tr, follow = NA), "follow")
  image_trial <- gait_to_image(tr)
  expect_error(.widget_scene(image_trial), "lab")
})

test_that("widget payload excludes source paths and free-text participant metadata", {
  tr <- gait_simulate(n_strides = 2)
  tr$meta$subject_id <- "TEST-PERSON-PRIVATE"
  tr$meta$custom_notes <- "TEST-NOTES-PRIVATE"
  tr$provenance$source <- "/private/TEST-SOURCE-PRIVATE.c3d"
  payload <- jsonlite::toJSON(.widget_scene(tr), auto_unbox = TRUE, na = "null")
  expect_false(grepl("TEST-.*PRIVATE", payload))
  long <- gait_simulate(n_strides = 40, seed = 3)
  small <- .widget_scene(long, max_frames = 120)
  expect_lte(length(small$positions), 120 * length(small$names) * 3)
})

test_that("reported point confidence is retained without inventing a threshold", {
  tr <- gait_simulate(n_strides = 2, seed = 2)
  tr$confidence <- matrix(0.9, gait_n_frames(tr), length(gait_point_names(tr)),
                          dimnames = list(NULL, gait_point_names(tr)))
  tr$confidence[1:3, "LHEE"] <- c(0, NA, 1)
  scene <- .widget_scene(tr)
  confidence <- matrix(scene$confidence, nrow = length(scene$times), byrow = TRUE)
  expect_equal(confidence[1:3, match("LHEE", scene$names)], c(0, NA, 1))
  expect_match(scene$description, "No new threshold")
  pos <- array(scene$positions, c(3, length(scene$names), length(scene$times)))
  expect_true(all(is.finite(pos[, match("LHEE", scene$names), 1])))
})

test_that("static posters need no Cairo device and preserve shared geometry", {
  testthat::local_mocked_bindings(
    svg = function(...) stop("SVG graphics device unavailable"),
    dev.off = function(...) stop("No graphics device may be closed"),
    .package = "grDevices")
  before <- grDevices::dev.list()
  scene <- .widget_scene(gait_simulate(n_strides = 2, seed = 1))
  expect_no_warning(svg <- .widget_poster_svg(scene, 50L))
  expect_match(svg, 'viewBox="0 0 800 450"')
  expect_match(svg, "<polyline")
  expect_match(svg, "<polygon")
  expect_false(grepl("NaN|Inf", svg))
  expect_identical(grDevices::dev.list(), before)
  plates <- .widget_scene(vancriekinge_trials$healthy_1, from = 3.3, to = 3.5)
  svg <- .widget_poster_svg(plates, which.min(abs(plates$times - 3.4)))
  expect_match(svg, 'marker-end="url\\(#force-arrow\\)"')
  expect_match(svg, "0.8 mm/N", fixed = TRUE)
})

test_that("standalone widgets contain an accessible static fallback", {
  skip_if_not_installed("htmlwidgets")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("plotly")
  testthat::local_mocked_bindings(
    svg = function(...) stop("SVG graphics device unavailable"),
    dev.off = function(...) stop("No graphics device may be closed"),
    .package = "grDevices")
  tr <- gait_simulate(n_strides = 2, seed = 1)
  w <- gait_widget(tr, from = 0.5, to = 1.5)
  expect_s3_class(w, "htmlwidget")
  html <- as.character(htmltools::tagList(w$prepend))
  expect_match(html, "data:image/svg\\+xml;base64")
  expect_match(html, "Exact event times")
  expect_match(html, "JavaScript is disabled")
  expect_true(any(vapply(w$dependencies, function(d) identical(d$name, "plotly-main"), logical(1))))
})

test_that("Shiny transports the static fallback without prepend warnings", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmlwidgets")
  skip_if_not_installed("plotly")
  tr <- gait_simulate(n_strides = 2, seed = 1)
  shiny::testServer(function(input, output, session) {
    output$scene <- render_gait_widget(gait_widget(tr, from = 0.5, to = 1.5))
  }, {
    expect_no_warning(json <- output$scene)
    parsed <- jsonlite::fromJSON(json)
    expect_match(parsed$x$fallback_html, "gait-widget-poster")
  })
})
