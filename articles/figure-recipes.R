# Shared recipes for article figures and the README. All inputs are bundled
# CC0 recordings or simulations with known truth; no external data are read.
.article_theme <- function(base_size = 12) {
  theme_gait(base_size = base_size) + ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = "white", colour = NA),
    plot.title.position = "plot", plot.caption.position = "plot",
    plot.caption = ggplot2::element_text(hjust = 0, colour = "#565656", size = 9),
    strip.text = ggplot2::element_text(size = 11))
}

.article_views <- function() list(Side = c(0, 4), Front = c(90, 6),
                                 `Oblique left` = c(135, 12),
                                 `Oblique right` = c(45, 12))

.article_hero <- function() {
  x <- gait_events_forceplate(vancriekinge_trials$healthy_1)
  instant <- 3.3
  views <- .article_views()
  fitted <- lapply(views, function(v) plot_skeleton_3d(x, time = instant,
    azimuth = v[1], elevation = v[2])$coordinates$limits)
  ylim <- range(unlist(lapply(fitted, `[[`, "y")))
  span <- max(vapply(fitted, function(l) diff(l$x), numeric(1)), diff(ylim) * 0.72)
  scenes <- lapply(names(views), function(n) {
    v <- views[[n]]
    limits <- list(x = mean(fitted[[n]]$x) + c(-0.5, 0.5) * span, y = ylim)
    plot_skeleton_3d(x, time = instant, azimuth = v[1], elevation = v[2], limits = limits) +
      ggplot2::labs(title = n) +
      ggplot2::theme(plot.title = ggplot2::element_text(size = 16, hjust = 0.5),
        panel.border = ggplot2::element_rect(colour = "#E3E3E3", fill = NA, linewidth = 0.5))
  })
  time <- gait_time(x)
  keep <- time >= 2.76 & time <= 3.74
  knee <- do.call(rbind, lapply(c("left", "right"), function(s) {
    data.frame(time = time[keep], value = gait_point(x, if (s == "left")
      "LKneeAngles" else "RKneeAngles")[keep, 1], side = s)
  }))
  p <- ggplot2::ggplot(knee, ggplot2::aes(time, value, colour = side, linetype = side)) +
    ggplot2::geom_vline(xintercept = instant, colour = "grey65") +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::scale_colour_manual(values = gait_colours()[c("left", "right")]) +
    ggplot2::scale_linetype_manual(values = c(left = "solid", right = "22")) +
    ggplot2::labs(x = "Time (s)", y = "Flexion (degrees)", colour = NULL,
                  linetype = NULL, title = "Knee angles") + .article_theme(16) +
    ggplot2::theme(plot.title.position = "panel", axis.title.y = ggplot2::element_text(size = 14))
  plates <- gait_forceplates(x)
  ta <- x$start_time + (seq_along(plates[[1]]$fz) - 1) / x$analog_rate
  force <- data.frame(time = ta, value = Reduce(`+`, lapply(plates, `[[`, "fz")))
  force <- force[force$time >= 2.76 & force$time <= 3.74, ]
  f <- ggplot2::ggplot(force, ggplot2::aes(time, value)) +
    ggplot2::geom_vline(xintercept = instant, colour = "grey65") +
    ggplot2::geom_area(fill = "#DCE7EF", alpha = 0.8) +
    ggplot2::geom_line(colour = "#365B75", linewidth = 0.7) +
    ggplot2::labs(x = "Time (s)", y = "Force (N)", title = "Total vertical force") +
    .article_theme(16) + ggplot2::theme(plot.title.position = "panel")
  patchwork::wrap_plots(patchwork::wrap_plots(scenes, nrow = 1, widths = rep(1, 4)),
                        patchwork::wrap_plots(p, f, nrow = 1, widths = c(1, 1)),
                        ncol = 1, heights = c(1.7, 1)) +
    patchwork::plot_annotation(
      title = "One walk. Geometry, movement and force.",
      subtitle = "Recorded markers and model joint centres | one shared clock | pose at 3.30 s",
      caption = "Van Criekinge et al. (2023), CC0; healthy_1. Positions: mm; force vectors: 0.8 mm/N. Left: terracotta; right: blue.",
      theme = .article_theme(16))
}

