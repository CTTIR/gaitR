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
#' Documented Kuopio rigid marker clusters are shown as connections between
#' their measured points, without estimating anatomical hip or joint centres.
#' A complete `Pelvis1`--`Pelvis4` cluster can centre the scene and determine
#' progression; that centroid is a tracking proxy, not an anatomical landmark.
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
  bf <- .body_frame(x)
  sk <- .skeleton_points(x)
  if (!nrow(sk$segments)) cli::cli_abort("No skeleton could be built from the point names.")
  if (is.null(time)) {
    # the most complete frame, nearest to the middle of the trial
    n_ok <- rowSums(is.finite(sk$points[, , 1, drop = FALSE]))
    mid <- (gait_n_frames(x) + 1) / 2
    best <- which(n_ok == max(n_ok))
    time <- x$start_time + (best[which.min(abs(best - mid))] - 1) / x$rate
  }
  frames <- pmin(pmax(.time_to_frame(x, time), 1L), gait_n_frames(x))
  follow <- follow %||% (length(frames) == 1L)
  pel <- .scene_centre(x)
  centre_lab <- if (follow) .nearest_finite(pel, frames[length(frames)]) else
    colMeans(pel[frames, , drop = FALSE], na.rm = TRUE)
  if (!all(is.finite(centre_lab))) centre_lab <- colMeans(pel, na.rm = TRUE)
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
    ggplot2::scale_continuous_identity(aesthetics = "linewidth") +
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
      if (all(!is.finite(d))) NA_character_ else names(which.min(d))
    }, character(1))
    contact <- cumsum(c(1L, diff(k) > step))
    side <- stats::ave(near, contact, FUN = function(v) {
      tb <- table(v)
      if (length(tb)) names(sort(tb, decreasing = TRUE))[1] else NA_character_
    })
    side[is.na(side)] <- "unknown"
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
    ggplot2::scale_colour_manual(values = c(left = cols[["left"]], right = cols[["right"]],
                                            unknown = "#9E9E9E"),
                                 labels = c(left = "Left", right = "Right",
                                            unknown = "Side unknown"), name = NULL) +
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
#' ([plot_skeleton_3d()]), from one or several synchronised camera views, with
#' joint angle curves and the vertical ground reaction force and a cursor that
#' follows the animation. Needs the
#' suggested packages 'gifski' and 'patchwork'.
#'
#' @param x A `gait_trial` in `"lab"` space.
#' @param file Output file (`.gif`).
#' @param from,to Time window in seconds (default: the whole trial).
#' @param fps Frames per second of the animation.
#' @param speed Playback speed relative to real time.
#' @param variables Two angle variables for the curve panel (left and right);
#'   `NULL` to show only the skeleton.
#' @param views Camera views: `NULL` for one oblique view, `"standard"` for
#'   three synchronised views side by side (oblique, side, front), or a named
#'   list of `c(azimuth, elevation)` pairs in degrees (see
#'   [plot_skeleton_3d()]); the names become the panel titles.
#' @param width,height Size in pixels; by default 960 x 480 for one view and
#'   300 pixels per view for several.
#' @param ... Passed to [plot_skeleton_3d()] (not `azimuth` or `elevation`,
#'   which come from `views`).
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
                         variables = c("LKneeAngles", "RKneeAngles"), views = NULL,
                         width = NULL, height = NULL, ...) {
  rlang::check_installed("gifski", reason = "to write animated GIF files.")
  t_all <- gait_time(x)
  from <- from %||% t_all[1]
  to <- to %||% t_all[length(t_all)]
  times <- seq(from, to, by = speed / fps)
  variables <- intersect(variables %||% character(0), gait_point_names(x))
  with_curves <- length(variables) > 0L
  views <- .animation_views(views)
  multi <- length(views) > 1L
  if (with_curves || multi) rlang::check_installed("patchwork", reason = "to combine the panels.")
  width <- width %||% if (multi) 300 * length(views) else 960
  height <- height %||% if (multi && with_curves) 560 else if (multi) 380 else 480
  curve <- grf <- NULL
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
  # one steady frame per view: the union of the fitted views over the window
  sample_t <- times[unique(round(seq(1, length(times), length.out = 12)))]
  lims <- lapply(views, function(v) {
    l <- lapply(sample_t, function(t) {
      plot_skeleton_3d(x, time = t, azimuth = v$azimuth, elevation = v$elevation,
                       ...)$coordinates$limits
    })
    w <- max(vapply(l, function(z) diff(z$x), 0))
    cx <- stats::median(vapply(l, function(z) mean(z$x), 0))
    list(x = cx + c(-0.5, 0.5) * w * 1.05,
         y = c(min(vapply(l, function(z) z$y[1], 0)), max(vapply(l, function(z) z$y[2], 0))))
  })
  # Equal screen extents keep every camera tile the same size and scale.
  # Per-view centres differ, but a frontal view must not become a narrow tile.
  if (multi) {
    span <- max(vapply(lims, function(l) diff(l$x), numeric(1)))
    yrange <- range(unlist(lapply(lims, `[[`, "y")))
    lims <- lapply(lims, function(l) list(
      x = mean(l$x) + c(-0.5, 0.5) * span, y = yrange))
  }
  pngs <- character(length(times))
  for (i in seq_along(times)) {
    sks <- lapply(seq_along(views), function(j) {
      p <- plot_skeleton_3d(x, time = times[i], azimuth = views[[j]]$azimuth,
                            elevation = views[[j]]$elevation, limits = lims[[j]], ...)
      if (multi) {
        p <- p + ggplot2::ggtitle(views[[j]]$title) +
          ggplot2::theme(plot.title = ggplot2::element_text(hjust = 0.5, size = 11,
                                                            colour = "#4A4A4A"))
      }
      p
    })
    p <- if (multi) patchwork::wrap_plots(sks, nrow = 1) else sks[[1]]
    if (with_curves) {
      cur <- ggplot2::ggplot(curve, ggplot2::aes(x = .data$time, y = .data$value,
                                                 colour = .data$side)) +
        ggplot2::geom_vline(xintercept = times[i], colour = "#9E9E9E", linewidth = 0.4) +
        ggplot2::geom_line(linewidth = 0.8) +
        ggplot2::scale_colour_manual(values = c(left = cols[["left"]], right = cols[["right"]]),
                                     labels = c(left = "Left", right = "Right"), name = NULL) +
        ggplot2::labs(x = if (multi) "Time (s)" else NULL,
                      y = paste(.panel_label(sub("^[LR]", "", variables[1]), "x"), "(\u00b0)")) +
        theme_gait(base_size = 10) +
        ggplot2::theme(legend.position = "top", axis.title.y = ggplot2::element_text(size = 8.5))
      g <- NULL
      if (!is.null(grf)) {
        g <- ggplot2::ggplot(grf, ggplot2::aes(x = .data$time, y = .data$value)) +
          ggplot2::geom_vline(xintercept = times[i], colour = "#9E9E9E", linewidth = 0.4) +
          ggplot2::geom_line(colour = "#4A4A4A", linewidth = 0.6) +
          ggplot2::labs(x = "Time (s)", y = "Vertical force,\nall plates (N)") +
          theme_gait(base_size = 10) +
          ggplot2::theme(axis.title.y = ggplot2::element_text(size = 8.5))
        if (multi) g <- g + ggplot2::theme(plot.margin = ggplot2::margin(26, 5.5, 5.5, 5.5))
      }
      if (multi) {
        strip <- if (is.null(g)) cur else patchwork::wrap_plots(cur, g, nrow = 1)
        p <- patchwork::wrap_plots(p, strip, ncol = 1, heights = c(2.1, 1))
      } else {
        side_panel <- if (is.null(g)) cur + ggplot2::labs(x = "Time (s)") else
          patchwork::wrap_plots(cur, g, ncol = 1)
        p <- patchwork::wrap_plots(p, side_panel, widths = c(1.25, 1))
      }
    }
    pngs[i] <- file.path(dir, sprintf("f%04d.png", i))
    ggplot2::ggsave(pngs[i], p, width = width / 100, height = height / 100, dpi = 100,
                    bg = "white")
  }
  gifski::gifski(pngs, gif_file = file, width = width, height = height, delay = 1 / fps,
                 progress = FALSE)
  invisible(file)
}

