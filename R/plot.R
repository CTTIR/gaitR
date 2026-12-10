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
      legend.position = "bottom",
      plot.margin = ggplot2::margin(6, 14, 6, 6)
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
#' Draws time-normalised curves (from [gait_normalise()]) per side: the mean
#' over cycles as a thick line, the cycle-to-cycle variability as a band
#' (mean +/- SD) and, optionally, the single cycles as thin lines. A normative
#' reference can be shown as a grey band, and mean foot off per side as a
#' dashed line. 'Plug-in Gait' variables get clinical panel titles (for
#' example "Knee flexion/extension") and units.
#' Left mean curves are solid and right mean curves dashed. Phases unavailable
#' in every cycle remain gaps; available cycles alone contribute at other phases.
#'
#' @param data Output of [gait_normalise()].
#' @param variables Variables to show (default: all in `data`), in panel order.
#' @param component Component to show (`"x"` is the sagittal plane for
#'   'Plug-in Gait' angles).
#' @param reference Optional data frame with columns `variable`, `percent`,
#'   `mean`, `sd` (and optionally `component`) for a normative band, for
#'   example from [gait_reference()].
#' @param x A `gait_trial` to mark mean foot off per side (optional).
#' @param cycles Show single cycles as thin lines.
#' @param band Show the cycle-to-cycle variability (mean +/- SD) per side.
#' @param ncol Number of panel columns.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
#' nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
#' plot_gait_curves(nd, x = tr)
plot_gait_curves <- function(data, variables = NULL, component = "x", reference = NULL,
                             x = NULL, cycles = FALSE, band = TRUE, ncol = NULL) {
  if (!is.data.frame(data) || !all(c("variable", "percent", "value") %in% names(data))) {
    cli::cli_abort(c("{.arg data} must be the output of {.fn gait_normalise}.",
                     i = "Run {.code gait_normalise(trial, variables = ...)} first."))
  }
  if (!is.null(variables)) data <- data[data$variable %in% variables, ]
  d <- data[data$component == .comp_for(data$variable, component) |
              data$component == "value", ]
  if (!nrow(d)) cli::cli_abort("No data for the requested variables and component.")
  vars <- if (is.null(variables)) unique(d$variable) else intersect(variables, unique(d$variable))
  keys <- unique(.panel_name(vars))
  labs <- vapply(keys, .panel_label, character(1), component = component)
  d$panel <- factor(labs[.panel_name(d$variable)], levels = unique(labs))
  d$id <- paste(d$variable, d$side, d$cycle)
  agg <- function(f) stats::aggregate(value ~ panel + side + percent, data = d,
    na.action = stats::na.pass, FUN = function(v) {
      v <- v[is.finite(v)]
      if (length(v)) f(v) else NA_real_
    })
  mean_d <- agg(mean)
  sd_d <- agg(function(v) if (length(v) > 1L) stats::sd(v) else NA_real_)
  mean_d$sd <- sd_d$value[match(paste(mean_d$panel, mean_d$side, mean_d$percent),
                                paste(sd_d$panel, sd_d$side, sd_d$percent))]
  cols <- gait_colours()
  p <- ggplot2::ggplot()
  if (!is.null(reference)) {
    ref <- as.data.frame(reference)
    if ("component" %in% names(ref)) {
      ref <- ref[ref$component == .comp_for(ref$variable, component) |
                   ref$component == "value", ]
    }
    ref <- ref[.panel_name(ref$variable) %in% keys, ]
    if ("side" %in% names(ref)) {
      ref <- stats::aggregate(cbind(mean, sd) ~ variable + percent,
                              data = transform(ref, variable = .panel_name(ref$variable)),
                              FUN = mean)
    }
    ref$panel <- factor(labs[.panel_name(ref$variable)], levels = unique(labs))
    p <- p + ggplot2::geom_ribbon(
      data = ref, ggplot2::aes(x = .data$percent, ymin = .data$mean - .data$sd,
                               ymax = .data$mean + .data$sd),
      fill = cols[["band"]], alpha = 0.8)
  }
  if (band) {
    bd <- mean_d[is.finite(mean_d$sd), ]
    if (nrow(bd)) {
      p <- p + ggplot2::geom_ribbon(
        data = bd, ggplot2::aes(x = .data$percent, ymin = .data$value - .data$sd,
                                ymax = .data$value + .data$sd, fill = .data$side,
                                group = .data$side), alpha = 0.18, show.legend = FALSE)
    }
  }
  if (cycles) {
    p <- p + ggplot2::geom_line(data = d, ggplot2::aes(x = .data$percent, y = .data$value,
                                                       group = .data$id,
                                                       colour = .data$side),
                                alpha = 0.3, linewidth = 0.35)
  }
  if (!is.null(x) && !is.null(x$cycles) && nrow(x$cycles)) {
    cc <- x$cycles[x$cycles$valid, ]
    if (nrow(cc)) {
      fo <- stats::aggregate(pct ~ side, data = data.frame(
        side = cc$side,
        pct = (cc$foot_off_time - cc$start_time) / (cc$end_time - cc$start_time) * 100),
        FUN = mean)
      p <- p + ggplot2::geom_vline(data = fo, ggplot2::aes(xintercept = .data$pct,
                                                           colour = .data$side),
                                   linetype = "22", linewidth = 0.45, show.legend = FALSE)
    }
  }
  p <- p + ggplot2::geom_hline(yintercept = 0, colour = "#BDBDBD", linewidth = 0.3) +
    ggplot2::geom_line(data = mean_d, ggplot2::aes(x = .data$percent, y = .data$value,
                                                   colour = .data$side, linetype = .data$side),
                       linewidth = 1.05, na.rm = TRUE)
  unit <- unique(vapply(vars, .var_unit, character(1)))
  ylab <- if (length(unit) == 1L && nzchar(unit)) unit else NULL
  p + ggplot2::facet_wrap(~panel, scales = "free_y", ncol = ncol) +
    ggplot2::scale_colour_manual(values = cols[c("left", "right", "both")],
                                 breaks = c("left", "right"), name = NULL,
                                 labels = c("Left", "Right")) +
    ggplot2::scale_fill_manual(values = cols[c("left", "right", "both")], guide = "none") +
    ggplot2::scale_linetype_manual(values = c(left = "solid", right = "22", both = "solid"),
                                   breaks = c("left", "right"), name = NULL,
                                   labels = c("Left", "Right")) +
    ggplot2::scale_x_continuous(breaks = seq(0, 100, 25), expand = c(0, 0)) +
    ggplot2::labs(x = "Gait cycle (%)", y = ylab) +
    theme_gait()
}

