#' Simulate a gait trial with known ground truth
#'
#' Generates marker trajectories of a lower-body 'Plug-in Gait' style marker
#' set and sagittal joint angles for steady walking with known gait events,
#' speed, cadence, stride length and step width. Several passes with standing
#' and turning between them can be simulated, as in laboratory recordings
#' where participants walk back and forth. The simulation is kinematically
#' simple but has the timing structure of normal gait, which makes it useful
#' for testing processing chains and for examples without participant data.
#'
#' The ground truth is stored in `x$truth` (`events` and `parameters`) and is
#' not used by any processing function.
#'
#' @param n_strides Strides per pass and side.
#' @param speed Walking speed in m/s.
#' @param cadence Cadence in steps/min.
#' @param rate Sampling rate in Hz.
#' @param stance Stance phase as fraction of the cycle.
#' @param step_width Step width in m.
#' @param passes Number of walking passes (alternating direction).
#' @param asymmetry Relative lengthening of right stance (0 = symmetric), for
#'   testing symmetry measures.
#' @param noise Standard deviation of white measurement noise in mm.
#' @param seed Optional random seed for the noise.
#' @return A `gait_trial` in `"lab"` space (x = progression, z = vertical,
#'   millimetres).
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 4, passes = 2)
#' tr
#' tr$truth$parameters
gait_simulate <- function(n_strides = 6, speed = 1.3, cadence = 110, rate = 100,
                          stance = 0.6, step_width = 0.12, passes = 1L, asymmetry = 0,
                          noise = 0, seed = NULL) {
  stride_t <- 120 / cadence
  L <- speed * stride_t * 1000
  foot <- 220
  w <- step_width * 1000
  stand_t <- 1.2
  turn_t <- 0.8
  pass_t <- n_strides * stride_t + 0.05 * stride_t
  markers <- c("LASI", "RASI", "LPSI", "RPSI", "LKNE", "RKNE", "LANK", "RANK",
               "LHEE", "RHEE", "LTOE", "RTOE")
  angles <- c("LHipAngles", "RHipAngles", "LKneeAngles", "RKneeAngles", "LAnkleAngles",
              "RAnkleAngles")
  segs <- list()
  truth <- list()
  origin <- 0
  t0 <- 0
  for (p in seq_len(passes)) {
    d <- if (p %% 2L == 1L) 1 else -1
    tt <- seq(0, pass_t, by = 1 / rate)
    seg <- .sim_pass(tt, d, origin, L, stride_t, stance, foot, w, asymmetry)
    segs[[length(segs) + 1L]] <- list(t = tt + t0, m = seg$m, a = seg$a)
    ev <- seg$events
    ev$time <- ev$time + t0
    truth[[p]] <- ev
    t0 <- t0 + pass_t + 1 / rate
    origin <- origin + d * speed * 1000 * pass_t
    if (p < passes) {
      n_hold <- round((stand_t + turn_t) * rate)
      last_m <- seg$m[nrow(seg$m), , , drop = FALSE]
      last_a <- seg$a[nrow(seg$a), , , drop = FALSE]
      nxt <- .sim_pass(0, -d, origin, L, stride_t, stance, foot, w, asymmetry)
      lam <- c(rep(0, round(stand_t * rate)),
               .minjerk(seq(0, 1, length.out = n_hold - round(stand_t * rate))))
      mm <- array(NA_real_, dim = c(n_hold, dim(seg$m)[2], 3L))
      aa <- array(NA_real_, dim = c(n_hold, dim(seg$a)[2], 3L))
      for (i in seq_len(n_hold)) {
        mm[i, , ] <- (1 - lam[i]) * last_m[1, , ] + lam[i] * nxt$m[1, , ]
        aa[i, , ] <- (1 - lam[i]) * last_a[1, , ] + lam[i] * nxt$a[1, , ]
      }
      segs[[length(segs) + 1L]] <- list(t = t0 + (seq_len(n_hold) - 1) / rate, m = mm, a = aa)
      t0 <- t0 + n_hold / rate
    }
  }
  pts_m <- do.call(.abind1, lapply(segs, `[[`, "m"))
  pts_a <- do.call(.abind1, lapply(segs, `[[`, "a"))
  if (noise > 0) {
    if (!is.null(seed)) {
      old <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", globalenv())
      on.exit(if (!is.null(old)) assign(".Random.seed", old, globalenv()), add = TRUE)
      set.seed(seed)
    }
    pts_m <- pts_m + stats::rnorm(length(pts_m), sd = noise)
  }
  pts <- .abind2(pts_m, pts_a)
  dimnames(pts) <- list(NULL, c(markers, angles), c("x", "y", "z"))
  tr <- gait_trial(points = pts, rate = rate,
                   point_type = c(rep("marker", length(markers)), rep("angle", length(angles))),
                   point_unit = c(rep("mm", length(markers)), rep("deg", length(angles))),
                   space = "lab", vertical = "z",
                   meta = list(subject_id = "sim01", system = "gaitR simulation"),
                   source = "simulation")
  ev <- do.call(rbind, truth)
  tr$truth <- list(
    events = tibble::as_tibble(ev[order(ev$time), ]),
    parameters = list(speed = speed, cadence = cadence, stride_time = stride_t,
                      stride_length = L / 1000, step_width = step_width,
                      stance_pct = 100 * stance,
                      double_support_pct = 100 * 2 * (stance - 0.5))
  )
  .log_step(tr, "simulate", sprintf("strides = %d, passes = %d, speed = %g, cadence = %g",
                                    as.integer(n_strides), as.integer(passes), speed, cadence))
}

