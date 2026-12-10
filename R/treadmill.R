#' Treadmill walking as overground walking
#'
#' On a treadmill the person stays in place and the stance foot moves backwards
#' with the belt. `gait_treadmill_to_overground()` adds the movement of the
#' belt back to all marker and keypoint positions, so that the stance foot
#' rests on the ground and the body moves forwards, as in overground walking.
#' Methods that rely on a foot at rest (the `"velocity"` method of
#' [gait_detect_events()], stride and step lengths of
#' [gait_spatiotemporal()]) then work unchanged.
#'
#' The belt speed is estimated from the heel and toe markers: the most
#' frequent speed along the direction of walking while they are within 30 mm
#' of their lowest level (stance), over both sides. On 304 of 305 treadmill
#' trials of van der Zee et al. (2022) at 0.7 to 2.0 m/s the median estimate
#' was 0.4 to 1.5 percent above the set speed, with a maximum error of 2.52 percent
#' (one trial gave no estimate; see the
#' validation folder of the package source). Joint angles, forces and moments
#' are not changed. A changing belt speed is not followed; give `speed` when
#' it is known.
#'
#' @param x A `gait_trial` in laboratory space.
#' @param speed Belt speed in m/s, or `NULL` to estimate it.
#' @return The `gait_trial` with shifted positions; the belt speed in m/s is
#'   stored in `meta$treadmill_speed`.
#' @seealso [gait_axes()], which tells whether a trial was recorded on a
#'   treadmill.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 6, seed = 5)
#' # the same walk on a treadmill at 1.3 m/s
#' mk <- tr$point_info$type == "marker"
#' tt <- gait_time(tr)
#' tm <- tr
#' tm$points[, mk, "x"] <- tm$points[, mk, "x"] - 1300 * (tt - tt[1])
#' gait_axes(tm)$treadmill
#' back <- gait_treadmill_to_overground(tm)
#' back$meta$treadmill_speed
gait_treadmill_to_overground <- function(x, speed = NULL) {
  validate_gait_trial(x)
  if (x$space != "lab") cli::cli_abort("Only {.val lab} space trials can be converted.")
  ax <- gait_axes(x)
  pr <- ax$progression
  tt <- gait_time(x)
  if (is.null(speed)) {
    v <- .belt_velocity(x, ax)
    if (!is.finite(v)) {
      cli::cli_abort(c("The belt speed could not be estimated.",
                       i = "Give {.arg speed} in m/s."))
    }
  } else {
    if (!is.numeric(speed) || length(speed) != 1L || !is.finite(speed) || speed <= 0) {
      cli::cli_abort("{.arg speed} must be one positive number (m/s).")
    }
    v <- -speed * 1000 * .walking_sign(x, ax)
  }
  shift <- -v * (tt - tt[1])
  pos <- x$point_info$type %in% c("marker", "keypoint")
  for (k in which(pos)) x$points[, k, pr] <- x$points[, k, pr] + shift
  x$meta$treadmill_speed <- abs(v) / 1000
  .log_step(x, "treadmill_to_overground", sprintf("belt speed = %.3f m/s", abs(v) / 1000))
}

# Direction of walking along the progression axis (+1 or -1): from the heel
# to the toe.
.walking_sign <- function(x, ax) {
  s <- c()
  for (side in c("left", "right")) {
    h <- gait_find_marker(x, "heel", side)
    t <- gait_find_marker(x, "toe", side)
    if (is.na(h) || is.na(t)) next
    s <- c(s, stats::median(gait_point(x, t)[, ax$progression] -
                              gait_point(x, h)[, ax$progression], na.rm = TRUE))
  }
  if (!length(s) || all(!is.finite(s))) return(1)
  sign(mean(s, na.rm = TRUE))
}

# Velocity of the belt along the progression axis in mm/s (signed): the most
# frequent velocity (mode) of the heel and toe markers while they are within
# 30 mm of their lowest level. The median would be biased towards zero by heel
# strike and heel rise, when the foot does not yet or no longer move with
# the belt.
.belt_velocity <- function(x, ax) {
  v <- c()
  for (side in c("left", "right")) for (role in c("heel", "toe")) {
    nm <- gait_find_marker(x, role, side)
    if (is.na(nm)) next
    m <- gait_point(x, nm)
    z <- m[, ax$vertical] * ax$vertical_sign
    low <- z <= stats::quantile(z, 0.05, na.rm = TRUE) + 30
    vel <- .deriv(m[, ax$progression], 1 / x$rate)
    v <- c(v, vel[low & is.finite(vel)])
  }
  if (length(v) < 10L) return(NA_real_)
  # the belt carries the feet backwards: only velocities against the walking
  # direction
  back <- -.walking_sign(x, ax)
  v <- v[sign(v) == back]
  if (length(v) < 10L) return(NA_real_)
  d <- stats::density(v, bw = 10, n = 2048L)
  d$x[which.max(d$y)]
}
