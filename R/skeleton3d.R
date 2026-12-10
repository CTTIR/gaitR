#' Three-dimensional skeleton of a trial
#'
#' Draws the reconstructed body at one or more instants in a perspective view:
#' segments between markers (or joint centres, when the trial has them), the
#' floor with force plates, shadows, the recent path of the feet and the
#' ground reaction force vectors from the centre of pressure. With several
#' instants the poses are drawn as a stroboscopic sequence, fading from light
#' (earliest) to full colour (latest).
#'
#' The skeleton is built from the point names: 'Plug-in Gait' markers (full
#' body or lower body), joint centres named `LHJC`, `LKJC`, `LAJC`, `LSJC`,
#' `LEJC`, `LWJC` (and right side), and pose estimation keypoints
#' (`hip_left`, `knee_left`, ...). Missing points are skipped.
#'
#' @param x A `gait_trial` in `"lab"` space.
#' @param time Time or times in seconds. Defaults to the middle of the trial.
#' @param azimuth Horizontal camera angle in degrees: 0 looks at the right side
#'   of the person, 90 from the front, -90 from behind.
#' @param elevation Vertical camera angle in degrees above the floor.
#' @param distance Camera distance from the centre of the scene in mm; smaller
#'   values give a stronger perspective.
#' @param follow Centre the scene on the person at each instant (`TRUE`) or on
#'   the whole sequence (`FALSE`). Defaults to `TRUE` for one instant.
#' @param floor Draw the floor grid and force plates.
#' @param forces Draw ground reaction force vectors (C3D trials with type 2
#'   force plates).
#' @param force_scale Length of the force vectors in mm per newton.
#' @param trail Length in seconds of the foot paths drawn on the floor (0 for
#'   none).
#' @param shadow Draw the shadow of the skeleton on the floor.
#' @param extent Length of the walkway drawn before and after the centre, in mm.
#' @param limits Optional fixed plot limits, a list with `x` and `y` (screen
#'   units); by default the view is fitted to the person. Used by
#'   [gait_animate()] to keep the frame steady.
#' @return A 'ggplot2' object.
#' @seealso [plot_stick()] for two-dimensional stick figures, [gait_animate()].
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' plot_skeleton_3d(tr, time = 1.2)
#' plot_skeleton_3d(tr, time = seq(1, 2, by = 0.1), azimuth = -20)
plot_skeleton_3d <- function(x, time = NULL, azimuth = -30, elevation = 12,
                             distance = 4000, follow = NULL, floor = TRUE, forces = TRUE,
                             force_scale = 0.8, trail = 0.6, shadow = TRUE, extent = 1800,
                             limits = NULL) {
  if (x$space != "lab") cli::cli_abort("{.fn plot_skeleton_3d} needs a {.val lab} space trial.")
  if (is.null(time)) time <- x$start_time + (gait_n_frames(x) - 1) / x$rate / 2
  frames <- pmin(pmax(.time_to_frame(x, time), 1L), gait_n_frames(x))
  follow <- follow %||% (length(frames) == 1L)
  bf <- .body_frame(x)
  sk <- .skeleton_points(x)
  if (!length(sk$segments)) cli::cli_abort("No skeleton could be built from the point names.")
  pel <- .pelvis_centre(x)
  centre_lab <- if (follow) pel[frames[length(frames)], ] else colMeans(pel[frames, , drop = FALSE], na.rm = TRUE)
  centre <- .to_body(matrix(centre_lab, nrow = 1), bf)[1, ]
  centre[3] <- 0
  cam <- .camera(azimuth, elevation, distance)
  proj <- function(m) .project(sweep(m, 2L, centre, "-"), cam)

  layers <- list()
  cols <- gait_colours()

  # floor grid and force plates
  if (floor) {
    gx <- seq(floor((centre[1] - extent) / 250) * 250, centre[1] + extent, by = 250)
    gy <- seq(-750, 750, by = 250) + round(centre[2] / 250) * 250
    lines <- rbind(
      data.frame(f1 = gx, l1 = min(gy), f2 = gx, l2 = max(gy)),
      data.frame(f1 = min(gx), l1 = gy, f2 = max(gx), l2 = gy))
    a <- proj(cbind(lines$f1, lines$l1, 0))
    b <- proj(cbind(lines$f2, lines$l2, 0))
    layers$grid <- data.frame(x = a[, 1], y = a[, 2], xend = b[, 1], yend = b[, 2])
    pls <- tryCatch(gait_forceplates(x), error = function(e) list())
    if (length(pls)) {
      poly <- do.call(rbind, lapply(pls, function(p) {
        cb <- .to_body(p$corners, bf)
        cb[, 3] <- 0
        pp <- proj(cb)
        k <- pmin(pmax(round((time[length(time)] - x$start_time) * x$analog_rate) + 1L, 1L),
                  length(p$fz))
        data.frame(plate = p$plate, x = pp[, 1], y = pp[, 2], loaded = p$fz[k] > 20)
      }))
      layers$plates <- poly
    }
  }

  # foot paths on the floor
  if (trail > 0) {
    tr_rows <- list()
    for (s in c("left", "right")) {
      nm <- gait_find_marker(x, "heel", s)
      if (is.na(nm)) next
      f_end <- frames[length(frames)]
      f_start <- if (length(frames) > 1L) frames[1] else max(1L, f_end - round(trail * x$rate))
      m <- .to_body(gait_point(x, nm)[f_start:f_end, , drop = FALSE], bf)
      m[, 3] <- 0
      pp <- proj(m)
      if (nrow(pp) < 2L) next
      tr_rows[[s]] <- data.frame(side = s, x = pp[, 1], y = pp[, 2],
                                 alpha = seq(0.05, 0.6, length.out = nrow(pp)))
    }
    if (length(tr_rows)) layers$trail <- do.call(rbind, tr_rows)
  }

  # skeleton (and shadow) for every instant; per pose the limbs of the far
  # side are drawn first, then trunk and head, then the near side
  seg_rows <- list()
  joint_rows <- list()
  poly_rows <- list()
  shadow_rows <- list()
  alphas <- if (length(frames) > 1L) seq(0.3, 1, length.out = length(frames)) else 1
  for (i in seq_along(frames)) {
    P <- .to_body(sk$points[frames[i], , , drop = TRUE], bf)
    rownames(P) <- dimnames(sk$points)[[2]]
    pr <- proj(P)
    rownames(pr) <- rownames(P)
    sd_depth <- vapply(c("left", "right"), function(sd) {
      mean(pr[sk$side[rownames(pr)] == sd, "depth"], na.rm = TRUE)
    }, numeric(1))
    far <- if (isTRUE(sd_depth[["left"]] < sd_depth[["right"]])) "left" else "right"
    layer_of <- function(side) ifelse(side == "centre", 2L, ifelse(side == far, 1L, 3L))
    seg <- sk$segments
    ok <- stats::complete.cases(P[seg$from, , drop = FALSE]) &
      stats::complete.cases(P[seg$to, , drop = FALSE])
    seg <- seg[ok, ]
    if (!nrow(seg)) next
    a <- pr[seg$from, , drop = FALSE]
    b <- pr[seg$to, , drop = FALSE]
    limb <- seg$side != "centre"
    seg_rows[[i]] <- data.frame(x = a[, 1], y = a[, 2], xend = b[, 1], yend = b[, 2],
                                width = ifelse(limb, 1.7, 1.1) * (a[, 4] + b[, 4]) / 2,
                                side = seg$side, layer = layer_of(seg$side),
                                alpha = alphas[i], pose = i)
    jn <- unique(c(seg$from, seg$to))
    jn <- jn[!jn %in% sk$hidden]
    joint_rows[[i]] <- data.frame(x = pr[jn, 1], y = pr[jn, 2], size = 0.9 * pr[jn, 4],
                                  side = sk$side[jn], layer = layer_of(sk$side[jn]),
                                  alpha = alphas[i], pose = i)
    for (pg in sk$polygons) {
      v <- pr[pg$vertices, , drop = FALSE]
      if (anyNA(v)) next
      poly_rows[[length(poly_rows) + 1L]] <- data.frame(
        id = paste(i, pg$name), x = v[, 1], y = v[, 2], side = pg$side,
        layer = layer_of(pg$side), alpha = alphas[i] * pg$alpha, pose = i, kind = "fill")
    }
    if (!is.null(sk$head) && all(stats::complete.cases(pr[sk$head, , drop = FALSE]))) {
      hc <- pr[sk$head, , drop = FALSE]
      r <- 85 * (hc[1, 4] - 0.6) / 0.9
      th <- seq(0, 2 * pi, length.out = 33)
      poly_rows[[length(poly_rows) + 1L]] <- data.frame(
        id = paste(i, "head"), x = hc[1, 1] + r * cos(th), y = hc[1, 2] + r * sin(th),
        side = "centre", layer = 2L, alpha = alphas[i], pose = i, kind = "head")
    }
    if (shadow) {
      Ps <- P
      Ps[, 3] <- 0
      sa <- proj(Ps[seg$from, , drop = FALSE])
      sb <- proj(Ps[seg$to, , drop = FALSE])
      shadow_rows[[i]] <- data.frame(x = sa[, 1], y = sa[, 2], xend = sb[, 1], yend = sb[, 2],
                                     alpha = 0.06 * alphas[i])
    }
  }
  segs <- do.call(rbind, seg_rows)
  joints <- do.call(rbind, joint_rows)
  polys <- do.call(rbind, poly_rows)
  if (is.null(segs)) cli::cli_abort("No complete segments at the requested time.")

  # ground reaction forces at the last instant
  arrows <- NULL
  if (forces && floor && length(time)) {
    pls <- tryCatch(gait_forceplates(x), error = function(e) list())
    k <- round((time[length(time)] - x$start_time) * x$analog_rate) + 1L
    rows <- lapply(pls, function(p) {
      if (is.null(p$cop) || k < 1L || k > nrow(p$cop) || !is.finite(p$cop[k, 1])) return(NULL)
      c0 <- .to_body(matrix(p$cop[k, ], nrow = 1), bf)
      c0[, 3] <- 0
      f <- .to_body(matrix(p$force[k, ], nrow = 1), bf, translate = FALSE)
      c1 <- c0 + f * force_scale
      a <- proj(c0)
      b <- proj(c1)
      data.frame(x = a[, 1], y = a[, 2], xend = b[, 1], yend = b[, 2])
    })
    arrows <- do.call(rbind, rows)
  }

  p <- ggplot2::ggplot()
  if (!is.null(layers$grid)) {
    p <- p + ggplot2::geom_segment(data = layers$grid,
                                   ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend,
                                                yend = .data$yend),
                                   colour = "#E3E1DD", linewidth = 0.3)
  }
  if (!is.null(layers$plates)) {
    p <- p + ggplot2::geom_polygon(data = layers$plates,
                                   ggplot2::aes(x = .data$x, y = .data$y, group = .data$plate,
                                                fill = .data$loaded),
                                   colour = "#BDB8B0", linewidth = 0.3, show.legend = FALSE)
  }
  if (!is.null(layers$trail)) {
    p <- p + ggplot2::geom_path(data = layers$trail,
                                ggplot2::aes(x = .data$x, y = .data$y, group = .data$side,
                                             colour = paste0(.data$side, "_light"),
                                             alpha = .data$alpha),
                                linewidth = 0.8, lineend = "round", show.legend = FALSE)
  }
  if (shadow && length(shadow_rows)) {
    sh <- do.call(rbind, shadow_rows)
    p <- p + ggplot2::geom_segment(data = sh,
                                   ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend,
                                                yend = .data$yend, alpha = .data$alpha),
                                   colour = "#000000", linewidth = 3, lineend = "round",
                                   show.legend = FALSE)
  }
  dark <- c(left = "#6B3522", right = "#00476F", centre = "#2B2B2B")
  for (ly in 1:3) {
    for (ps in sort(unique(segs$pose))) {
      pd <- if (is.null(polys)) NULL else polys[polys$layer == ly & polys$pose == ps, ]
      if (!is.null(pd) && nrow(pd)) {
        fills <- pd[pd$kind == "fill", ]
        heads <- pd[pd$kind == "head", ]
        if (nrow(fills)) {
          p <- p + ggplot2::geom_polygon(
            data = fills, ggplot2::aes(x = .data$x, y = .data$y, group = .data$id,
                                       fill = .data$side, alpha = .data$alpha),
            colour = NA, show.legend = FALSE)
        }
      }
      sd <- segs[segs$layer == ly & segs$pose == ps, ]
      if (nrow(sd)) {
        p <- p +
          ggplot2::geom_segment(data = sd, ggplot2::aes(
            x = .data$x, y = .data$y, xend = .data$xend, yend = .data$yend,
            colour = .data$side, alpha = .data$alpha, linewidth = .data$width + 0.9),
            lineend = "round", show.legend = FALSE) +
          ggplot2::geom_segment(data = sd, ggplot2::aes(
            x = .data$x, y = .data$y, xend = .data$xend, yend = .data$yend,
            colour = paste0(.data$side, "_light"), alpha = .data$alpha,
            linewidth = .data$width), lineend = "round", show.legend = FALSE)
      }
      if (!is.null(pd) && nrow(pd) && nrow(heads <- pd[pd$kind == "head", ])) {
        p <- p + ggplot2::geom_polygon(
          data = heads, ggplot2::aes(x = .data$x, y = .data$y, group = .data$id,
                                     alpha = .data$alpha),
          fill = "#F3EFE9", colour = "#2B2B2B", linewidth = 0.7, show.legend = FALSE)
      }
      jd <- joints[joints$layer == ly & joints$pose == ps, ]
      if (nrow(jd)) {
        p <- p + ggplot2::geom_point(data = jd, ggplot2::aes(
          x = .data$x, y = .data$y, colour = .data$side, alpha = .data$alpha,
          size = .data$size), shape = 21, fill = "white", stroke = 0.6, show.legend = FALSE)
      }
    }
  }
  if (!is.null(arrows) && nrow(arrows)) {
    p <- p + ggplot2::geom_segment(data = arrows,
                                   ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend,
                                                yend = .data$yend),
                                   colour = "#1F1F1F", linewidth = 1,
                                   arrow = grid::arrow(length = grid::unit(2.8, "mm"),
                                                       type = "closed"))
  }
  # frame the person (and the foot paths), not the whole floor
  bx <- c(segs$x, segs$xend, layers$trail$x, polys$x)
  by <- c(segs$y, segs$yend, polys$y, if (!is.null(arrows)) arrows$yend)
  floor_y <- if (!is.null(layers$grid)) min(c(layers$grid$y, layers$grid$yend)) else min(by)
  xr <- range(bx, na.rm = TRUE)
  yr <- range(c(by, segs$y), na.rm = TRUE)
  pad <- 0.18 * diff(yr)
  xlim <- limits$x %||% c(xr[1] - pad, xr[2] + pad)
  ylim <- limits$y %||% c(max(floor_y, yr[1] - pad), yr[2] + 0.06 * diff(yr))
  p + ggplot2::scale_colour_manual(values = c(dark, left_light = cols[["left"]],
                                              right_light = cols[["right"]],
                                              centre_light = "#6E6E6E")) +
    ggplot2::scale_fill_manual(values = c(`FALSE` = "#F1EFEB", `TRUE` = "#E6D3C9",
                                          left = cols[["left"]], right = cols[["right"]],
                                          centre = "#8A8580")) +
    ggplot2::scale_alpha_identity() +
    ggplot2::scale_linewidth_identity() +
    ggplot2::scale_size_identity() +
    ggplot2::coord_fixed(xlim = xlim, ylim = ylim, expand = FALSE, clip = "on") +
    ggplot2::theme_void() +
    ggplot2::theme(plot.margin = ggplot2::margin(4, 4, 4, 4))
}