.abind1 <- function(...) {
  l <- list(...)
  n <- sum(vapply(l, function(a) dim(a)[1], 1L))
  out <- array(NA_real_, dim = c(n, dim(l[[1]])[2], 3L))
  i <- 0L
  for (a in l) {
    out[i + seq_len(dim(a)[1]), , ] <- a
    i <- i + dim(a)[1]
  }
  out
}

.abind2 <- function(a, b) {
  out <- array(NA_real_, dim = c(dim(a)[1], dim(a)[2] + dim(b)[2], 3L))
  out[, seq_len(dim(a)[2]), ] <- a
  out[, dim(a)[2] + seq_len(dim(b)[2]), ] <- b
  out
}

.minjerk <- function(s) {
  s <- pmin(pmax(s, 0), 1)
  10 * s^3 - 15 * s^4 + 6 * s^5
}

.swing_profile <- function(s, a = 1.3, b = 1.3) {
  # Foot progression during swing: quick acceleration after toe off and a short
  # deceleration in terminal swing, as in measured foot velocity profiles.
  stats::pbeta(pmin(pmax(s, 0), 1), a, b)
}

.sim_foot <- function(tt, phase0, L, stride_t, stance, foot, x_offset) {
  ph <- (tt / stride_t - phase0)
  k <- floor(ph)
  u <- ph - k
  toe_ground <- (k + phase0) * L + foot + x_offset
  heel_x <- toe_x <- heel_z <- toe_z <- numeric(length(tt))
  st <- u < stance
  rise <- pmin(pmax((u - 0.55 * stance) / (0.45 * stance), 0), 1)
  theta_st <- 35 * pi / 180 * rise^2
  toe_x[st] <- toe_ground[st]
  toe_z[st] <- 30
  heel_x[st] <- toe_ground[st] - foot * cos(theta_st[st])
  heel_z[st] <- 30 + foot * sin(theta_st[st])
  sw <- !st
  s <- (u[sw] - stance) / (1 - stance)
  m <- .swing_profile(s)
  toe_x[sw] <- toe_ground[sw] + L * m
  theta_sw <- (35 * (1 - m) - 15 * sin(pi * pmin(1, s * 1.3))) * pi / 180
  theta_sw <- theta_sw + 10 * pi / 180 * pmax(0, s - 0.85) / 0.15 * (1 - m)
  clearance <- 60 * sin(pi * s)
  toe_z[sw] <- 30 + clearance
  heel_x[sw] <- toe_x[sw] - foot * cos(theta_sw)
  heel_z[sw] <- toe_z[sw] + foot * sin(theta_sw)
  list(heel = cbind(heel_x, heel_z), toe = cbind(toe_x, toe_z), u = u)
}

.sim_angles <- function(u, stance = 0.6, knee_peak = 1) {
  # Warp the cycle so that toe off of the template (60 %) meets this stance.
  u <- ifelse(u < stance, 0.6 * u / stance, 0.6 + 0.4 * (u - stance) / (1 - stance))
  hip <- 12 + 22 * cos(2 * pi * u) + 4 * sin(4 * pi * u)
  knee <- 5 + 13 * exp(-((u - 0.15) / 0.07)^2) + 55 * knee_peak * exp(-((u - 0.72) / 0.11)^2)
  ankle <- 3 - 12 * exp(-((u - 0.05) / 0.04)^2) + 10 * exp(-((u - 0.45) / 0.1)^2) -
    22 * exp(-((u - 0.64) / 0.06)^2)
  list(hip = hip, knee = knee, ankle = ankle)
}

