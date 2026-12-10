#' Colours and theme for gait graphics
#'
#' `gait_colours()` returns the colours used for the left and right side and
#' for the gaitR accent. The default `"cttir"` scheme uses CTTIR v5 design
#' tokens (gait terracotta for left, blue for right), which stay distinguishable
#' with colour vision deficiencies. `"clinical"` follows the convention of
#' many gait laboratories (left red, right green); it is not safe for readers
#' with red-green colour vision deficiency.
#'
#' `theme_gait()` is a minimal 'ggplot2' theme with CTTIR typography colours.
#'
#' @param scheme `"cttir"` or `"clinical"`. The default can be set with
#'   `options(gaitR.colours = "clinical")`.
#' @return `gait_colours()`: a named character vector (`left`, `right`,
#'   `both`, `accent`, `band`). `theme_gait()`: a 'ggplot2' theme.
#' @export
#' @examples
#' gait_colours()
gait_colours <- function(scheme = getOption("gaitR.colours", "cttir")) {
  scheme <- match.arg(scheme, c("cttir", "clinical"))
  tok <- .tokens()
  if (scheme == "clinical") {
    return(c(left = "#D7263D", right = "#1B998B", both = "#424242",
             accent = tok[["topic.gait"]], band = "#BDBDBD"))
  }
  c(left = tok[["topic.gait"]], right = tok[["topic.spectral"]], both = "#424242",
    accent = tok[["topic.gait"]], band = "#D8D8D8")
}

#' @rdname gait_colours
#' @param base_size Base font size.
#' @export
theme_gait <- function(base_size = 11) {
  tok <- .tokens()
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(colour = tok[["light.text"]]),
      plot.title = ggplot2::element_text(face = "bold", colour = tok[["light.heading"]]),
      strip.text = ggplot2::element_text(face = "bold", colour = tok[["light.heading"]]),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(colour = "#ECECEC"),
      legend.position = "bottom"
    )
}

.tokens <- function() {
  if (is.null(.gaitR_env$tokens)) {
    f <- system.file("cttir", "design_tokens.csv", package = "gaitR")
    t <- utils::read.csv(f, stringsAsFactors = FALSE)
    .gaitR_env$tokens <- stats::setNames(t$value, paste(t$group, t$token, sep = "."))
  }
  .gaitR_env$tokens
}

#' Plot variables over the gait cycle
#'
#' Draws time-normalised curves (from [gait_normalise()]) per side: thin lines
#' for single cycles and a thick line for the mean, optionally with a
#' reference band (mean +/- SD), and a vertical line at mean foot off.
#'
#' @param data Output of [gait_normalise()].
#' @param variables Variables to show (default: all in `data`).
#' @param component Component to show (`"x"` is the sagittal plane for
#'   'Plug-in Gait' angles).
#' @param reference Optional data frame with columns `variable`, `percent`,
#'   `mean`, `sd` (and optionally `component`) for a normative band.
#' @param x A `gait_trial` to mark mean foot off per side (optional).
#' @param cycles Show single cycles as thin lines.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
#' nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
#' plot_gait_curves(nd, x = tr)
plot_gait_curves <- function(data, variables = NULL, component = "x", reference = NULL,
                             x = NULL, cycles = TRUE) {
  d <- data[data$component %in% c(component, "value"), ]
  if (!is.null(variables)) d <- d[d$variable %in% variables, ]
  if (!nrow(d)) cli::cli_abort("No data for the requested variables and component.")
  lev <- unique(.panel_name(if (is.null(variables)) unique(d$variable) else variables))
  d$panel <- factor(.panel_name(d$variable), levels = lev)
  d$id <- paste(d$variable, d$side, d$cycle)
  mean_d <- stats::aggregate(value ~ panel + side + percent, data = d, FUN = mean)
  cols <- gait_colours()
  p <- ggplot2::ggplot()
  if (!is.null(reference)) {
    ref <- as.data.frame(reference)
    if ("component" %in% names(ref)) ref <- ref[ref$component %in% c(component, "value"), ]
    ref <- ref[.panel_name(ref$variable) %in% lev, ]
    ref$panel <- factor(.panel_name(ref$variable), levels = lev)
    p <- p + ggplot2::geom_ribbon(
      data = ref, ggplot2::aes(x = .data$percent, ymin = .data$mean - .data$sd,
                               ymax = .data$mean + .data$sd),
      fill = cols[["band"]], alpha = 0.7)
  }
  if (cycles) {
    p <- p + ggplot2::geom_line(data = d, ggplot2::aes(x = .data$percent, y = .data$value,
                                                       group = .data$id,
                                                       colour = .data$side),
                                alpha = 0.25, linewidth = 0.4)
  }
  p <- p + ggplot2::geom_line(data = mean_d, ggplot2::aes(x = .data$percent, y = .data$value,
                                                          colour = .data$side),
                              linewidth = 1.1)
  if (!is.null(x) && nrow(x$cycles)) {
    cc <- x$cycles[x$cycles$valid, ]
    fo <- stats::aggregate(pct ~ side, data = data.frame(
      side = cc$side,
      pct = (cc$foot_off_time - cc$start_time) / (cc$end_time - cc$start_time) * 100),
      FUN = mean)
    p <- p + ggplot2::geom_vline(data = fo, ggplot2::aes(xintercept = .data$pct,
                                                         colour = .data$side),
                                 linetype = 2, linewidth = 0.5)
  }
  p + ggplot2::facet_wrap(~panel, scales = "free_y") +
    ggplot2::scale_colour_manual(values = cols[c("left", "right", "both")],
                                 breaks = c("left", "right"), name = NULL) +
    ggplot2::scale_x_continuous(breaks = seq(0, 100, 25), expand = c(0, 0)) +
    ggplot2::labs(x = "Gait cycle (%)", y = NULL) +
    theme_gait()
}