.panel_name <- function(v) vapply(v, .strip_side, character(1), USE.NAMES = FALSE)

# Clinical labels of 'Plug-in Gait' outputs per component (x, y, z).
.pig_labels <- list(
  PelvisAngles = c("Pelvic tilt", "Pelvic obliquity", "Pelvic rotation"),
  HipAngles = c("Hip flexion/extension", "Hip ab/adduction", "Hip rotation"),
  KneeAngles = c("Knee flexion/extension", "Knee varus/valgus", "Knee rotation"),
  AnkleAngles = c("Ankle dorsi/plantarflexion", "Ankle inversion/eversion",
                  "Ankle rotation"),
  FootProgressAngles = c("Foot tilt", "Foot obliquity", "Foot progression"),
  SpineAngles = c("Spine flexion/extension", "Spine lateral bending", "Spine rotation"),
  ThoraxAngles = c("Thorax tilt", "Thorax obliquity", "Thorax rotation"),
  HipMoment = c("Hip flexion/extension moment", "Hip ab/adduction moment",
                "Hip rotation moment"),
  KneeMoment = c("Knee flexion/extension moment", "Knee varus/valgus moment",
                 "Knee rotation moment"),
  AnkleMoment = c("Ankle dorsi/plantarflexion moment", "Ankle inversion/eversion moment",
                  "Ankle rotation moment"),
  HipPower = c("Hip power", "Hip power", "Hip power"),
  KneePower = c("Knee power", "Knee power", "Knee power"),
  AnklePower = c("Ankle power", "Ankle power", "Ankle power"),
  GroundReactionForce = c("GRF anterior/posterior", "GRF medial/lateral", "GRF vertical")
)