# Camera views for gait_animate(): NULL (one oblique view), a named list of
# c(azimuth, elevation) pairs, or "standard" (oblique, side, front).
.animation_views <- function(views) {
  if (is.null(views)) return(list(list(azimuth = -30, elevation = 12, title = "")))
  if (identical(views, "standard")) {
    views <- list(Oblique = c(-30, 12), Side = c(0, 4), Front = c(90, 6))
  }
  if (!is.list(views) || is.null(names(views)) || any(names(views) == "")) {
    cli::cli_abort("{.arg views} must be {.val standard} or a named list of c(azimuth, elevation).")
  }
  lapply(names(views), function(n) {
    v <- as.numeric(views[[n]])
    list(azimuth = v[1], elevation = if (length(v) > 1L) v[2] else 12, title = n)
  })
}

# ---- helpers ---------------------------------------------------------------------

# Body-fixed laboratory frame: forward along the walking direction, left, up.
# Centre of the body per frame: the pelvis, or the mean of all markers when no
# pelvis markers exist.
.scene_centre <- function(x) {
  pel <- tryCatch(.pelvis_centre(x), error = function(e) NULL)
  if (!is.null(pel) && any(rowSums(is.finite(pel)) == 3L)) return(pel)
  mk <- x$point_info$type %in% c("marker", "keypoint")
  if (!any(mk)) cli::cli_abort("No marker or keypoint positions to draw.")
  m <- apply(x$points[, mk, , drop = FALSE], c(1L, 3L), mean, na.rm = TRUE)
  m[!is.finite(m)] <- NA_real_
  if (!any(rowSums(is.finite(m)) == 3L))
    cli::cli_abort("No finite marker or keypoint positions to draw.")
  m
}

