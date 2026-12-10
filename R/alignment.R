#' Align an acquisition clock using paired synchronisation anchors
#'
#' Fits `reference_time = offset + scale * time` to explicitly paired anchors.
#' With `drift = FALSE`, scale is one and the mean offset is used. With drift,
#' least squares estimates both terms. This does not discover correspondences
#' or resolve ambiguous periodic gait signals. Inspect the returned residuals
#' and use independent anchors to assess extrapolation.
#'
#' Apply clock alignment before filtering and event detection. Points and
#' analog values remain unchanged; their rates and start time, and exact event
#' times, use the fitted clock. Cached cycles, simulation truth and an existing
#' treadmill speed estimate are cleared because they depend on the old clock.
#' Physical coordinate frames and units are unchanged.
#'
#' @param x A `gait_trial`.
#' @param time Anchor times on the acquisition clock, in seconds.
#' @param reference_time Corresponding times on the reference clock, in seconds.
#' @param drift Estimate a clock-rate difference as well as an offset.
#' @return A `gait_trial`; `attr(x, "clock_fit")` contains offset, scale, paired
#'   anchors and residuals in seconds. Rates are divided by the fitted scale.
#' @export
#' @examples
#' x <- gait_simulate(n_strides = 3)
#' y <- gait_synchronise(x, time = c(1, 2), reference_time = c(1.2, 2.2))
#' attr(y, "clock_fit")
gait_synchronise <- function(x, time, reference_time, drift = FALSE) {
  validate_gait_trial(x)
  if (!is.numeric(time) || !is.numeric(reference_time) ||
      !length(time) || length(time) != length(reference_time) ||
      any(!is.finite(c(time, reference_time))) || anyDuplicated(time)) {
    cli::cli_abort("Supply distinct, finite, paired {.arg time} and {.arg reference_time} anchors.")
  }
  if (!is.logical(drift) || length(drift) != 1L || is.na(drift))
    cli::cli_abort("{.arg drift} must be TRUE or FALSE.")
  scale <- 1
  if (drift) {
    if (length(time) < 2L) cli::cli_abort("At least two anchors are needed to estimate drift.")
    scale <- sum((time - mean(time)) * (reference_time - mean(reference_time))) /
      sum((time - mean(time))^2)
  }
  offset <- mean(reference_time - scale * time)
  if (!is.finite(scale) || scale <= 0 || !is.finite(offset))
    cli::cli_abort("The fitted clock must have a finite positive scale and finite offset.")
  fit <- list(offset = offset, scale = scale, drift = drift,
              anchors = data.frame(time, reference_time,
                residual_s = reference_time - (offset + scale * time)))
  x$start_time <- offset + scale * x$start_time
  x$rate <- x$rate / scale
  if (!is.null(x$analogs)) x$analog_rate <- x$analog_rate / scale
  x$events$time <- offset + scale * x$events$time
  x$events$frame <- .time_to_frame(x, x$events$time)
  x$cycles <- .empty_cycles()
  x$truth <- NULL
  x$meta$treadmill_speed <- NULL
  x$provenance$clock_alignment <- fit
  attr(x, "clock_fit") <- fit
  x <- .log_step(x, "synchronise", sprintf(
    "reference time = %.17g + %.17g * acquisition time; anchors = %d; maximum residual = %.6g s",
    offset, scale, length(time), max(abs(fit$anchors$residual_s))))
  validate_gait_trial(x)
  x
}