# 'Plug-in Gait' stores the total joint power in the z component.
.comp_for <- function(variable, component) {
  ifelse(grepl("Power", variable) & component == "x", "z", component)
}

.panel_label <- function(key, component = "x") {
  lab <- .pig_labels[[key]]
  i <- match(component, c("x", "y", "z"))
  if (!is.null(lab) && !is.na(i)) return(lab[[i]])
  if (component %in% c("x", "y", "z")) paste0(key, " (", component, ")") else key
}

.var_unit <- function(v) {
  if (grepl("Angle", v) || grepl("angle|flexion|adduction|rotation|tilt|list", v)) {
    return("Angle (\u00b0)")
  }
  if (grepl("Moment", v)) return("Moment (N\u00b7mm/kg)")
  if (grepl("Power", v)) return("Power (W/kg)")
  if (grepl("Force", v)) return("Force (N/kg)")
  ""
}

#' Plot trajectories with gait events
#'
#' Shows the trajectory of one point component over time with the events
#' marked on it: filled circles at foot strike, open triangles at foot off.
#' Events from other sources (for example the file or force plates) are shown
#' as ticks in separate tracks below the trajectory, so detected and reference
#' events can be compared at a glance. Time outside walking passes is shaded.
#'
#' @param x A `gait_trial`.
#' @param points Point names (default: left and right heel).
#' @param component `"x"`, `"y"`, `"z"`, or `"progression"`/`"vertical"`
#'   for the detected axes.
#' @param relative_to_pelvis Subtract the pelvis centre (as used by the Zeni
#'   method).
#' @param source Event source drawn on the trajectory (default: `"algorithm"`
#'   if present, otherwise the first source); all other sources get a track.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_detect_events(gait_simulate(n_strides = 4))
#' plot_gait_events(tr)
plot_gait_events <- function(x, points = NULL, component = "progression",
                             relative_to_pelvis = TRUE, source = NULL) {
  default_points <- is.null(points)
  if (default_points) {
    points <- c(gait_find_marker(x, "heel", "left"), gait_find_marker(x, "heel", "right"))
    points <- points[!is.na(points)]
  }
  if (!length(points)) cli::cli_abort("No heel points found; give {.arg points}.")
  ax <- gait_axes(x)
  comp <- switch(component, progression = ax$progression, vertical = ax$vertical, component)
  pel <- if (relative_to_pelvis) .pelvis_centre(x)[, comp] else 0
  t <- gait_time(x)
  d <- do.call(rbind, lapply(points, function(p) {
    data.frame(time = t, value = gait_point(x, p)[, comp] - pel, point = p,
               side = .variable_side(p) %|na|% .side_of_keypoint(p))
  }))
  cols <- gait_colours()
  rng <- range(d$value, na.rm = TRUE)
  span <- diff(rng)
  if (!is.finite(span) || span == 0) span <- 1
  p <- ggplot2::ggplot()
  ps <- tryCatch(gait_passes(x), error = function(e) NULL)
  if (!is.null(ps)) {
    r <- rle(is.na(ps$pass))
    ends <- cumsum(r$lengths)
    starts <- ends - r$lengths + 1L
    sh <- data.frame(xmin = ps$time[starts[r$values]], xmax = ps$time[ends[r$values]])
    if (nrow(sh)) {
      p <- p + ggplot2::geom_rect(data = sh, ggplot2::aes(xmin = .data$xmin, xmax = .data$xmax,
                                                          ymin = -Inf, ymax = Inf),
                                  fill = "#9E9E9E", alpha = 0.15)
    }
  }
  p <- p + ggplot2::geom_line(data = d, ggplot2::aes(x = .data$time, y = .data$value,
                                                     colour = .data$side, group = .data$point),
                              linewidth = 0.6)
  ev <- x$events[x$events$type %in% c("foot_strike", "foot_off") & is.finite(x$events$time), ]
  type_lab <- c(foot_strike = "Foot strike", foot_off = "Foot off")
  src_lab <- c(algorithm = "Detected", file = "File", forceplate = "Force plate",
               user = "User")
  breaks_y <- NULL
  if (nrow(ev)) {
    srcs <- unique(ev$source)
    main <- source %||% (if ("algorithm" %in% srcs) "algorithm" else srcs[1])
    on <- ev[ev$source == main, ]
    if (nrow(on)) {
      on$value <- vapply(seq_len(nrow(on)), function(i) {
        dd <- d[d$side == on$side[i], ]
        if (!nrow(dd)) return(NA_real_)
        stats::approx(dd$time, dd$value, on$time[i], rule = 2)$y
      }, numeric(1))
      on$type <- factor(type_lab[on$type], levels = type_lab)
      p <- p + ggplot2::geom_point(data = on, ggplot2::aes(x = .data$time, y = .data$value,
                                                           colour = .data$side,
                                                           shape = .data$type),
                                   size = 2.3, stroke = 0.9, fill = "white")
    }
    tracks <- setdiff(srcs, main)
    lane_h <- 0.07 * span
    lanes <- list()
    for (k in seq_along(tracks)) {
      tk <- ev[ev$source == tracks[k], ]
      y0 <- rng[1] - (k + 0.3) * 1.6 * lane_h
      tk$y0 <- y0
      tk$y1 <- y0 + ifelse(tk$type == "foot_strike", lane_h, 0.55 * lane_h)
      lanes[[k]] <- data.frame(y = y0 + lane_h / 2, label = src_lab[tracks[k]] %|na|%
                                 tracks[k])
      p <- p + ggplot2::geom_segment(data = tk, ggplot2::aes(x = .data$time, xend = .data$time,
                                                             y = .data$y0, yend = .data$y1,
                                                             colour = .data$side),
                                     linewidth = 0.7, show.legend = FALSE)
    }
    if (length(lanes)) {
      ln <- do.call(rbind, lanes)
      p <- p + ggplot2::geom_text(data = ln, ggplot2::aes(x = -Inf, y = .data$y,
                                                          label = .data$label),
                                  hjust = -0.05, size = 2.9, colour = "#616161")
      breaks_y <- pretty(rng)
      breaks_y <- breaks_y[breaks_y >= rng[1] - 0.05 * span]
      p <- p + ggplot2::annotate("text", x = -Inf, y = Inf,
                                 label = paste0(src_lab[main] %|na|% main, " (on the curve)"),
                                 hjust = -0.05, vjust = 1.3, size = 2.9, colour = "#616161")
    }
  }
  what <- if (default_points) "Heel" else "Position"
  ylab <- paste0(what, ", ", if (comp == ax$progression && x$space != "image")
    "progression" else comp, if (relative_to_pelvis) " relative to pelvis" else "",
    " (", if (x$space == "image") "px" else "mm", ")")
  p + ggplot2::scale_colour_manual(values = cols[c("left", "right", "both")],
                                   breaks = c("left", "right"), labels = c("Left", "Right"),
                                   name = NULL, na.value = cols[["both"]]) +
    ggplot2::scale_shape_manual(values = c("Foot strike" = 16, "Foot off" = 24),
                                name = NULL, drop = FALSE) +
    ggplot2::scale_y_continuous(breaks = breaks_y %||% ggplot2::waiver()) +
    ggplot2::labs(x = "Time (s)", y = ylab) +
    theme_gait()
}