#' Butterfly diagram of the ground reaction force
#'
#' Draws the ground reaction force vectors in the sagittal plane at regular
#' intervals from the centre of pressure (Pedotti 1977), one fan per foot
#' contact on a force plate. The shape summarises loading, braking and push-off
#' of each step.
#'
#' @param x A `gait_trial` read from a C3D file with type 2 force plates.
#' @param every Interval between vectors in seconds.
#' @param force_scale Length of the vectors in mm per newton.
#' @param min_force Vectors are drawn while the vertical force exceeds this
#'   value in newtons; near contact edges the centre of pressure is unreliable.
#' @return A 'ggplot2' object.
#' @references Pedotti A (1977). A study of motor coordination and neuromuscular
#'   activities in human locomotion. *Biological Cybernetics* 26:53-62.
#'   \doi{10.1007/BF00363992}
#' @export
#' @examples
#' plot_butterfly(vancriekinge_trials$healthy_1)
plot_butterfly <- function(x, every = 0.01, force_scale = 0.8, min_force = 50) {
  pls <- gait_forceplates(x)
  pls <- Filter(function(p) !is.null(p$cop), pls)
  if (!length(pls)) cli::cli_abort("No type 2 force plates with forces and moments found.")
  bf <- .body_frame(x)
  step <- max(1L, round(every * x$analog_rate))
  ev <- x$events[x$events$source == "forceplate", ]
  heel <- list(left = gait_find_marker(x, "heel", "left"),
               right = gait_find_marker(x, "heel", "right"))
  rows <- list()
  for (p in pls) {
    on <- which(is.finite(p$cop[, 1]))
    if (length(on) < 10L) next
    k <- on[seq(1L, length(on), by = step)]
    k <- k[p$force[k, , drop = FALSE] %*% bf$R[, 3] > min_force]
    if (length(k) < 3L) next
    c0 <- .to_body(p$cop[k, , drop = FALSE], bf)
    f <- .to_body(p$force[k, , drop = FALSE], bf, translate = FALSE)
    tm <- x$start_time + (k - 1) / x$analog_rate
    # one side per contact: the foot whose heel is closest to the centre of
    # pressure in most samples of the contact
    near <- vapply(seq_along(k), function(i) {
      fr <- min(max(1L, .time_to_frame(x, tm[i])), gait_n_frames(x))
      d <- vapply(c("left", "right"), function(s) {
        if (is.na(heel[[s]])) return(Inf)
        h <- .to_body(matrix(gait_point(x, heel[[s]])[fr, ], nrow = 1), bf)
        sum((h[1:2] - c0[i, 1:2])^2)
      }, numeric(1))
      names(which.min(d))
    }, character(1))
    contact <- cumsum(c(1L, diff(k) > step))
    side <- stats::ave(near, contact, FUN = function(v) names(sort(table(v), decreasing = TRUE))[1])
    rows[[length(rows) + 1L]] <- data.frame(plate = p$plate, x = c0[, 1] / 1000, y = 0,
                                            xend = (c0[, 1] + f[, 1] * force_scale) / 1000,
                                            yend = f[, 3] * force_scale / 1000, side = side)
  }
  d <- do.call(rbind, rows)
  if (is.null(d)) cli::cli_abort("No loaded force plates found.")
  off <- min(d$x)
  d$x <- d$x - off
  d$xend <- d$xend - off
  cols <- gait_colours()
  bar_x <- max(c(d$x, d$xend)) + 0.08
  bar <- data.frame(x = bar_x, y = 0, xend = bar_x, yend = 500 * force_scale / 1000)
  ggplot2::ggplot(d, ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend,
                                  yend = .data$yend, colour = .data$side)) +
    ggplot2::geom_hline(yintercept = 0, colour = "#BDB8B0", linewidth = 0.4) +
    ggplot2::geom_segment(linewidth = 0.3, alpha = 0.9) +
    ggplot2::geom_segment(data = bar, colour = "#4A4A4A", linewidth = 0.8) +
    ggplot2::annotate("text", x = bar_x + 0.02, y = bar$yend / 2, label = "500 N",
                      hjust = 0, size = 3, colour = "#4A4A4A") +
    ggplot2::scale_colour_manual(values = c(left = cols[["left"]], right = cols[["right"]]),
                                 labels = c(left = "Left", right = "Right"), name = NULL) +
    ggplot2::coord_fixed(clip = "off") +
    ggplot2::labs(x = "Progression (m)", y = NULL) +
    theme_gait() +
    ggplot2::theme(axis.text.y = ggplot2::element_blank(),
                   panel.grid.major.y = ggplot2::element_blank(),
                   panel.grid.minor.x = ggplot2::element_blank())
}

