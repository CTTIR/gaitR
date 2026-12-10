#' Interactive three-dimensional gait inspection
#'
#' An offline-capable HTML widget with a three-dimensional skeleton, linked
#' curves, exact event times and a shared playback clock. The scene uses the
#' same points, virtual midpoints and coordinate transform as
#' [plot_skeleton_3d()]. Coordinates are forward, left and up in millimetres;
#' anatomical sides retain the colours from [gait_colours()]. This displays
#' measured markers and supplied joint centres, not an anatomical model fitted
#' to a video. Optional torso and foot surfaces are polygons joining those
#' same points. Reported confidence is retained, shown on inspection and used
#' for marker opacity; unknown confidence is labelled and no threshold is
#' inferred. Apply a confidence threshold during import when appropriate.
#'
#' The optional packages 'htmlwidgets', 'htmltools' and 'plotly' are required.
#' JavaScript dependencies come from the installed packages and are included
#' by `htmlwidgets::saveWidget()`, without a network service. A static poster
#' and event table remain usable when JavaScript or WebGL is unavailable.
#' Playback starts only after the user activates the viewer. The browser
#' receives only the selected scene, curves, events and display settings,
#' not the trial's free-text metadata or source path.
#'
#' Rendering may subsample long recordings to `max_frames`; analysis results
#' and exact event times are never changed. Missing points and gaps are not
#' joined by trajectories. Curve values are sampled at the displayed frames;
#' use the trial object for full-rate numerical analysis. The viewer can export
#' its displayed data and view configuration, and a PNG of the current scene.
#'
#' @param x A `gait_trial` in laboratory space with a recognisable skeleton.
#' @param from,to Time window in seconds on the trial clock. Defaults to the
#'   whole trial.
#' @param variables Point or scalar signal names for linked curves. For vector
#'   points the first component is shown. Defaults to left/right knee angles
#'   where available. Vertical force from each plate is included separately.
#' @param max_frames Maximum number of displayed samples, at least two.
#' @param force_scale Force-vector length in millimetres per newton.
#' @param trail Duration in seconds of the heel paths.
#' @param follow Initially follow the participant rather than the fixed
#'   laboratory scene.
#' @param width,height Widget dimensions accepted by 'htmlwidgets'.
#' @return `gait_widget()` returns an `htmlwidget`. The two Shiny helpers
#'   create an output placeholder and render function, respectively.
#' @seealso [plot_skeleton_3d()], [gait_animate()], [gait_app()]
#' @export
#' @examples
#' if (requireNamespace("htmlwidgets", quietly = TRUE) &&
#'     requireNamespace("plotly", quietly = TRUE)) {
#'   gait_widget(gait_simulate(n_strides = 2), from = 0.5, to = 1.5)
#' }
gait_widget <- function(x, from = NULL, to = NULL, variables = NULL,
                        max_frames = 600L, force_scale = 0.8, trail = 0.6,
                        follow = TRUE, width = NULL, height = 760) {
  for (pkg in c("htmlwidgets", "htmltools", "plotly")) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      cli::cli_abort("Install {.pkg {pkg}} to use {.fn gait_widget}.")
    }
  }
  scene <- .widget_scene(x, from, to, variables, max_frames, force_scale, trail, follow)
  dependency <- plotly::plotly_build(plotly::plot_ly(
    x = 0, y = 0, z = 0, type = "scatter3d", mode = "markers"))$dependencies
  dependency <- Filter(function(d) identical(d$name, "plotly-main"), dependency)
  w <- htmlwidgets::createWidget(
    name = "gait_widget", x = scene, width = width, height = height,
    package = "gaitR", dependencies = dependency,
    sizingPolicy = htmlwidgets::sizingPolicy(padding = 0, browser.fill = FALSE,
                                            viewer.fill = FALSE))
  htmlwidgets::prependContent(w, .widget_fallback(x, scene))
}