.panel_name <- function(v) {
  out <- sub("^[LR](?=[A-Z])", "", v, perl = TRUE)
  out <- sub("(_l|_r|_left|_right)$", "", out)
  out
}

#' Plot trajectories with gait events
#'
#' Shows the trajectory of one point component over time with vertical lines
#' at detected or recorded events, and shading outside walking passes. Use it
#' to check event detection.
#'
#' @param x A `gait_trial`.
#' @param points Point names (default: left and right heel).
#' @param component `"x"`, `"y"`, `"z"`, or `"progression"`/`"vertical"`
#'   for the detected axes.
#' @param relative_to_pelvis Subtract the pelvis centre (as used by the Zeni
#'   method).
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_detect_events(gait_simulate(n_strides = 4))
#' plot_gait_events(tr)
plot_gait_events <- function(x, points = NULL, component = "progression",
                             relative_to_pelvis = TRUE) {
  if (is.null(points)) {
    points <- c(gait_find_marker(x, "heel", "left"), gait_find_marker(x, "heel", "right"))
    points <- points[!is.na(points)]
  }
  ax <- gait_axes(x)
  comp <- switch(component, progression = ax$progression, vertical = ax$vertical, component)
  pel <- if (relative_to_pelvis) .pelvis_centre(x)[, comp] else 0
  t <- gait_time(x)
  d <- do.call(rbind, lapply(points, function(p) {
    data.frame(time = t, value = gait_point(x, p)[, comp] - pel, point = p,
               side = .variable_side(p) %|na|% .side_of_keypoint(p))
  }))
  cols <- gait_colours()
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$time, y = .data$value, colour = .data$side)) +
    ggplot2::geom_line(linewidth = 0.6)
  ps <- tryCatch(gait_passes(x), error = function(e) NULL)
  if (!is.null(ps)) {
    r <- rle(is.na(ps$pass))
    ends <- cumsum(r$lengths)
    starts <- ends - r$lengths + 1L
    sh <- data.frame(xmin = ps$time[starts[r$values]], xmax = ps$time[ends[r$values]])
    if (nrow(sh)) {
      p <- p + ggplot2::geom_rect(data = sh, inherit.aes = FALSE,
                                  ggplot2::aes(xmin = .data$xmin, xmax = .data$xmax,
                                               ymin = -Inf, ymax = Inf),
                                  fill = "#9E9E9E", alpha = 0.15)
    }
  }
  ev <- x$events[x$events$type %in% c("foot_strike", "foot_off"), ]
  if (nrow(ev)) {
    p <- p + ggplot2::geom_vline(data = ev, ggplot2::aes(xintercept = .data$time,
                                                         colour = .data$side,
                                                         linetype = .data$type),
                                 linewidth = 0.35)
  }
  p + ggplot2::scale_colour_manual(values = cols[c("left", "right", "both")],
                                   breaks = c("left", "right"), name = NULL,
                                   na.value = cols[["both"]]) +
    ggplot2::scale_linetype_manual(values = c(foot_strike = 1, foot_off = 2), name = NULL) +
    ggplot2::labs(x = "Time (s)", y = paste0(comp, if (relative_to_pelvis)
      " relative to pelvis" else "", " (", if (x$space == "image") "px" else "mm", ")")) +
    theme_gait()
}

`%|na|%` <- function(a, b) if (is.na(a)) b else a

.side_of_keypoint <- function(p) {
  if (grepl("left", p)) "left" else if (grepl("right", p)) "right" else "both"
}