#' Resample point-rate streams without bridging missing intervals
#'
#' Resamples points, scalar signals and confidence on the same acquisition
#' clock. Analog samples and exact event times are retained. The recording's
#' half-open duration determines the number of frames; upsampling can leave
#' trailing missing values because values beyond the last measured sample are
#' never extrapolated. Recompute cycles after resampling.
#'
#' When reducing the rate, the default applies the package's zero-lag
#' Butterworth filter at 0.4 times the new rate before linear interpolation.
#' Valid runs shorter than 15 samples cannot support that filter and become
#' missing. Original missing intervals remain breaks even when they fall
#' between displayed samples. Confidence is interpolated within valid runs,
#' without filtering. Disabling anti-alias filtering is an explicit choice
#' for already band-limited inputs and is recorded in provenance.
#'
#' @param x A `gait_trial`.
#' @param rate New point/signal sampling rate in Hz.
#' @param antialias Apply low-pass filtering before downsampling.
#' @return A `gait_trial` on the new point-rate grid.
#' @export
#' @examples
#' x <- gait_simulate(n_strides = 3, rate = 100)
#' y <- gait_resample(x, rate = 50)
#' c(original = x$rate, resampled = y$rate)
gait_resample <- function(x, rate, antialias = TRUE) {
  validate_gait_trial(x)
  if (!.finite_scalar(rate) || rate <= 0) cli::cli_abort("{.arg rate} must be finite and positive.")
  if (!is.logical(antialias) || length(antialias) != 1L || is.na(antialias))
    cli::cli_abort("{.arg antialias} must be TRUE or FALSE.")
  if (rate == x$rate) return(x)
  old_rate <- x$rate
  n <- gait_n_frames(x)
  if (n < 2L) cli::cli_abort("At least two frames are needed to resample.")
  count <- ceiling(n * rate / old_rate - 1e-10)
  if (!is.finite(count) || count > .Machine$integer.max || count < 1)
    cli::cli_abort("The requested rate produces an unsupported number of frames.")
  old <- gait_time(x)
  new <- x$start_time + (seq_len(count) - 1) / rate
  down <- rate < old_rate
  one <- function(v, filtering = TRUE) {
    if (down && antialias && filtering) {
      runs <- split(seq_along(v), cumsum(c(TRUE, diff(is.finite(v)) != 0)))
      for (idx in runs) if (all(is.finite(v[idx]))) {
        v[idx] <- if (length(idx) < 15L) NA_real_ else
          .filter_runs(v[idx], cutoff = 0.4 * rate, rate = old_rate, min_run = 15L)
      }
    }
    .resample_gait_runs(old, v, new, preserve_skipped_gaps = down)
  }
  points <- array(NA_real_, c(count, dim(x$points)[2], 3L),
                   dimnames = list(NULL, gait_point_names(x), c("x", "y", "z")))
  for (j in seq_len(dim(points)[2])) for (k in 1:3) points[, j, k] <- one(x$points[, j, k])
  x$points <- points
  if (!is.null(x$signals)) {
    sig <- matrix(NA_real_, count, ncol(x$signals), dimnames = list(NULL, colnames(x$signals)))
    for (j in seq_len(ncol(sig))) sig[, j] <- one(x$signals[, j])
    x$signals <- sig
  }
  if (!is.null(x$confidence)) {
    conf <- matrix(NA_real_, count, ncol(x$confidence), dimnames = list(NULL, colnames(x$confidence)))
    for (j in seq_len(ncol(conf))) conf[, j] <- one(x$confidence[, j], filtering = FALSE)
    x$confidence <- conf
  }
  x$rate <- rate
  x$events$frame <- .time_to_frame(x, x$events$time)
  x$cycles <- .empty_cycles()
  x <- .log_step(x, "resample", sprintf(
    "%g to %g Hz; linear within valid runs; anti-alias = %s; cutoff = %s Hz; analog clock retained",
    old_rate, rate, down && antialias, if (down && antialias) format(0.4 * rate) else "none"))
  validate_gait_trial(x)
  x
}

.resample_gait_runs <- function(time, value, out, preserve_skipped_gaps = FALSE) {
  result <- rep(NA_real_, length(out))
  valid <- is.finite(value)
  runs <- split(seq_along(value), cumsum(c(TRUE, diff(valid) != 0)))
  for (idx in runs) {
    if (!all(valid[idx])) next
    take <- which(out >= time[idx[1]] - 1e-10 & out <= time[idx[length(idx)]] + 1e-10)
    if (!length(take)) next
    if (length(idx) == 1L) result[take] <- value[idx] else
      result[take] <- stats::approx(time[idx], value[idx], xout = out[take], rule = 2)$y
  }
  if (preserve_skipped_gaps && any(!valid)) {
    # A missing original sample between two output frames must not disappear.
    gap <- findInterval(time[!valid], out) + 1L
    result[unique(pmin(gap, length(out)))] <- NA_real_
  }
  result
}