# Knee from hip and ankle with rigid thigh and shank (two-link inverse
# kinematics, knee anterior); a leg longer than both segments stays straight.
.sim_knee <- function(hx, hz, ax, az, thigh = 460, shank = 450) {
  dx <- ax - hx
  dz <- az - hz
  d <- pmax(sqrt(dx^2 + dz^2), 1e-6)
  ux <- dx / d
  uz <- dz / d
  dd <- pmin(d, thigh + shank)
  a <- (thigh^2 - shank^2 + dd^2) / (2 * dd)
  h <- sqrt(pmax(thigh^2 - a^2, 0))
  a <- ifelse(d > thigh + shank, d * thigh / (thigh + shank), a)
  cbind(hx + a * ux - h * uz, hz + a * uz + h * ux)
}

.sim_pass <- function(tt, d, origin, L, stride_t, stance, foot, w, asymmetry) {
  n <- length(tt)
  # Hip joint centre (pelvis + 40 mm) above the ankle (heel + 50 mm) at mid-stance.
  pel_x <- (tt / stride_t * L) - stance / 2 * L - foot + 50 - 40
  pel_z <- 950 + 12 * cos(4 * pi * tt / stride_t)
  pel_y <- 15 * sin(2 * pi * tt / stride_t)
  st_r <- min(0.75, stance * (1 + asymmetry))
  lf <- .sim_foot(tt, 0, L, stride_t, stance, foot, -foot)
  rf <- .sim_foot(tt, 0.5, L, stride_t, st_r, foot, -foot)
  ml <- function(side) if (side == "L") w / 2 else -w / 2
  put <- function(xloc, y, z) cbind(origin + d * xloc, d * y, z)
  m <- array(NA_real_, dim = c(n, 12L, 3L))
  m[, 1, ] <- put(pel_x + 100, pel_y + 120, pel_z)
  m[, 2, ] <- put(pel_x + 100, pel_y - 120, pel_z)
  m[, 3, ] <- put(pel_x - 60, pel_y + 50, pel_z + 30)
  m[, 4, ] <- put(pel_x - 60, pel_y - 50, pel_z + 30)
  for (side in c("L", "R")) {
    f <- if (side == "L") lf else rf
    j <- if (side == "L") 0L else 1L
    hx <- f$heel[, 1]
    hz <- f$heel[, 2]
    ankle_x <- hx + 50
    ankle_z <- hz + 50
    hip_x <- pel_x + 40
    hip_z <- pel_z - 80
    kn <- .sim_knee(hip_x, hip_z, ankle_x, ankle_z)
    knee_x <- kn[, 1]
    knee_z <- kn[, 2]
    m[, 5 + j, ] <- put(knee_x, ml(side) * 1.1, knee_z)
    m[, 7 + j, ] <- put(ankle_x, ml(side) * 1.2, ankle_z)
    m[, 9 + j, ] <- put(hx, ml(side), hz)
    m[, 11 + j, ] <- put(f$toe[, 1], ml(side), f$toe[, 2])
  }
  a <- array(0, dim = c(n, 6L, 3L))
  la <- .sim_angles(lf$u, stance)
  ra <- .sim_angles(rf$u, st_r, knee_peak = 1 - asymmetry)
  a[, 1, 1] <- la$hip
  a[, 2, 1] <- ra$hip
  a[, 3, 1] <- la$knee
  a[, 4, 1] <- ra$knee
  a[, 5, 1] <- la$ankle
  a[, 6, 1] <- ra$ankle
  ev <- list()
  for (side in c("left", "right")) {
    ph0 <- if (side == "left") 0 else 0.5
    stn <- if (side == "left") stance else st_r
    k <- seq(floor(min(tt) / stride_t - ph0) - 1, ceiling(max(tt) / stride_t))
    fs <- (k + ph0) * stride_t
    fo <- (k + ph0 + stn) * stride_t
    keep <- function(v) v[v >= min(tt) + 1e-9 & v <= max(tt) - 1e-9]
    tms <- c(keep(fs), keep(fo))
    ev[[side]] <- data.frame(side = rep(side, length(tms)),
                             type = c(rep("foot_strike", length(keep(fs))),
                                      rep("foot_off", length(keep(fo)))),
                             time = tms, stringsAsFactors = FALSE)
  }
  list(m = m, a = a, events = do.call(rbind, ev))
}