#' Plot spatiotemporal parameters
#'
#' Shows per-cycle values of selected parameters by side.
#'
#' @param st Output of [gait_spatiotemporal()].
#' @param parameters Parameters to show.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
#' plot_spatiotemporal(gait_spatiotemporal(tr))
plot_spatiotemporal <- function(st, parameters = c("speed", "cadence", "stride_length",
                                                   "step_length", "stance_pct",
                                                   "double_support_pct")) {
  parameters <- intersect(parameters, names(st))
  d <- do.call(rbind, lapply(parameters, function(p)
    data.frame(parameter = p, side = st$side, value = st[[p]])))
  d <- d[is.finite(d$value), ]
  labels <- c(speed = "Speed (m/s)", cadence = "Cadence (steps/min)",
              stride_length = "Stride length (m)", step_length = "Step length (m)",
              step_width = "Step width (m)", stance_pct = "Stance (%)",
              swing_pct = "Swing (%)", double_support_pct = "Double support (%)",
              stride_time = "Stride time (s)", step_time = "Step time (s)")
  d$parameter <- factor(labels[d$parameter], levels = labels[parameters])
  cols <- gait_colours()
  ggplot2::ggplot(d, ggplot2::aes(x = .data$side, y = .data$value, colour = .data$side)) +
    ggplot2::geom_boxplot(outlier.shape = NA, width = 0.5) +
    ggplot2::geom_jitter(width = 0.08, height = 0, size = 1.6, alpha = 0.7) +
    ggplot2::facet_wrap(~parameter, scales = "free_y") +
    ggplot2::scale_colour_manual(values = cols[c("left", "right")], guide = "none") +
    ggplot2::labs(x = NULL, y = NULL) +
    theme_gait()
}

#' Plot a stick figure
#'
#' Draws the points of one frame, connected by segments, in the sagittal
#' (progression/vertical) or frontal (mediolateral/vertical) plane, or in image
#' coordinates for keypoint trials.
#'
#' @param x A `gait_trial`.
#' @param time Time of the frame in seconds (nearest frame is used); several
#'   times give overlaid figures.
#' @param plane `"sagittal"` or `"frontal"` (ignored for image space).
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' plot_stick(tr, time = c(0.2, 0.5, 0.8))
plot_stick <- function(x, time = x$start_time, plane = c("sagittal", "frontal")) {
  plane <- match.arg(plane)
  ax <- gait_axes(x)
  h <- if (x$space == "image") "x" else if (plane == "sagittal") ax$progression else
    ax$mediolateral
  v <- ax$vertical
  sg <- ax$vertical_sign
  chains <- list(c("asis", "knee", "ankle", "heel", "toe", "ankle"),
                 c("hip", "knee", "ankle", "heel", "foot_index", "ankle"))
  rows <- list()
  segs <- list()
  for (tm in time) {
    f <- min(max(1L, .time_to_frame(x, tm)), gait_n_frames(x))
    for (side in c("left", "right")) {
      for (ch in chains) {
        nm <- vapply(ch, function(r) {
          if (r == "foot_index") return(.first_present(x, paste0("foot_index_", side)))
          gait_find_marker(x, r, side)
        }, character(1))
        nm <- nm[!is.na(nm)]
        if (length(nm) < 2L) next
        xy <- t(vapply(nm, function(p) {
          m <- gait_point(x, p)[f, ]
          c(m[[h]], m[[v]] * sg)
        }, numeric(2)))
        segs[[length(segs) + 1L]] <- data.frame(h = xy[-nrow(xy), 1], v = xy[-nrow(xy), 2],
                                               h2 = xy[-1, 1], v2 = xy[-1, 2], side = side,
                                               time = tm)
        rows[[length(rows) + 1L]] <- data.frame(h = xy[, 1], v = xy[, 2], side = side,
                                               time = tm)
        break
      }
    }
  }
  if (!length(segs)) cli::cli_abort("No known points for a stick figure.")
  s <- do.call(rbind, segs)
  pts <- do.call(rbind, rows)
  cols <- gait_colours()
  ggplot2::ggplot() +
    ggplot2::geom_segment(data = s, ggplot2::aes(x = .data$h, y = .data$v, xend = .data$h2,
                                                 yend = .data$v2, colour = .data$side),
                          linewidth = 1, lineend = "round") +
    ggplot2::geom_point(data = pts, ggplot2::aes(x = .data$h, y = .data$v,
                                                 colour = .data$side), size = 1.8) +
    ggplot2::scale_colour_manual(values = cols[c("left", "right")], name = NULL) +
    ggplot2::coord_equal() +
    ggplot2::labs(x = h, y = v) +
    theme_gait()
}