#' Animate a trial
#'
#' Writes an animated GIF of the three-dimensional skeleton
#' ([plot_skeleton_3d()]) next to joint angle curves and the vertical ground
#' reaction force, with a cursor that follows the animation. Needs the
#' suggested packages 'gifski' and 'patchwork'.
#'
#' @param x A `gait_trial` in `"lab"` space.
#' @param file Output file (`.gif`).
#' @param from,to Time window in seconds (default: the whole trial).
#' @param fps Frames per second of the animation.
#' @param speed Playback speed relative to real time.
#' @param variables Two angle variables for the curve panel (left and right);
#'   `NULL` to show only the skeleton.
#' @param width,height Size in pixels.
#' @param ... Passed to [plot_skeleton_3d()].
#' @return `file`, invisibly.
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("gifski", quietly = TRUE) &&
#'     requireNamespace("patchwork", quietly = TRUE)) {
#'   f <- tempfile(fileext = ".gif")
#'   gait_animate(gait_simulate(n_strides = 2), f, fps = 10)
#' }
#' }
gait_animate <- function(x, file, from = NULL, to = NULL, fps = 20, speed = 0.5,
                         variables = c("LKneeAngles", "RKneeAngles"),
                         width = 960, height = 480, ...) {
  rlang::check_installed("gifski", reason = "to write animated GIF files.")
  t_all <- gait_time(x)
  from <- from %||% t_all[1]
  to <- to %||% t_all[length(t_all)]
  times <- seq(from, to, by = speed / fps)
  variables <- intersect(variables %||% character(0), gait_point_names(x))
  with_curves <- length(variables) > 0L
  if (with_curves) rlang::check_installed("patchwork", reason = "to combine the panels.")
  curve <- NULL
  if (with_curves) {
    keep <- t_all >= from & t_all <= to
    curve <- do.call(rbind, lapply(variables, function(v) {
      data.frame(time = t_all[keep], value = gait_point(x, v)[keep, 1],
                 side = if (.variable_side(v) %in% "right") "right" else "left")
    }))
    grf <- tryCatch({
      pls <- gait_forceplates(x)
      if (length(pls)) {
        ta <- x$start_time + (seq_along(pls[[1]]$fz) - 1) / x$analog_rate
        fz <- Reduce(`+`, lapply(pls, `[[`, "fz"))
        k <- ta >= from & ta <= to
        data.frame(time = ta[k], value = fz[k])
      } else NULL
    }, error = function(e) NULL)
  }
  dir <- tempfile("gaitR-anim")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  cols <- gait_colours()
  pngs <- character(length(times))
  # one view for all frames: the union of the fitted views
  lims <- lapply(times[unique(round(seq(1, length(times), length.out = 12)))], function(t) {
    pl <- plot_skeleton_3d(x, time = t, ...)
    pl$coordinates$limits
  })
  w <- max(vapply(lims, function(l) diff(l$x), 0))
  lo <- min(vapply(lims, function(l) l$y[1], 0))
  hi <- max(vapply(lims, function(l) l$y[2], 0))
  cx <- stats::median(vapply(lims, function(l) mean(l$x), 0))
  view <- list(x = cx + c(-0.5, 0.5) * w * 1.05, y = c(lo, hi))
  for (i in seq_along(times)) {
    sk <- plot_skeleton_3d(x, time = times[i], limits = view, ...)
    p <- sk
    if (with_curves) {
      cur <- ggplot2::ggplot(curve, ggplot2::aes(x = .data$time, y = .data$value,
                                                 colour = .data$side)) +
        ggplot2::geom_vline(xintercept = times[i], colour = "#9E9E9E", linewidth = 0.4) +
        ggplot2::geom_line(linewidth = 0.8) +
        ggplot2::scale_colour_manual(values = c(left = cols[["left"]], right = cols[["right"]]),
                                     labels = c(left = "Left", right = "Right"), name = NULL) +
        ggplot2::labs(x = NULL, y = paste(.panel_label(sub("^[LR]", "", variables[1]), "x"),
                                          "(\u00b0)")) +
        theme_gait(base_size = 10) +
        ggplot2::theme(legend.position = "top", axis.title.y = ggplot2::element_text(size = 8.5))
      if (!is.null(grf)) {
        g <- ggplot2::ggplot(grf, ggplot2::aes(x = .data$time, y = .data$value)) +
          ggplot2::geom_vline(xintercept = times[i], colour = "#9E9E9E", linewidth = 0.4) +
          ggplot2::geom_line(colour = "#4A4A4A", linewidth = 0.6) +
          ggplot2::labs(x = "Time (s)", y = "Vertical force,\nall plates (N)") +
          theme_gait(base_size = 10) +
          ggplot2::theme(axis.title.y = ggplot2::element_text(size = 8.5))
        side_panel <- patchwork::wrap_plots(cur, g, ncol = 1)
      } else {
        side_panel <- cur + ggplot2::labs(x = "Time (s)")
      }
      p <- patchwork::wrap_plots(sk, side_panel, widths = c(1.25, 1))
    }
    pngs[i] <- file.path(dir, sprintf("f%04d.png", i))
    ggplot2::ggsave(pngs[i], p, width = width / 100, height = height / 100, dpi = 100,
                    bg = "white")
  }
  gifski::gifski(pngs, gif_file = file, width = width, height = height, delay = 1 / fps,
                 progress = FALSE)
  invisible(file)
}