`%|na|%` <- function(a, b) if (length(a) == 0L || is.na(a)) b else a

.side_of_keypoint <- function(p) {
  if (grepl("left", p)) "left" else if (grepl("right", p)) "right" else "both"
}

#' Plot spatiotemporal parameters
#'
#' Shows per-cycle values of selected parameters by side, as box plots with the
#' single cycles. With a `group` column in `st` (for example after binding the
#' results of several people), groups are shown side by side.
#'
#' @param st Output of [gait_spatiotemporal()], optionally with a `group`
#'   column.
#' @param parameters Parameters to show.
#' @param ncol Number of panel columns.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
#' plot_spatiotemporal(gait_spatiotemporal(tr))
plot_spatiotemporal <- function(st, parameters = c("speed", "cadence", "stride_length",
                                                   "step_length", "stance_pct",
                                                   "double_support_pct"), ncol = 3) {
  parameters <- intersect(parameters, names(st))
  grp <- if ("group" %in% names(st)) as.character(st$group) else rep("", nrow(st))
  d <- do.call(rbind, lapply(parameters, function(p)
    data.frame(parameter = p, side = st$side, group = grp, value = st[[p]])))
  d <- d[is.finite(d$value), ]
  labels <- c(speed = "Speed (m/s)", cadence = "Cadence (steps/min)",
              stride_length = "Stride length (m)", step_length = "Step length (m)",
              step_width = "Step width (m)", stance_pct = "Stance (%)",
              swing_pct = "Swing (%)", double_support_pct = "Double support (%)",
              stride_time = "Stride time (s)", step_time = "Step time (s)")
  d$parameter <- factor(labels[d$parameter], levels = labels[parameters])
  d$side <- factor(d$side, levels = c("left", "right"), labels = c("Left", "Right"))
  grouped <- length(unique(grp)) > 1L
  if (grouped) d$group <- factor(d$group, levels = unique(grp))
  cols <- gait_colours()
  pos <- ggplot2::position_dodge(width = 0.7)
  xvar <- if (grouped) "group" else "side"
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[xvar]], y = .data$value,
                                       colour = .data$side)) +
    ggplot2::geom_boxplot(outlier.shape = NA, width = 0.55, position = pos,
                          fill = NA, linewidth = 0.5) +
    ggplot2::geom_point(position = ggplot2::position_jitterdodge(
      jitter.width = 0.12, dodge.width = 0.7, seed = 1), size = 1.5, alpha = 0.75) +
    ggplot2::facet_wrap(~parameter, scales = "free_y", ncol = ncol) +
    ggplot2::scale_colour_manual(values = unname(cols[c("left", "right")]),
                                 name = NULL, drop = FALSE) +
    ggplot2::labs(x = NULL, y = NULL) +
    theme_gait()
  if (!grouped) p <- p + ggplot2::guides(colour = "none")
  p
}