.nearest_finite <- function(m, i) {
  ok <- which(stats::complete.cases(m))
  if (!length(ok)) return(rep(NA_real_, ncol(m)))
  m[ok[which.min(abs(ok - i))], ]
}

.body_frame <- function(x) {
  pel <- .scene_centre(x)
  ax <- tryCatch(gait_axes(x), error = function(e) .axes_from_points(x))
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
  feet <- feet[is.finite(feet)]
  floor <- if (length(feet)) stats::quantile(feet, 0.01) - 15 else 0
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
  has <- function(p) !is.na(p) & p %in% nm
  first <- function(...) {
    c <- c(...)
    c <- c[!is.na(c)]
    c <- c[has(c) | c %in% names(virt)]
    if (length(c)) c[1] else NA_character_
  }
  role <- function(r, side) gait_find_marker(x, r, side)
  pts <- x$points
  virt <- list()
  mid <- function(name, parts) {
    parts <- parts[has(parts)]
    if (length(parts) < 2L) return(NA_character_)
    virt[[name]] <<- Reduce(`+`, lapply(parts, function(p) gait_point(x, p))) / length(parts)
    name
  }
  segs <- list()
  side_of <- character(0)
  add <- function(a, b, side) {
    if (length(a) && length(b) && !is.na(a) && !is.na(b) && a != b) {
      segs[[length(segs) + 1L]] <<- data.frame(from = a, to = b, side = side)
      for (p in c(a, b)) {
        if (!p %in% names(side_of) || side != "centre") side_of[p] <<- side
      }
    }
  }
  hidden <- character(0)
  # Measured rigid clusters from the documented Kuopio marker set. Connect
  # only points within each cluster; do not infer a hip joint or bone axis.
  clusters <- list(Pelvis = "centre", LFemur = "left", RFemur = "right",
                   LTibia = "left", RTibia = "right")
  for (prefix in if (.has_kuopio_cluster(x)) names(clusters) else character(0)) {
    cn <- paste0(prefix, seq_len(4L))
    cn <- cn[has(cn)]
    if (length(cn) < 2L) next
    pairs <- utils::combn(cn, 2L)
    for (j in seq_len(ncol(pairs))) add(pairs[1L, j], pairs[2L, j], clusters[[prefix]])
  }
  P <- list()
  for (sd in c("left", "right")) {
    s <- if (sd == "left") "L" else "R"
    j <- list()
    # joint centres of the model first, markers otherwise
    j$asis <- role("asis", sd)
    j$psis <- role("psis", sd)
    j$hip <- first(paste0(s, "HJC"), paste0(s, "FEP"), role("hip", sd))
    j$knee <- first(paste0(s, "KJC"), paste0(s, "FEO"), role("knee", sd))
    j$ankle <- first(paste0(s, "AJC"), paste0(s, "TIO"), role("ankle", sd))
    j$heel <- role("heel", sd)
    j$toe <- role("toe", sd)
    j$shoulder <- first(paste0(s, "SJC"), role("shoulder", sd))
    j$elbow <- first(paste0(s, "EJC"), role("elbow", sd))
    j$wrist <- first(paste0(s, "WJC"), role("wrist", sd),
                     mid(paste0(s, "WR_mid"), c(paste0(s, "WRA"), paste0(s, "WRB"))),
                     mid(paste0(s, "WR_mid"), c(paste0(s, "_RSP"), paste0(s, "_UHE"))))
    j$hand <- role("hand", sd)
    hip <- if (is.na(j$hip)) j$asis else j$hip
    add(hip, j$knee, sd)
    add(j$knee, j$ankle, sd)
    add(j$ankle, j$heel, sd)
    add(j$heel, j$toe, sd)
    add(j$ankle, j$toe, sd)
    if (!is.na(j$asis) && !identical(j$asis, hip)) {
      add(j$asis, hip, sd)
      hidden <- c(hidden, hip)
    }
    add(j$shoulder, j$elbow, sd)
    add(j$elbow, j$wrist, sd)
    add(j$wrist, j$hand, sd)
    P[[sd]] <- j
  }
  L <- P$left
  R <- P$right
  # pelvis and trunk
  central <- function(cands) first(cands)
  sacr <- central(c("SACR", "SACRUM", "S1"))
  back <- first(sacr, mid("PSI_mid", c(L$psis, R$psis)))
  add(L$asis, R$asis, "centre")
  if (has(L$psis) && has(R$psis)) {
    add(L$psis, R$psis, "centre")
    add(L$asis, L$psis, "centre")
    add(R$asis, R$psis, "centre")
  } else if (!is.na(back)) {
    add(L$asis, back, "centre")
    add(R$asis, back, "centre")
  }
  if (has(L$hip) && has(R$hip) && is.na(L$asis)) add(L$hip, R$hip, "centre")
  neck <- central(c("C7", "CV7", "C_7"))
  t10 <- central(c("T10", "TV10"))
  chest <- central(c("CLAV", "SJN", "IJ", "STER"))
  add(chest, neck, "centre")
  if (is.na(L$shoulder) && is.na(R$shoulder)) {
    add(back, t10, "centre")
    add(t10, neck, "centre")
  }
  for (j in list(L, R)) {
    sho <- if (!is.na(neck) || !is.na(chest)) j$shoulder else NA
    add(neck, sho, "centre")
    add(chest, sho, "centre")
  }
  if (is.na(neck) && is.na(chest)) add(L$shoulder, R$shoulder, "centre")
  # head: a sphere around the head markers (or nose keypoint), joined to the neck
  head <- NA_character_
  hd <- c("LFHD", "RFHD", "RBHD", "LBHD")
  neck_pt <- if (!is.na(neck)) neck else mid("NECK_mid", c(L$shoulder, R$shoulder))
  if (all(has(hd))) {
    head <- mid("HEAD_c", hd)
  } else if (has("nose")) {
    head <- "nose"
  }
  add(head, neck_pt, "centre")
  # filled shapes: trunk (shoulders and pelvis) and feet
  polygons <- list()
  lo_l <- if (is.na(L$asis)) L$hip else L$asis
  lo_r <- if (is.na(R$asis)) R$hip else R$asis
  tv <- c(L$shoulder, R$shoulder, lo_r, lo_l)
  if (!anyNA(tv)) {
    polygons$trunk <- list(name = "trunk", vertices = tv, side = "centre", alpha = 0.35)
  }
  for (sd in c("left", "right")) {
    j <- P[[sd]]
    fv <- c(j$heel, j$ankle, j$toe)
    if (!anyNA(fv)) {
      polygons[[paste0("foot_", sd)]] <- list(name = paste0("foot_", sd), vertices = fv,
                                              side = sd, alpha = 0.45)
    }
  }
  segs <- if (length(segs)) unique(do.call(rbind, segs)) else
    data.frame(from = character(0), to = character(0), side = character(0))
  head <- if (is.na(head)) NULL else head
  needed <- unique(c(segs$from, segs$to, unlist(lapply(polygons, `[[`, "vertices")), head))
  real <- intersect(needed, nm)
  arr <- pts[, real, , drop = FALSE]
  vn <- intersect(names(virt), needed)
  if (length(vn)) {
    v <- simplify2array(virt[vn])
    if (length(dim(v)) == 2L) v <- array(v, c(dim(v), 1L))
    v <- aperm(v, c(1L, 3L, 2L))
    dimnames(v) <- list(NULL, vn, c("x", "y", "z"))
    arr <- .abind2(arr, v)
  }
  side <- stats::setNames(rep("centre", dim(arr)[2]), dimnames(arr)[[2]])
  known <- intersect(names(side_of), names(side))
  side[known] <- side_of[known]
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

# Axes for drawing when gait_axes() cannot find a pelvis: vertical from the
# trial (default z up), progression along the larger horizontal movement of
# the marker centroid.
.axes_from_points <- function(x) {
  v <- x$vertical
  if (is.null(v) || is.na(v) || !v %in% c("x", "y", "z")) v <- "z"
  cen <- .scene_centre(x)
  colnames(cen) <- c("x", "y", "z")
  h <- setdiff(c("x", "y", "z"), v)
  rng <- vapply(h, function(a) diff(range(cen[, a], na.rm = TRUE)), numeric(1))
  rng[!is.finite(rng)] <- 0
  list(vertical = v, vertical_sign = 1, progression = h[which.max(rng)],
       lateral = h[which.min(rng)], treadmill = FALSE)
}