#' Project a 3D trial into a video image
#'
#' Creates keypoints in image space from 3D marker trajectories by an
#' orthographic projection, as a simple stand-in for a video recording. The
#' result has the keypoint names of [gait_skeleton()] for the projected
#' markers (`hip_*`, `knee_*`, `ankle_*`, `heel_*`, `foot_index_*`), so it can
#' be processed like pose estimation output. This is meant for testing and
#' teaching; it ignores perspective and occlusion.
#'
#' @param x A `gait_trial` in `"lab"` space.
#' @param view `"sagittal"` (camera looks across the walking direction) or
#'   `"frontal"` (camera looks along the walking direction; image x is
#'   mediolateral).
#' @param px_per_mm Image scale.
#' @param image_size Image width and height in pixels.
#' @param rate Video frame rate; the trajectories are resampled to it.
#' @param noise Standard deviation of keypoint noise in pixels.
#' @return A `gait_trial` in `"image"` space.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 4)
#' kp <- gait_to_image(tr, view = "sagittal", rate = 30)
#' kp
gait_to_image <- function(x, view = c("sagittal", "frontal"), px_per_mm = 0.3,
                          image_size = c(1920, 1080), rate = 30, noise = 0) {
  validate_gait_trial(x)
  view <- match.arg(view)
  positive <- function(v) is.numeric(v) && length(v) == 1L && is.finite(v) && v > 0
  if (!positive(rate)) cli::cli_abort("{.arg rate} must be finite and positive.")
  if (!positive(px_per_mm)) cli::cli_abort("{.arg px_per_mm} must be finite and positive.")
  if (!is.numeric(image_size) || length(image_size) != 2L ||
      any(!is.finite(image_size)) || any(image_size <= 0)) {
    cli::cli_abort("{.arg image_size} must contain positive finite width and height.")
  }
  if (!is.numeric(noise) || length(noise) != 1L || !is.finite(noise) || noise < 0) {
    cli::cli_abort("{.arg noise} must be finite and non-negative.")
  }
  if (x$space != "lab") cli::cli_abort("{.arg x} must be in lab space.")
  ax <- gait_axes(x)
  map <- c(hip_left = "asis_left", hip_right = "asis_right", knee_left = "knee_left",
           knee_right = "knee_right", ankle_left = "ankle_left", ankle_right = "ankle_right",
           heel_left = "heel_left", heel_right = "heel_right", foot_index_left = "toe_left",
           foot_index_right = "toe_right")
  t_old <- gait_time(x)
  t_new <- seq(t_old[1], t_old[length(t_old)], by = 1 / rate)
  # A single camera translation preserves relative positions of all landmarks.
  horizontal <- if (view == "sagittal") ax$progression else ax$mediolateral
  pos <- x$point_info$type %in% c("marker", "keypoint", "virtual")
  centre <- mean(x$points[, pos, horizontal, drop = FALSE], na.rm = TRUE)
  if (!is.finite(centre)) cli::cli_abort("No finite positions to project.")
  cx <- image_size[1] / 2 - px_per_mm * centre
  resample <- function(v) {
    out <- rep(NA_real_, length(t_new))
    runs <- split(seq_along(v), cumsum(c(TRUE, diff(is.finite(v)) != 0)))
    for (idx in runs) {
      if (!all(is.finite(v[idx]))) next
      keep <- which(t_new >= t_old[idx[1]] - 1e-10 &
                      t_new <= t_old[idx[length(idx)]] + 1e-10)
      if (!length(keep)) next
      if (length(idx) == 1L) out[keep] <- v[idx] else
        out[keep] <- stats::approx(t_old[idx], v[idx], xout = t_new[keep], rule = 2)$y
    }
    out
  }
  rows <- list()
  for (kp in names(map)) {
    role <- sub("_(left|right)$", "", map[[kp]])
    side <- sub("^.*_", "", map[[kp]])
    nm <- gait_find_marker(x, role, side)
    if (is.na(nm)) next
    m <- gait_point(x, nm)
    h <- if (view == "sagittal") m[, ax$progression] else m[, ax$mediolateral]
    v <- m[, ax$vertical] * ax$vertical_sign
    hx <- resample(h)
    vy <- resample(v)
    rows[[kp]] <- data.frame(frame = seq_along(t_new), landmark = kp,
                             x = cx + px_per_mm * hx,
                             y = image_size[2] - 50 - px_per_mm * vy,
                             confidence = as.numeric(is.finite(hx) & is.finite(vy)))
  }
  df <- do.call(rbind, rows)
  if (noise > 0) {
    df$x <- df$x + stats::rnorm(nrow(df), sd = noise)
    df$y <- df$y + stats::rnorm(nrow(df), sd = noise)
  }
  out <- gait_keypoints_from_table(df, rate = rate, image_size = image_size,
                                   meta = list(system = paste("projection", view)),
                                   source = "projection")
  out$meta$view <- view
  out$start_time <- x$start_time
  out$truth <- x$truth
  out
}