#' Plot the Movement Analysis Profile
#'
#' Bar chart of the Gait Variable Scores per variable and side, with the Gait
#' Profile Score in the first panel (Baker et al. 2009). An optional `group`
#' column (for example after binding the scores of several people) shows the
#' groups side by side. A dashed line marks the typical GPS of unimpaired
#' adults reported by Baker et al. (about 5 degrees) for orientation only.
#'
#' @param gps Output of [gait_profile_score()], optionally with a `group`
#'   column.
#' @param typical Value drawn as orientation line (degrees); `NULL` for none.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' people <- lapply(1:4, function(i) {
#'   tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, seed = i)))
#'   gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
#'                                    "LHipAngles", "RHipAngles"))
#' })
#' ref <- gait_reference(people)
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, asymmetry = 0.2)))
#' nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
#'                                        "LHipAngles", "RHipAngles"))
#' plot_gait_profile(gait_profile_score(nd, ref, allow_partial = TRUE))
plot_gait_profile <- function(gps, typical = 5) {
  d <- as.data.frame(gps)
  d <- d[d$side %in% c("left", "right"), ]
  if (!nrow(d)) cli::cli_abort("{.arg gps} must be the output of {.fn gait_profile_score}.")
  grouped <- "group" %in% names(d) && length(unique(d$group)) > 1L
  lev <- unique(c(d$label[d$variable %in% c("GPS", "partial_GPS")],
                  d$label[!d$variable %in% c("GPS", "partial_GPS")]))
  d$label <- factor(d$label, levels = lev)
  d$side <- factor(d$side, levels = c("left", "right"), labels = c("Left", "Right"))
  cols <- gait_colours()
  p <- ggplot2::ggplot(d, ggplot2::aes(x = if (grouped) .data$group else .data$side,
                                       y = .data$gvs, fill = .data$side)) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.8), width = 0.75)
  if (!is.null(typical) && any(d$variable == "GPS")) {
    p <- p + ggplot2::geom_hline(
      data = data.frame(label = factor("Gait Profile Score", levels = lev), y = typical),
      ggplot2::aes(yintercept = .data$y), linetype = "22", colour = "#616161",
      linewidth = 0.4)
  }
  p + ggplot2::facet_wrap(~label, nrow = 2,
                          labeller = ggplot2::label_wrap_gen(width = 16)) +
    ggplot2::scale_fill_manual(values = unname(cols[c("left", "right")]), name = NULL) +
    ggplot2::scale_x_discrete(labels = function(v) gsub(" ", "\n", v)) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.08))) +
    ggplot2::labs(x = NULL, y = "Score (\u00b0)") +
    theme_gait() +
    ggplot2::theme(panel.grid.major.x = ggplot2::element_blank(),
                   strip.text = ggplot2::element_text(size = 8.5))
}