.article_curves <- function(group = "stroke") {
  vars <- paste0(rep(c("L", "R"), 3), rep(c("HipAngles", "KneeAngles", "AnkleAngles"), each = 2))
  trials <- vancriekinge_trials[startsWith(names(vancriekinge_trials), group)]
  do.call(rbind, lapply(seq_along(trials), function(i) {
    d <- gait_normalise(gait_cycles(trials[[i]], source = "file"), variables = vars)
    d$cycle <- paste(i, d$cycle, sep = ":")
    d
  }))
}

.article_profile <- function(group = "stroke", component = "x", ncol = 3) {
  d <- .article_curves(group)
  x <- gait_cycles(vancriekinge_trials[[paste0(group, "_1")]], source = "file")
  plot_gait_curves(d, component = component, reference = vancriekinge_reference,
                   x = x, ncol = ncol) + .article_theme() +
    ggplot2::labs(subtitle = paste(if (group == "stroke") "One person after stroke" else
      "One able-bodied adult", "| three walks | grey: reference mean +/- SD"))
}

.article_qc <- function() {
  raw <- gait_simulate(n_strides = 3, noise = 2, seed = 41)
  raw$points[150:155, "LHEE", ] <- NA_real_
  raw$points[200:220, "LHEE", ] <- NA_real_
  filled <- gait_fill_gaps(raw, max_gap = 10)
  filtered <- gait_filter(filled, cutoff = 6)
  d <- do.call(rbind, lapply(c("raw", "filled", "filtered"), function(n) {
    x <- get(n)
    data.frame(time = gait_time(x), height = gait_point(x, "LHEE")[, "z"],
               stage = n)
  }))
  d <- d[d$time >= 1.2 & d$time <= 2.5, ]
  d$stage <- factor(d$stage, levels = c("raw", "filled", "filtered"),
                    labels = c("Raw: 2 mm noise + two gaps", "Fill gaps up to 10 frames",
                               "Filter: 6 Hz, zero lag"))
  ggplot2::ggplot(d, ggplot2::aes(time, height)) +
    ggplot2::annotate("rect", xmin = 1.49, xmax = 1.54, ymin = -Inf, ymax = Inf,
                      fill = "#F1E0D9", alpha = 0.6) +
    ggplot2::annotate("rect", xmin = 1.99, xmax = 2.19, ymin = -Inf, ymax = Inf,
                      fill = "grey90", alpha = 0.7) +
    ggplot2::geom_line(colour = gait_colours()[["left"]], linewidth = 0.7, na.rm = TRUE) +
    ggplot2::facet_wrap(~stage, ncol = 1) +
    ggplot2::labs(x = "Time (s)", y = "Left heel height (mm)",
      caption = "Known simulation. Shading marks missing input: 6 frames (warm) and 21 frames (grey). The long gap remains missing.") +
    .article_theme()
}

.article_event_anatomy <- function() {
  x <- vancriekinge_trials$healthy_1 |>
    gait_filter(cutoff = 6) |> gait_events_forceplate() |> gait_detect_events()
  ref <- x$events[x$events$source == "forceplate" & x$events$type == "foot_strike", ]
  ref <- ref[which.min(abs(ref$time - 3.3)), ]
  side <- ref$side
  plate_id <- as.integer(sub("plate ", "", ref$method))
  plate <- gait_forceplates(x)[[plate_id]]
  tm <- gait_time(x)
  marker <- gait_find_marker(x, "heel", side)
  heel <- gait_point(x, marker)[, gait_axes(x)$progression]
  velocity <- c(NA_real_, diff(heel) * x$rate)
  ta <- x$start_time + (seq_along(plate$fz) - 1) / x$analog_rate
  d <- rbind(data.frame(time = tm, value = velocity, panel = "Heel velocity (mm/s)"),
             data.frame(time = ta, value = plate$fz, panel = "Single-plate vertical force (N)"))
  win <- ref$time + c(-0.2, 0.3)
  d <- d[d$time >= win[1] & d$time <= win[2], ]
  events <- x$events[x$events$side == side & x$events$type == "foot_strike" &
    x$events$time >= win[1] & x$events$time <= win[2] &
    x$events$source %in% c("algorithm", "forceplate"), ]
  events$source <- ifelse(events$source == "algorithm", "Detected", "Plate reference")
  ggplot2::ggplot(d, ggplot2::aes(time, value)) +
    ggplot2::geom_line(colour = gait_colours()[[side]], linewidth = 0.8) +
    ggplot2::geom_vline(data = events, ggplot2::aes(xintercept = time, linetype = source),
                        colour = "#303030", linewidth = 0.65) +
    ggplot2::geom_hline(data = data.frame(panel = "Single-plate vertical force (N)", y = 20),
                       ggplot2::aes(yintercept = y), colour = "grey55", linetype = "dotted") +
    ggplot2::facet_wrap(~panel, ncol = 1, scales = "free_y") +
    ggplot2::scale_linetype_manual(values = c(Detected = "solid", `Plate reference` = "22")) +
    ggplot2::labs(x = "Time (s)", y = NULL, linetype = NULL,
      subtitle = paste("Recorded", side, "foot strike | plate", plate_id),
      caption = "Bundled healthy_1, 6 Hz marker filter. Dotted line: 20 N contact threshold.\nTiming error = detected minus reference: positive means later. This is one contact, not a population estimate.") +
    .article_theme()
}