#' @rdname gait_widget
#' @param outputId Shiny output identifier.
#' @export
gait_widget_output <- function(outputId, width = "100%", height = "760px") {
  if (!requireNamespace("htmlwidgets", quietly = TRUE)) {
    cli::cli_abort("Install {.pkg htmlwidgets} to use {.fn gait_widget_output}.")
  }
  htmlwidgets::shinyWidgetOutput(outputId, "gait_widget", width, height,
                                 package = "gaitR")
}

#' @rdname gait_widget
#' @param expr An expression returning `gait_widget()`.
#' @param env Environment in which to evaluate `expr`.
#' @param quoted Whether `expr` is already quoted.
#' @export
render_gait_widget <- function(expr, env = parent.frame(), quoted = FALSE) {
  if (!requireNamespace("htmlwidgets", quietly = TRUE)) {
    cli::cli_abort("Install {.pkg htmlwidgets} to use {.fn render_gait_widget}.")
  }
  if (!quoted) expr <- substitute(expr)
  force(env)
  widget_value <- function() {
    w <- eval(expr, envir = env)
    # Shiny transports widget JSON, not the static HTML siblings used by knit
    # and standalone output. Send the same fallback with that JSON instead.
    w$x$fallback_html <- as.character(htmltools::tagList(w$prepend))
    w$prepend <- NULL
    w
  }
  htmlwidgets::shinyRenderWidget(quote(widget_value()), gait_widget_output,
                                 environment(), quoted = TRUE)
}