#' Plot a stick figure
#'
#' Draws the points of one or more frames, connected by segments, in the
#' sagittal (progression/vertical) or frontal (mediolateral/vertical) plane, or
#' in image coordinates for keypoint trials. Several frames are drawn as a
#' stroboscopic sequence that fades from early (light) to late (dark); with
#' `cycle` the frames are spread evenly over one gait cycle.
#'
#' @param x A `gait_trial`.
#' @param time Time(s) of the frame(s) in seconds (nearest frame is used).
#' @param plane `"sagittal"` or `"frontal"` (ignored for image space).
#' @param cycle Optional row number of `x$cycles` (after [gait_cycles()]):
#'   draw `n` frames spread over that cycle instead of `time`.
#' @param n Number of frames for `cycle`.
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' plot_stick(tr, time = c(0.2, 0.5, 0.8))
#' tr <- gait_cycles(gait_detect_events(tr))
#' plot_stick(tr, cycle = 1)
plot_stick <- function(x, time = x$start_time, plane = c("sagittal", "frontal"),
                       cycle = NULL, n = 9L) {
  plane <- match.arg(plane)
  if (!is.null(cycle)) {
    if (is.null(x$cycles) || !nrow(x$cycles) || cycle > nrow(x$cycles)) {
      cli::cli_abort("No cycle {cycle}; run {.fn gait_cycles} first.")
    }
    cc <- x$cycles[cycle, ]
    time <- seq(cc$start_time, cc$end_time, length.out = n)
  }
  ax <- gait_axes(x)
  img <- x$space == "image"
  h <- if (img) "x" else if (plane == "sagittal") ax$progression else ax$mediolateral
  v <- if (img) "y" else ax$vertical
  sg <- if (img) -1 else ax$vertical_sign
  chains <- list(c("asis", "knee", "ankle", "heel", "toe", "ankle"),
                 c("hip", "knee", "ankle", "heel", "foot_index", "ankle"))
  # Draw the walking direction from left to right.
  flip <- 1
  if (!img && plane == "sagittal") {
    fr <- vapply(range(time), function(tm) min(max(1L, .time_to_frame(x, tm)), gait_n_frames(x)),
                 1L)
    pc <- tryCatch(.pelvis_centre(x)[, h], error = function(e) NULL)
    if (!is.null(pc)) {
      if (fr[1] == fr[2]) fr <- c(max(1L, fr[1] - 5L), min(gait_n_frames(x), fr[1] + 5L))
      dd <- pc[fr[2]] - pc[fr[1]]
      if (is.finite(dd) && dd < 0) flip <- -1
    }
  }
  rows <- list()
  segs <- list()
  for (k in seq_along(time)) {
    tm <- time[k]
    f <- min(max(1L, .time_to_frame(x, tm)), gait_n_frames(x))
    for (side in c("left", "right")) {
      candidates <- lapply(chains, function(ch) {
        vapply(ch, function(r) {
          if (r == "foot_index") return(.first_present(x, paste0("foot_index_", side)))
          gait_find_marker(x, r, side)
        }, character(1))
      })
      # Use the most complete naming scheme; a shorter marker chain must not
      # hide recognised keypoint hips. Missing landmarks break adjacent edges.
      nm <- candidates[[which.max(vapply(candidates, function(z) sum(!is.na(z)), integer(1)))]]
      if (sum(!is.na(nm)) >= 2L) {
        xy <- t(vapply(nm, function(p) {
          if (is.na(p)) return(c(NA_real_, NA_real_))
          m <- gait_point(x, p)[f, ]
          c(m[[h]] * flip, m[[v]] * sg)
        }, numeric(2)))
        segs[[length(segs) + 1L]] <- data.frame(h = xy[-nrow(xy), 1], v = xy[-nrow(xy), 2],
                                               h2 = xy[-1, 1], v2 = xy[-1, 2], side = side,
                                               k = k)
        rows[[length(rows) + 1L]] <- data.frame(h = xy[, 1], v = xy[, 2], side = side,
                                               k = k)
      }
    }
  }
  if (!length(segs)) cli::cli_abort("No known points for a stick figure.")
  s <- do.call(rbind, segs)
  pts <- do.call(rbind, rows)
  if (!img && plane == "sagittal") {
    o <- min(pts$h, na.rm = TRUE)
    s$h <- s$h - o
    s$h2 <- s$h2 - o
    pts$h <- pts$h - o
  }
  nk <- length(time)
  alpha <- if (nk > 1L) seq(0.3, 1, length.out = nk) else 1
  s$alpha <- alpha[s$k]
  pts$alpha <- alpha[pts$k]
  cols <- gait_colours()
  unit <- if (img) "px" else "mm"
  hl <- if (img) "Image x" else if (plane == "sagittal") {
    "Progression"
  } else "Mediolateral"
  vl <- if (img) "Image y (up)" else "Vertical"
  ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = if (img) NULL else 0, colour = "#BDBDBD",
                        linewidth = 0.3) +
    ggplot2::geom_segment(data = s, ggplot2::aes(x = .data$h, y = .data$v, xend = .data$h2,
                                                 yend = .data$v2, colour = .data$side,
                                                 alpha = .data$alpha),
                          linewidth = 1, lineend = "round", na.rm = TRUE) +
    ggplot2::geom_point(data = pts, ggplot2::aes(x = .data$h, y = .data$v,
                                                 colour = .data$side, alpha = .data$alpha),
                        size = 1.5, na.rm = TRUE) +
    ggplot2::scale_colour_manual(values = cols[c("left", "right")], name = NULL,
                                 labels = c("Left", "Right")) +
    ggplot2::scale_alpha_identity() +
    ggplot2::coord_equal() +
    ggplot2::labs(x = paste0(hl, " (", unit, ")"), y = paste0(vl, " (", unit, ")")) +
    theme_gait()
}