# ---- helpers ---------------------------------------------------------------------

# Body-fixed laboratory frame: forward along the walking direction, left, up.
.body_frame <- function(x) {
  ax <- gait_axes(x)
  pel <- .pelvis_centre(x)
  ok <- which(stats::complete.cases(pel))
  dirn <- if (length(ok) > 1L) sign(pel[ok[length(ok)], ax$progression] - pel[ok[1], ax$progression]) else 1
  if (!is.finite(dirn) || dirn == 0) dirn <- 1
  axes <- c("x", "y", "z")
  f <- as.numeric(axes == ax$progression) * dirn
  u <- as.numeric(axes == ax$vertical) * ax$vertical_sign
  l <- c(u[2] * f[3] - u[3] * f[2], u[3] * f[1] - u[1] * f[3], u[1] * f[2] - u[2] * f[1])
  # floor level: the lowest heel or toe position in the trial
  feet <- unlist(lapply(c("heel", "toe"), function(r) lapply(c("left", "right"), function(s) {
    nm <- gait_find_marker(x, r, s)
    if (is.na(nm)) NULL else gait_point(x, nm)[, ax$vertical] * ax$vertical_sign
  })))
  floor <- if (length(feet)) stats::quantile(feet, 0.01, na.rm = TRUE) - 15 else 0
  list(R = cbind(f, l, u), floor = unname(floor))
}