.widget_scene <- function(x, from = NULL, to = NULL, variables = NULL,
                           max_frames = 600L, force_scale = 0.8, trail = 0.6,
                           follow = TRUE) {
  validate_gait_trial(x)
  if (x$space != "lab") cli::cli_abort("{.fn gait_widget} needs a {.val lab} space trial.")
  scalar <- function(v, lower, name, strict = FALSE) {
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) ||
        if (strict) v <= lower else v < lower) {
      cli::cli_abort("{.arg {name}} must be one finite number {if (strict) 'greater than' else 'at least'} {lower}.")
    }
  }
  scalar(max_frames, 2, "max_frames")
  scalar(force_scale, 0, "force_scale", TRUE)
  scalar(trail, 0, "trail")
  if (!is.logical(follow) || length(follow) != 1L || is.na(follow)) {
    cli::cli_abort("{.arg follow} must be TRUE or FALSE.")
  }
  times <- gait_time(x)
  if (length(times) < 2L) cli::cli_abort("At least two frames are needed for interactive inspection.")
  from <- from %||% times[1]
  to <- to %||% utils::tail(times, 1)
  scalar(from, -Inf, "from")
  scalar(to, -Inf, "to")
  if (from >= to || from < times[1] || to > utils::tail(times, 1)) {
    cli::cli_abort("{.arg from} and {.arg to} must define an increasing window inside the trial clock.")
  }
  # C3D event clocks are often float32. Include rounded boundary annotations
  # without rounding the stored times or admitting a neighbouring sample.
  epsilon <- min(0.5 / x$rate, 2^-23 * max(1, abs(c(from, to))))
  available <- which(times >= from - epsilon & times <= to + epsilon)
  if (length(available) < 2L) cli::cli_abort("The time window must contain at least two frames.")
  frames <- available[unique(round(seq(1, length(available),
                                       length.out = min(length(available), floor(max_frames)))))]
  sk <- .skeleton_points(x)
  if (!nrow(sk$segments)) cli::cli_abort("No skeleton could be built from the point names.")
  bf <- .body_frame(x)
  names <- dimnames(sk$points)[[2]]
  n <- length(frames)
  p <- length(names)
  positions <- array(NA_real_, c(n, p, 3L))
  # A non-finite coordinate invalidates the whole point, as in the static scene.
  valid <- apply(is.finite(sk$points), c(1L, 2L), all)
  for (i in seq_along(frames)) {
    m <- .to_body(sk$points[frames[i], , , drop = TRUE], bf)
    m[!valid[frames[i], ], ] <- NA_real_
    positions[i, , ] <- m
  }
  centres <- .to_body(.scene_centre(x), bf)
  centres <- t(vapply(frames, function(i) .nearest_finite(centres, i), numeric(3)))
  centres[, 3] <- 0
  breaks <- matrix(FALSE, n, p)
  for (i in seq_len(n)[-1L]) {
    breaks[i, ] <- colSums(!valid[frames[i - 1L]:frames[i], , drop = FALSE]) > 0L
  }
  cols <- gait_colours()
  segments <- lapply(seq_len(nrow(sk$segments)), function(i) list(
    from = match(sk$segments$from[i], names) - 1L,
    to = match(sk$segments$to[i], names) - 1L, side = sk$segments$side[i]))
  polygons <- lapply(sk$polygons, function(pg) list(name = pg$name,
    vertices = match(pg$vertices, names) - 1L, side = pg$side, alpha = pg$alpha))
  curves <- list()
  if (is.null(variables)) variables <- intersect(c("LKneeAngles", "RKneeAngles"), gait_point_names(x))
  if (!is.character(variables) || anyNA(variables) || anyDuplicated(variables)) {
    cli::cli_abort("{.arg variables} must contain distinct point or signal names.")
  }
  for (v in variables) {
    if (v %in% gait_point_names(x)) {
      values <- gait_point(x, v)[, 1]
      unit <- x$point_info$unit[match(v, x$point_info$name)]
    } else if (v %in% colnames(x$signals)) {
      values <- x$signals[, v]
      unit <- x$signal_info$unit[match(v, x$signal_info$name)]
    } else cli::cli_abort("Unknown curve variable {.val {v}}.")
    sd <- .variable_side(v)
    if (is.na(sd) || !sd %in% c("left", "right")) sd <- "centre"
    gap <- vapply(seq_len(n), function(i) {
      i > 1L && any(!is.finite(values[frames[i - 1L]:frames[i]]))
    }, logical(1))
    curves[[length(curves) + 1L]] <- list(name = v, unit = unit,
      side = sd, values = unname(values[frames]), breaks = gap)
  }
  plates <- tryCatch(gait_forceplates(x), error = function(e) list())
  plates <- lapply(plates, function(pl) {
    k <- pmax(1L, pmin(nrow(pl$force), round((times[frames] - x$start_time) * x$analog_rate) + 1L))
    cop <- .to_body(pl$cop[k, , drop = FALSE], bf)
    cop[, 3] <- 0
    force <- .to_body(pl$force[k, , drop = FALSE], bf, translate = FALSE)
    loaded <- is.finite(pl$fz[k]) & pl$fz[k] > 20 & stats::complete.cases(cop)
    cop[!loaded, ] <- NA_real_
    force[!loaded, ] <- NA_real_
    corners <- .to_body(pl$corners, bf)
    corners[, 3] <- 0
    list(name = paste("Plate", pl$plate), corners = unname(t(corners)),
         cop = as.vector(t(cop)), force = as.vector(t(force)), fz = unname(pl$fz[k]))
  })
  events <- x$events[x$events$time >= from - epsilon & x$events$time <= to + epsilon, , drop = FALSE]
  events <- lapply(seq_len(nrow(events)), function(i) as.list(events[i, intersect(
    c("time", "side", "type", "source", "method"), names(events)), drop = FALSE]))
  cycles <- x$cycles
  if (nrow(cycles)) cycles <- cycles[cycles$start_time >= from - epsilon & cycles$end_time <= to + epsilon, , drop = FALSE]
  cycles <- lapply(seq_len(nrow(cycles)), function(i) as.list(cycles[i, intersect(
    c("side", "cycle", "start_time", "end_time", "valid", "reason"), names(cycles)), drop = FALSE]))
  heels <- vapply(c("left", "right"), function(s) match(gait_find_marker(x, "heel", s), names) - 1L,
                   integer(1))
  confidence <- NULL
  if (!is.null(x$confidence)) {
    confidence <- matrix(NA_real_, n, p)
    measured <- match(names, gait_point_names(x))
    confidence[, !is.na(measured)] <- x$confidence[frames, measured[!is.na(measured)], drop = FALSE]
    confidence <- as.vector(t(confidence))
  }
  list(schema = 1L, times = unname(times[frames]), frames = frames, rate = x$rate,
       original_frames = length(available), positions = as.vector(aperm(positions, c(3, 2, 1))),
       centres = as.vector(t(centres)), breaks = as.vector(t(breaks)),
       names = names, sides = unname(sk$side[names]), hidden = names %in% sk$hidden,
       head = if (length(sk$head)) match(sk$head, names) - 1L else -1L,
       confidence = confidence,
       segments = segments, polygons = unname(polygons), heels = as.list(heels), plates = plates, curves = curves,
       events = events, cycles = cycles,
       colours = list(left = unname(cols["left"]), right = unname(cols["right"]), centre = "#424242"),
       transform = list(rotation = unname(bf$R), floor_mm = bf$floor),
       options = list(force_scale = force_scale, trail = trail, follow = follow),
       description = paste("Skeleton and supplied joint centres in forward, left and up coordinates (mm).",
         "Left is terracotta, right blue; missing segments are omitted.",
         "Force vectors use", force_scale, "mm per N. Displayed samples:", n, "of", length(available),
         if (!is.null(confidence)) paste("Reported point confidence is shown on hover and point selection;",
           "marker opacity follows confidence, unknown confidence is faded. No new threshold is applied.") else ""))
}

