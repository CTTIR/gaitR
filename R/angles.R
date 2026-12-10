#' Projected joint angles and foot progression
#'
#' `gait_angle_2d()` computes the angle at a joint from three points projected
#' onto the sagittal or frontal plane (or directly in image coordinates). It
#' is the usual way to obtain knee flexion or the frontal plane projection
#' angle (FPPA) from video keypoints, and a transparent cross-check for 3D
#' model outputs. The result is added as a signal.
#'
#' `gait_foot_progression()` computes the foot progression angle: the angle
#' between the heel-to-toe vector and the walking direction in the horizontal
#' plane, positive for out-toeing (external rotation).
#'
#' @param x A `gait_trial`.
#' @param proximal,joint,distal Point names (for example hip, knee, ankle).
#' @param plane `"sagittal"`, `"frontal"` or `"image"`.
#' @param name Name of the new signal. The default keeps the side of the
#'   joint name (`LKNE_angle`, `knee_left_angle`), so that [gait_normalise()]
#'   uses the cycles of that side.
#' @return The `gait_trial` with a new signal (degrees). `gait_angle_2d()`
#'   returns 180 degrees minus the inner angle, so a straight limb is 0.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' tr <- gait_angle_2d(tr, "LASI", "LKNE", "LANK", name = "knee_flexion_left")
#' tr <- gait_foot_progression(tr)
#' summary(tr$signals)
gait_angle_2d <- function(x, proximal, joint, distal, plane = c("sagittal", "frontal",
                                                                 "image"),
                          name = paste0(joint, "_angle")) {
  plane <- match.arg(plane)
  if (x$space == "image") plane <- "image"
  ax <- gait_axes(x)
  cols <- switch(plane, sagittal = c(ax$progression, ax$vertical),
                 frontal = c(ax$mediolateral, ax$vertical), image = c("x", "y"))
  a <- gait_point(x, proximal)[, cols]
  b <- gait_point(x, joint)[, cols]
  c <- gait_point(x, distal)[, cols]
  u <- a - b
  v <- c - b
  cosang <- rowSums(u * v) / sqrt(rowSums(u^2) * rowSums(v^2))
  ang <- 180 - acos(pmin(1, pmax(-1, cosang))) * 180 / pi
  gait_add_signals(x, matrix(ang, ncol = 1L, dimnames = list(NULL, name)), unit = "deg")
}

#' @rdname gait_angle_2d
#' @param sides Sides to compute.
#' @export
gait_foot_progression <- function(x, sides = c("left", "right")) {
  if (x$space != "lab") cli::cli_abort("Foot progression needs 3D lab data.")
  ax <- gait_axes(x)
  ps <- gait_passes(x)
  dir <- ps$direction
  for (side in sides) {
    h <- gait_find_marker(x, "heel", side)
    t <- gait_find_marker(x, "toe", side)
    if (is.na(h) || is.na(t)) next
    v <- gait_point(x, t) - gait_point(x, h)
    ap <- v[, ax$progression] * dir
    ml <- v[, ax$mediolateral] * dir
    ang <- atan2(ml, ap) * 180 / pi
    ml_sign <- .lateral_sign(x, side, ax, dir)
    ang <- ang * ml_sign
    x <- gait_add_signals(x, matrix(ang, ncol = 1L,
                                    dimnames = list(NULL, paste0("foot_progression_", side))),
                          unit = "deg")
  }
  x
}

.lateral_sign <- function(x, side, ax, dir) {
  hl <- gait_find_marker(x, "heel", "left")
  hr <- gait_find_marker(x, "heel", "right")
  if (is.na(hl) || is.na(hr)) return(1)
  d <- (gait_point(x, hl)[, ax$mediolateral] - gait_point(x, hr)[, ax$mediolateral]) * dir
  s <- sign(stats::median(d, na.rm = TRUE))
  if (side == "left") s else -s
}