.to_body <- function(m, bf, translate = TRUE) {
  m <- matrix(m, ncol = 3)
  out <- m %*% bf$R
  if (translate) out[, 3] <- out[, 3] - bf$floor
  colnames(out) <- c("f", "l", "u")
  out
}

.camera <- function(azimuth, elevation, distance) {
  list(a = azimuth * pi / 180, e = elevation * pi / 180, d = distance)
}

# Perspective projection; returns screen x, screen y, depth (towards the
# camera) and a size factor.
.project <- function(m, cam) {
  f <- m[, 1]
  l <- m[, 2]
  u <- m[, 3]
  f2 <- f * cos(cam$a) + l * sin(cam$a)
  l2 <- -f * sin(cam$a) + l * cos(cam$a)
  sy <- u * cos(cam$e) + l2 * sin(cam$e)
  depth <- -l2 * cos(cam$e) + u * sin(cam$e)
  s <- cam$d / (cam$d - depth)
  cbind(x = f2 * s, y = sy * s, depth = depth, scale = 0.6 + 0.9 * s)
}

# Points and segments of the skeleton, with virtual points (midpoints) added.
.skeleton_points <- function(x) {
  nm <- gait_point_names(x)
  has <- function(p) p %in% nm
  first <- function(...) {
    c <- c(...)
    c[has(c)][1]
  }
  pts <- x$points
  virt <- list()
  mid <- function(name, parts) {
    parts <- parts[has(parts)]
    if (length(parts) < 2L) return(NULL)
    virt[[name]] <<- Reduce(`+`, lapply(parts, function(p) gait_point(x, p))) / length(parts)
    name
  }
  segs <- list()
  add <- function(a, b, side) {
    if (length(a) && length(b) && !is.na(a) && !is.na(b)) {
      segs[[length(segs) + 1L]] <<- data.frame(from = a, to = b, side = side)
    }
  }
  hidden <- character(0)
  for (s in c("L", "R")) {
    side <- if (s == "L") "left" else "right"
    kp <- if (s == "L") "_left" else "_right"
    hip <- first(paste0(s, "HJC"), paste0(s, "FEP"), paste0("hip", kp))
    knee <- first(paste0(s, "KJC"), paste0(s, "FEO"), paste0(s, "KNE"), paste0("knee", kp))
    ankle <- first(paste0(s, "AJC"), paste0(s, "TIO"), paste0(s, "ANK"), paste0("ankle", kp))
    heel <- first(paste0(s, "HEE"), paste0("heel", kp))
    toe <- first(paste0(s, "TOE"), paste0("foot_index", kp), paste0("big_toe", kp))
    asis <- first(paste0(s, "ASI"))
    if (is.na(hip)) hip <- asis
    add(hip, knee, side)
    add(knee, ankle, side)
    add(ankle, heel, side)
    add(heel, toe, side)
    add(ankle, toe, side)
    if (!is.na(asis) && !identical(asis, hip)) {
      add(asis, hip, side)
      hidden <- c(hidden, hip)
    }
    sho <- first(paste0(s, "SJC"), paste0(s, "SHO"), paste0("shoulder", kp))
    elb <- first(paste0(s, "EJC"), paste0(s, "ELB"), paste0("elbow", kp))
    wri <- first(paste0(s, "WJC"), mid(paste0(s, "WR_mid"), c(paste0(s, "WRA"), paste0(s, "WRB"))),
                 paste0("wrist", kp))
    fin <- first(paste0(s, "FIN"))
    add(sho, elb, side)
    add(elb, wri, side)
    add(wri, fin, side)
  }
  # pelvis and trunk
  back <- first("SACR", mid("PSI_mid", c("LPSI", "RPSI")))
  add("LASI", "RASI", "centre")
  if (has("LPSI") && has("RPSI")) {
    add("LPSI", "RPSI", "centre")
    add("LASI", "LPSI", "centre")
    add("RASI", "RPSI", "centre")
  } else if (!is.na(back)) {
    add("LASI", back, "centre")
    add("RASI", back, "centre")
  }
  if (has("LHJC") && has("RHJC")) add("LHJC", "RHJC", "centre")
  neck <- first("C7")
  chest <- first("CLAV")
  add(chest, neck, "centre")
  # without shoulder markers, a spine line keeps trunk and pelvis together
  if (is.na(first("LSHO", "shoulder_left"))) {
    add(back, first("T10"), "centre")
    add(first("T10"), neck, "centre")
  }
  for (s in c("L", "R")) {
    sho <- first(paste0(s, "SHO"))
    add(neck, sho, "centre")
    add(chest, sho, "centre")
  }
  if (has("hip_left") && has("hip_right")) add("hip_left", "hip_right", "centre")
  if (has("shoulder_left") && has("shoulder_right")) add("shoulder_left", "shoulder_right", "centre")
  # head: a sphere around the head markers (or nose keypoint), joined to the neck
  head <- NULL
  hd <- c("LFHD", "RFHD", "RBHD", "LBHD")
  if (all(has(hd))) {
    head <- mid("HEAD_c", hd)
    add(head, neck, "centre")
  } else if (has("nose")) {
    head <- "nose"
    neck_kp <- mid("NECK_kp", c("shoulder_left", "shoulder_right"))
    add(head, neck_kp, "centre")
  }
  # filled shapes: trunk (shoulders and hips) and feet
  polygons <- list()
  sh <- c(first("LSHO", "shoulder_left"), first("RSHO", "shoulder_right"))
  hp <- c(first("RASI", "hip_right"), first("LASI", "hip_left"))
  if (!anyNA(c(sh, hp))) {
    polygons$trunk <- list(name = "trunk", vertices = c(sh, hp), side = "centre", alpha = 0.35)
  }
  for (s in c("L", "R")) {
    kp <- if (s == "L") "_left" else "_right"
    fv <- c(first(paste0(s, "HEE"), paste0("heel", kp)),
            first(paste0(s, "ANK"), paste0(s, "AJC"), paste0("ankle", kp)),
            first(paste0(s, "TOE"), paste0("foot_index", kp)))
    if (!anyNA(fv)) {
      polygons[[paste0("foot", s)]] <- list(name = paste0("foot", s), vertices = fv,
                                            side = if (s == "L") "left" else "right",
                                            alpha = 0.45)
    }
  }
  segs <- if (length(segs)) unique(do.call(rbind, segs)) else
    data.frame(from = character(0), to = character(0), side = character(0))
  needed <- unique(c(segs$from, segs$to, unlist(lapply(polygons, `[[`, "vertices")), head))
  real <- intersect(needed, nm)
  arr <- pts[, real, , drop = FALSE]
  if (length(virt)) {
    v <- simplify2array(virt)
    v <- aperm(v, c(1L, 3L, 2L))
    dimnames(v) <- list(NULL, names(virt), c("x", "y", "z"))
    arr <- .abind2(arr, v[, intersect(names(virt), needed), , drop = FALSE])
  }
  side <- stats::setNames(rep("centre", dim(arr)[2]), dimnames(arr)[[2]])
  for (n in names(side)) {
    s <- .variable_side(n)
    if (!is.na(s)) side[[n]] <- s
  }
  hidden <- c(hidden, names(virt), head)
  list(points = arr, segments = segs, side = side, hidden = hidden, polygons = polygons,
       head = head)
}

.abind2 <- function(a, b) {
  out <- array(NA_real_, dim = c(dim(a)[1], dim(a)[2] + dim(b)[2], 3L),
               dimnames = list(NULL, c(dimnames(a)[[2]], dimnames(b)[[2]]), c("x", "y", "z")))
  out[, seq_len(dim(a)[2]), ] <- a
  if (dim(b)[2]) out[, dim(a)[2] + seq_len(dim(b)[2]), ] <- b
  out
}