#' Plot a residual analysis for the filter cut-off
#'
#' Shows the residual between raw and filtered trajectories against the
#' cut-off frequency (Winter 2009), with the fitted noise line and the chosen
#' cut-off from [gait_residual_cutoff()].
#'
#' @param r Output of [gait_residual_cutoff()].
#' @return A 'ggplot2' object.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 4, noise = 1.5, seed = 1)
#' plot_residual_cutoff(gait_residual_cutoff(tr))
plot_residual_cutoff <- function(r) {
  if (!is.list(r) || is.null(r$table)) {
    cli::cli_abort("{.arg r} must be the output of {.fn gait_residual_cutoff}.")
  }
  cols <- gait_colours()
  tab <- r$table
  p <- ggplot2::ggplot(tab, ggplot2::aes(x = .data$cutoff, y = .data$residual)) +
    ggplot2::geom_line(colour = cols[["both"]], linewidth = 0.7) +
    ggplot2::geom_point(colour = cols[["both"]], size = 1.2)
  if (!is.null(r$noise_level) && is.finite(r$noise_level)) {
    p <- p + ggplot2::geom_hline(yintercept = r$noise_level, linetype = "22",
                                 colour = cols[["right"]], linewidth = 0.5)
  }
  p + ggplot2::geom_vline(xintercept = r$cutoff, colour = cols[["accent"]], linewidth = 0.8) +
    ggplot2::annotate("text", x = r$cutoff, y = max(tab$residual, na.rm = TRUE),
                      label = sprintf(" %.1f Hz", r$cutoff), hjust = 0, vjust = 1,
                      size = 3.4, fontface = "bold", colour = cols[["accent"]]) +
    ggplot2::labs(x = "Cut-off frequency (Hz)", y = "Residual (mm)") +
    theme_gait()
}