#' Fit an orientation-preserving rigid transform between landmarks
#'
#' Corresponding rows must identify the same physical landmarks in the same
#' units. The Kabsch least-squares fit estimates a proper rotation and
#' translation, never a reflection or change of scale. This aligns supplied
#' coordinates; it does not identify landmarks or validate anatomical models.
#' Fit on calibration landmarks and assess independent held-out landmarks.
#'
#' @param moving,reference Numeric matrices with three columns and paired rows.
#' @return A list with `rotation` and `translation` using the row-vector
#'   convention `moving %*% rotation + translation`, `aligned` coordinates,
#'   per-landmark residual distances, RMS distance and the included row indices.
#'   Incomplete pairs are excluded from fitting and reported explicitly.
#' @references Kabsch W (1976). A solution for the best rotation to relate two
#'   sets of vectors. \doi{10.1107/S0567739476001873}.
#' @export
#' @examples
#' a <- rbind(c(0, 0, 0), c(1, 0, 0), c(0, 1, 0), c(0, 0, 1))
#' gait_align_landmarks(a, sweep(a, 2, c(2, 3, 4), "+"))$translation
gait_align_landmarks <- function(moving, reference) {
  check <- function(z) is.matrix(z) && is.numeric(z) && ncol(z) == 3L && !any(is.infinite(z))
  if (!check(moving) || !check(reference) || nrow(moving) != nrow(reference))
    cli::cli_abort("Supply paired numeric three-column matrices; use NA for missing coordinates.")
  included <- which(stats::complete.cases(moving) & stats::complete.cases(reference))
  if (length(included) < 3L) cli::cli_abort("At least three complete, non-collinear landmark pairs are required.")
  a <- moving[included, , drop = FALSE]
  b <- reference[included, , drop = FALSE]
  ac <- sweep(a, 2L, colMeans(a), "-")
  bc <- sweep(b, 2L, colMeans(b), "-")
  if (qr(ac)$rank < 2L || qr(bc)$rank < 2L)
    cli::cli_abort("Landmarks are collinear; rotation is not identifiable.")
  s <- svd(crossprod(ac, bc))
  correction <- diag(c(1, 1, if (det(s$u %*% t(s$v)) < 0) -1 else 1))
  rotation <- s$u %*% correction %*% t(s$v)
  translation <- as.numeric(colMeans(b) - colMeans(a) %*% rotation)
  aligned <- sweep(moving %*% rotation, 2L, translation, "+")
  residual <- sqrt(rowSums((aligned - reference)^2))
  list(rotation = rotation, translation = translation, aligned = aligned,
        residual = residual, rms = sqrt(mean(residual[included]^2)),
        included = included, excluded = setdiff(seq_len(nrow(moving)), included),
        convention = "row coordinates: moving %*% rotation + translation; unchanged units")
}

#' Project calibrated three-dimensional coordinates into an image
#'
#' Uses the distortion-free pinhole camera model. Camera coordinates are
#' `points %*% t(rotation) + translation`; pixels are obtained by multiplying
#' by `t(intrinsics)` and dividing by depth. The supplied extrinsics map world
#' to camera coordinates, with positive camera z in front of the camera.
#' Intrinsics use focal lengths in pixels and a pixel principal point.
#' Points and translation must have the same physical unit. Supply undistorted
#' image coordinates for comparisons: lens distortion is not modelled here.
#'
#' Unlike [gait_to_image()], this requires an independent camera calibration.
#' It projects known 3D points; it cannot recover unknown depth from one image.
#'
#' @param points Numeric matrix with three columns, one world point per row.
#' @param intrinsics Upper-triangular 3 by 3 camera intrinsic matrix, final row
#'   `c(0, 0, 1)` and positive focal lengths.
#' @param rotation Proper 3 by 3 world-to-camera rotation; identity by default.
#' @param translation World-to-camera translation, in the units of `points`.
#' @return A data frame with `x`, `y` (pixels), `depth` (input units) and
#'   `visible` (finite positive depth). Missing/behind-camera points have
#'   missing image coordinates. Visibility does not test occlusion or bounds.
#' @seealso <https://docs.opencv.org/4.x/d9/d0c/group__calib3d.html>
#' @export
#' @examples
#' K <- matrix(c(800, 0, 320, 0, 800, 240, 0, 0, 1), 3, byrow = TRUE)
#' gait_project_calibrated(rbind(c(0, 0, 2), c(1, 0, 2)), K)
gait_project_calibrated <- function(points, intrinsics, rotation = diag(3), translation = c(0, 0, 0)) {
  matrix3 <- function(z) is.matrix(z) && is.numeric(z) && identical(dim(z), c(3L, 3L)) && all(is.finite(z))
  if (!is.matrix(points) || !is.numeric(points) || ncol(points) != 3L || any(is.infinite(points)))
    cli::cli_abort("{.arg points} must be a numeric three-column matrix; use NA for missing points.")
  if (!matrix3(intrinsics) || max(abs(intrinsics[3, ] - c(0, 0, 1))) > 1e-10 ||
      abs(intrinsics[2, 1]) > 1e-10 || intrinsics[1, 1] <= 0 || intrinsics[2, 2] <= 0)
    cli::cli_abort("{.arg intrinsics} must be a calibrated upper-triangular camera matrix with positive focal lengths.")
  if (!matrix3(rotation) || max(abs(crossprod(rotation) - diag(3))) > 1e-8 || abs(det(rotation) - 1) > 1e-8)
    cli::cli_abort("{.arg rotation} must be a proper orthonormal rotation, not a reflection.")
  if (!is.numeric(translation) || length(translation) != 3L || any(!is.finite(translation)))
    cli::cli_abort("{.arg translation} must contain three finite coordinates.")
  camera <- sweep(points %*% t(rotation), 2L, translation, "+")
  visible <- stats::complete.cases(camera) & camera[, 3] > 0
  homogeneous <- camera %*% t(intrinsics)
  xy <- matrix(NA_real_, nrow(points), 2L)
  xy[visible, ] <- homogeneous[visible, 1:2, drop = FALSE] / camera[visible, 3]
  data.frame(x = xy[, 1], y = xy[, 2], depth = camera[, 3], visible = visible)
}