.article_treadmill <- function() {
  original <- gait_simulate(n_strides = 3, speed = 1.2, seed = 14)
  tm <- original
  position <- tm$point_info$type %in% c("marker", "keypoint")
  for (j in which(position)) tm$points[, j, "x"] <- tm$points[, j, "x"] -
    1200 * (gait_time(tm) - tm$start_time)
  recovered <- gait_treadmill_to_overground(tm, speed = 1.2)
  d <- rbind(data.frame(time = gait_time(tm), x = gait_point(tm, "LHEE")[, "x"],
                         frame = "Laboratory: person stays in place"),
             data.frame(time = gait_time(recovered), x = gait_point(recovered, "LHEE")[, "x"],
                         frame = "Compensated: belt motion added back"))
  ggplot2::ggplot(d, ggplot2::aes(time, x)) +
    ggplot2::geom_line(colour = gait_colours()[["left"]], linewidth = 0.8) +
    ggplot2::facet_wrap(~frame, ncol = 1) +
    ggplot2::labs(x = "Time (s)", y = "Heel progression (mm)",
      caption = "Simulated treadmill, known belt speed 1.20 m/s; same scale and clock. Compensation restores the original trajectory.") +
    .article_theme()
}

.article_projection <- function() {
  sim <- gait_simulate(n_strides = 3, seed = 7)
  side <- gait_to_image(sim, "sagittal", rate = 30)
  front <- gait_to_image(sim, "frontal", rate = 30)
  centre <- function(x) mean(x$points[round(2.1 * x$rate) + 1, , "x"], na.rm = TRUE)
  plots <- list(
    plot_skeleton_3d(sim, time = 2.1) + ggplot2::labs(title = "Known 3D geometry") +
      ggplot2::theme(aspect.ratio = 1.15),
    plot_stick(side, time = 2.1) + ggplot2::labs(title = "Sagittal image", x = "Pixels") +
      ggplot2::coord_equal(xlim = centre(side) + c(-150, 150), ylim = c(-1060, -730)) +
      ggplot2::scale_x_continuous(n.breaks = 3) + .article_theme(),
    plot_stick(front, time = 2.1) + ggplot2::labs(title = "Frontal image", x = "Pixels") +
      ggplot2::coord_equal(xlim = centre(front) + c(-150, 150), ylim = c(-1060, -730)) +
      ggplot2::scale_x_continuous(n.breaks = 3) + .article_theme())
  patchwork::wrap_plots(plots, nrow = 1) + patchwork::plot_annotation(
    caption = "One simulated pose; orthographic projection at 30 Hz.\nAnatomical sides stay fixed. Depth is lost in each image.",
    theme = .article_theme())
}

.article_fidelity <- function() {
  ext <- function(f) system.file("extdata", f, package = "gaitR")
  trials <- list(C3D = gait_read(ext("walk_sim.c3d")),
                 TRC = gait_read(ext("walk_sim.trc")),
                 Nexus = gait_read(ext("walk_sim_nexus.csv")))
  d <- do.call(rbind, lapply(names(trials), function(n) {
    x <- trials[[n]]
    data.frame(time = gait_time(x), value = gait_point(x, "LHEE")[, gait_axes(x)$vertical], format = n)
  }))
  ggplot2::ggplot(d, ggplot2::aes(time, value, colour = format, linetype = format)) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::scale_colour_manual(values = c(C3D = "#A4583A", TRC = "#0072B2", Nexus = "#333333")) +
    ggplot2::labs(x = "Time (s)", y = "Left heel height (mm)", colour = "Format",
                  linetype = "Format", caption = "Same bundled simulation; each recording uses its own vertical axis.\nDifferences reflect file precision, not independent measurements.") +
    .article_theme()
}