.widget_fallback <- function(x, scene) {
  i <- which.min(abs(scene$times - stats::median(scene$times)))
  filename <- tempfile(fileext = ".svg")
  on.exit(unlink(filename), add = TRUE)
  grDevices::svg(filename, width = 8, height = 4.5, bg = "white")
  device <- grDevices::dev.cur()
  on.exit(if (device %in% grDevices::dev.list()) grDevices::dev.off(device), add = TRUE)
  print(plot_skeleton_3d(x, time = scene$times[i], forces = TRUE,
                        force_scale = scene$options$force_scale, trail = scene$options$trail,
                        follow = scene$options$follow))
  grDevices::dev.off(device)
  svg <- paste(readLines(filename, warn = FALSE), collapse = "\n")
  # Embed as an image to isolate SVG IDs across multiple viewers in one article.
  uri <- paste0("data:image/svg+xml;base64,", jsonlite::base64_enc(charToRaw(svg)))
  rows <- lapply(scene$events, function(e) htmltools::tags$tr(
    htmltools::tags$td(format(e$time, digits = 7)), htmltools::tags$td(e$side),
    htmltools::tags$td(gsub("_", " ", e$type)), htmltools::tags$td(e$source)))
  htmltools::tags$section(class = "gait-widget-fallback", `aria-label` = "Static gait scene and event table",
    htmltools::tags$figure(class = "gait-widget-poster",
      htmltools::tags$img(src = uri, alt = paste("Static 3D gait pose at", scene$times[i], "seconds.",
        scene$description), style = "width:100%;height:auto;max-height:440px;object-fit:contain;"),
      htmltools::tags$figcaption(paste("Static preview at", scene$times[i], "s.", scene$description))),
    htmltools::tags$details(htmltools::tags$summary("Exact event times (accessible table)"),
      if (length(rows)) htmltools::tags$table(
        htmltools::tags$thead(htmltools::tags$tr(lapply(c("Time (s)", "Side", "Event", "Source"), htmltools::tags$th))),
        htmltools::tags$tbody(rows)) else htmltools::tags$p("No events in this time window.")),
    htmltools::tags$noscript("JavaScript is disabled. The static scene and exact event table above remain available."))
}
