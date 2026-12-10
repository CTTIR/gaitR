#' Fill gaps in point trajectories
#'
#' Interpolates missing samples inside trajectories. Gaps longer than
#' `max_gap` frames and missing samples at the start or end stay `NA`.
#'
#' @param x A `gait_trial`.
#' @param max_gap Longest gap (in frames) that is filled.
#' @param method `"spline"` (natural cubic spline through the valid samples)
#'   or `"linear"`.
#' @param points Point names to process; all points if `NULL`.
#' @return The modified `gait_trial`.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' tr$points[50:55, "LHEE", ] <- NA
#' tr <- gait_fill_gaps(tr, max_gap = 10)
#' anyNA(gait_point(tr, "LHEE"))
gait_fill_gaps <- function(x, max_gap = 10L, method = c("spline", "linear"),
                           points = NULL) {
  method <- match.arg(method)
  nm <- if (is.null(points)) gait_point_names(x) else intersect(points, gait_point_names(x))
  filled <- 0L
  for (p in nm) {
    i <- match(p, gait_point_names(x))
    for (k in 1:3) {
      v <- x$points[, i, k]
      if (!anyNA(v) || all(is.na(v))) next
      nv <- .fill_vec(v, max_gap, method)
      filled <- filled + sum(is.na(v) & !is.na(nv))
      x$points[, i, k] <- nv
    }
  }
  .log_step(x, "fill_gaps", sprintf("method = %s, max_gap = %d, coordinates filled = %d",
                                    method, as.integer(max_gap), filled))
}

.fill_vec <- function(v, max_gap, method) {
  ok <- which(is.finite(v))
  if (length(ok) < 2L) return(v)
  r <- rle(is.na(v))
  ends <- cumsum(r$lengths)
  starts <- ends - r$lengths + 1L
  fill <- r$values & r$lengths <= max_gap & starts > 1L & ends < length(v)
  if (!any(fill)) return(v)
  idx <- unlist(Map(seq, starts[fill], ends[fill]))
  v[idx] <- if (method == "linear" || length(ok) < 4L) {
    stats::approx(ok, v[ok], xout = idx)$y
  } else {
    stats::spline(ok, v[ok], xout = idx, method = "natural")$y
  }
  v
}

#' Low-pass filter trajectories without phase shift
#'
#' Applies a second-order Butterworth low-pass filter forwards and backwards
#' (a fourth-order zero-lag filter). The cut-off is corrected for the double
#' pass as described by Winter (2009), so `cutoff` is the -3 dB frequency of
#' the combined filter. Signals are padded by reflection at both ends to limit
#' edge effects. Runs of valid samples separated by gaps are filtered
#' separately; runs shorter than `min_run` samples are left unchanged.
#'
#' @param x A `gait_trial`.
#' @param cutoff Cut-off frequency in Hz. Typical values: 6 Hz for walking
#'   marker data, 10-15 Hz for running; see [gait_residual_cutoff()].
#' @param points Point names to filter; by default markers, virtual points
#'   and keypoints.
#' @param signals Also filter scalar signals.
#' @param min_run Shortest run of valid samples that is filtered.
#' @return The modified `gait_trial`.
#' @references Winter DA (2009). *Biomechanics and Motor Control of Human
#'   Movement*. 4th ed. Wiley. \doi{10.1002/9780470549148}
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3, noise = 2)
#' tr_f <- gait_filter(tr, cutoff = 6)
gait_filter <- function(x, cutoff = 6, points = NULL, signals = FALSE, min_run = 15L) {
  if (!(cutoff > 0 && cutoff < x$rate / 2)) {
    cli::cli_abort("{.arg cutoff} must lie between 0 and the Nyquist frequency ({x$rate / 2} Hz).")
  }
  nm <- if (is.null(points)) gait_point_names(x, c("marker", "virtual", "keypoint")) else
    intersect(points, gait_point_names(x))
  for (p in nm) {
    i <- match(p, gait_point_names(x))
    for (k in 1:3) x$points[, i, k] <- .filter_runs(x$points[, i, k], cutoff, x$rate, min_run)
  }
  if (signals && !is.null(x$signals)) {
    for (j in seq_len(ncol(x$signals))) {
      x$signals[, j] <- .filter_runs(x$signals[, j], cutoff, x$rate, min_run)
    }
  }
  .log_step(x, "filter", sprintf("Butterworth low-pass, 2nd order dual pass, cutoff = %g Hz, points = %d",
                                 cutoff, length(nm)))
}

.butter2_coef <- function(cutoff, rate, passes = 2L) {
  corr <- (2^(1 / passes) - 1)^(1 / 4)
  wc <- tan(pi * cutoff / rate) / corr
  k1 <- sqrt(2) * wc
  k2 <- wc^2
  a0 <- k2 / (1 + k1 + k2)
  k3 <- 2 * a0 / k2
  c(a0 = a0, a1 = 2 * a0, a2 = a0, b1 = -2 * a0 + k3, b2 = 1 - 2 * a0 - k3)
}

.butter_pass <- function(v, cf) {
  cv <- stats::filter(v, cf[c("a0", "a1", "a2")], sides = 1L)
  cv[1:2] <- v[1:2] * sum(cf[c("a0", "a1", "a2")])
  as.numeric(stats::filter(cv, cf[c("b1", "b2")], method = "recursive",
                           init = c(v[1], v[1])))
}

.lowpass <- function(v, cutoff, rate) {
  n <- length(v)
  cf <- .butter2_coef(cutoff, rate)
  pad <- min(n - 1L, max(3L, as.integer(ceiling(3 * rate / cutoff))))
  pre <- 2 * v[1] - v[(pad + 1L):2]
  post <- 2 * v[n] - v[(n - 1L):(n - pad)]
  vp <- c(pre, v, post)
  y <- .butter_pass(vp, cf)
  y <- rev(.butter_pass(rev(y), cf))
  y[(pad + 1L):(pad + n)]
}

.filter_runs <- function(v, cutoff, rate, min_run) {
  ok <- is.finite(v)
  if (!any(ok)) return(v)
  r <- rle(ok)
  ends <- cumsum(r$lengths)
  starts <- ends - r$lengths + 1L
  for (k in which(r$values & r$lengths >= min_run)) {
    idx <- starts[k]:ends[k]
    v[idx] <- .lowpass(v[idx], cutoff, rate)
  }
  v
}

#' Choose a filter cut-off by residual analysis
#'
#' Implements the residual analysis of Winter (2009): the root mean square
#' residual between raw and filtered signal is computed over a range of
#' cut-off frequencies; a straight line fitted to the high-frequency part
#' (where the residual is noise) is extrapolated to 0 Hz, and the cut-off is
#' the frequency at which the residual curve reaches this noise level.
#'
#' @param x A `gait_trial`.
#' @param points Points to analyse (default: all markers); the residual is
#'   averaged over points and components.
#' @param cutoffs Candidate cut-off frequencies in Hz.
#' @param fit_from Lowest frequency of the linear noise fit (default: the
#'   upper half of `cutoffs`).
#' @return A list with `cutoff` (Hz) and `table` (cut-off and residual).
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 4, noise = 1.5)
#' gait_residual_cutoff(tr)$cutoff
gait_residual_cutoff <- function(x, points = NULL, cutoffs = seq(1, 20, by = 0.5),
                                 fit_from = NULL) {
  nm <- if (is.null(points)) gait_point_names(x, c("marker", "keypoint")) else points
  cutoffs <- cutoffs[cutoffs < x$rate / 2]
  sig <- list()
  for (p in nm) {
    m <- gait_point(x, p)
    for (k in 1:3) {
      v <- m[, k]
      if (sum(is.finite(v)) > 30L && all(is.finite(v))) sig[[length(sig) + 1L]] <- v
    }
  }
  if (!length(sig)) cli::cli_abort("No complete trajectories for residual analysis.")
  res <- vapply(cutoffs, function(fc) {
    sqrt(mean(vapply(sig, function(v) mean((v - .lowpass(v, fc, x$rate))^2), numeric(1))))
  }, numeric(1))
  if (is.null(fit_from)) fit_from <- stats::median(cutoffs)
  hi <- cutoffs >= fit_from
  fit <- stats::lm(res[hi] ~ cutoffs[hi])
  noise <- unname(stats::coef(fit)[1])
  above <- which(res <= noise)
  fc <- if (length(above)) cutoffs[min(above)] else NA_real_
  list(cutoff = fc, noise_level = noise,
       table = tibble::tibble(cutoff = cutoffs, residual = res))
}

# ---- axes, progression and passes ----------------------------------------------

.marker_roles <- list(
  heel = c("{S}HEE", "{S}_HEE", "{S}HEEL", "{s}_calc_study", "{s}_calc", "{S}.Heel",
           "heel_{side}", "{s}heel", "{S}_Heel", "{s}_heel", "{S}_FCC", "{S}FCC", "{S}_CAL",
           "{S}CAL", "HEEL_{S}", "Heel_{S}"),
  toe = c("{S}TOE", "{S}_TOE", "{s}_toe_study", "{s}_toe", "{S}MT2", "{S}FM2", "{S}.Toe",
          "foot_index_{side}", "big_toe_{side}", "{S}_Toe", "{s}_toe", "{S}_FM2", "{S}_MT2",
          "{S}_FM1", "{S}FM1", "TOE_{S}", "MTH2_{S}", "{S}MTH2", "MTH1_{S}", "{S}MTH1",
          "{S}MT1", "{S}.MT2", "{S}.MT1", "{S}5TH", "{S}MT5", "{S}.MT5", "MTH5_{S}", "{S}_FM5",
          "{S}FM5"),
  ankle = c("{S}ANK", "{S}_ANK", "{s}_ankle_study", "{s}_ankle", "ankle_{side}",
            "{S}LMAL", "{S}_LMAL", "{S}_FAL", "{S}FAL", "{S}_LM", "{S}LM", "ANKLE_LAT_{S}",
            "{S}LML", "ANKLE_{S}", "{S}.Ankle"),
  asis = c("{S}ASI", "{S}ASIS", "{S}_ASIS", "{s}.ASIS_study", "{s}_ASIS_study", "{S}.ASIS",
           "{S}_ASI", "{S}_IAS", "{S}IAS", "ASIS_{S}"),
  psis = c("{S}PSI", "{S}PSIS", "{S}_PSIS", "{s}.PSIS_study", "{s}_PSIS_study", "{S}.PSIS",
           "{S}_PSI", "{S}_IPS", "{S}IPS", "PSIS_{S}"),
  hip = c("hip_{side}", "{S}HJC", "{S}_HJC", "{s}_HJC_study"),
  knee = c("{S}KNE", "{S}_KNE", "knee_{side}", "{s}_knee_study", "{s}_knee", "{S}_FLE",
           "{S}FLE", "{S}_LE", "{S}LE", "KNEE_LAT_{S}", "{S}LEP", "KNEE_{S}", "{S}.Knee"),
  shoulder = c("{S}SHO", "{S}_SHO", "shoulder_{side}", "{s}_shoulder_study", "{S}_SAE",
               "{S}SAE", "{S}AC", "SHOULDER_{S}"),
  elbow = c("{S}ELB", "{S}_ELB", "elbow_{side}", "{s}_lelbow_study", "{S}_HLE", "{S}HLE",
            "{S}EP", "ELBOW_{S}"),
  wrist = c("wrist_{side}", "{s}_lwrist_study", "{S}_WRI", "{S}WRI", "{S}WR", "WRIST_{S}"),
  hand = c("{S}FIN", "{S}_FIN", "{S}_HM2", "{S}HM2", "index_{side}", "{S}_HAND")
)

.kuopio_marker_roles <- list(heel = "{S}Foot1", toe = c("{S}Foot2", "{S}Foot3"),
                             ankle = "{S}Tibia6", knee = "{S}Femur6")

.has_kuopio_cluster <- function(x) {
  all(vapply(paste0("Pelvis", seq_len(4L)), function(p) .has_point(x, p), logical(1)))
}

.role_candidates <- function(role, side, kuopio = FALSE) {
  pats <- if (kuopio) .kuopio_marker_roles[[role]] else .marker_roles[[role]]
  S <- if (side == "left") "L" else "R"
  s <- if (side == "left") "l" else "r"
  out <- gsub("{side}", side, gsub("{s}", s, gsub("{S}", S, pats, fixed = TRUE),
                                   fixed = TRUE), fixed = TRUE)
  unique(out)
}

#' Find the point used for an anatomical role
#'
#' gaitR finds heel, toe, pelvis and other landmarks automatically for common
#' marker sets ('Vicon' Plug-in Gait and CGM, 'OpenCap', IOR/CAST style names)
#' and keypoint skeletons. Use this function to check which points are used,
#' and the `markers` arguments of processing functions to override them.
#' Kuopio marker names are also recognised for the heel (`Foot1`), lateral
#' ankle (`Tibia6`), lateral knee (`Femur6`) and forefoot (`Foot2`, then `Foot3`).
#' This fallback requires all four `Pelvis1`--`Pelvis4` cluster labels, and
#' existing conventional marker names take precedence.
#' The dataset reports swapped forefoot labels in some recordings; these are
#' forefoot proxies, not a guaranteed hallux location. Pelvis cluster markers
#' are never relabelled as ASIS, PSIS or anatomical hip centres.
#'
#' @references Kuopio gait dataset, version 1.0.0, marker-location table and
#'   labelling caveats. \doi{10.5281/zenodo.10559504}.
#'
#' @param x A `gait_trial`.
#' @param role One of `"heel"`, `"toe"`, `"ankle"`, `"asis"`, `"psis"`,
#'   `"hip"`, `"knee"`, `"shoulder"`, `"elbow"`, `"wrist"`, `"hand"`.
#' @param side `"left"` or `"right"`.
#' @return The point name, or `NA` if none of the known names is present.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 2)
#' gait_find_marker(tr, "heel", "left")
gait_find_marker <- function(x, role, side = c("left", "right")) {
  side <- match.arg(side)
  if (!role %in% names(.marker_roles)) cli::cli_abort("Unknown role {.val {role}}.")
  point <- .first_present(x, .role_candidates(role, side))
  if (is.na(point) && .has_kuopio_cluster(x))
    point <- .first_present(x, .role_candidates(role, side, kuopio = TRUE))
  point
}

.pelvis_centre <- function(x) {
  # Frame by frame: midpoint of the anterior (ASIS) and of the posterior
  # markers (PSIS, SACR), averaged; a frame with one group missing uses the
  # other, so single missing markers do not leave gaps.
  get <- function(nm) if (is.na(nm)) NULL else gait_point(x, nm)
  asis <- list(get(gait_find_marker(x, "asis", "left")), get(gait_find_marker(x, "asis", "right")))
  post <- list(get(gait_find_marker(x, "psis", "left")), get(gait_find_marker(x, "psis", "right")),
               get(.first_present(x, c("SACR", "SACRUM", "S1"))))
  mid <- function(ms, need_all) {
    ms <- ms[!vapply(ms, is.null, logical(1))]
    if (!length(ms) || (need_all && length(ms) < 2L)) return(NULL)
    # mean over markers, ignoring missing ones (vectorised)
    sum_m <- Reduce(`+`, lapply(ms, function(m) {
      m[is.na(m)] <- 0
      m
    }))
    n_ok <- Reduce(`+`, lapply(ms, function(m) (!is.na(m)) * 1))
    m <- sum_m / n_ok
    if (need_all) m[rowSums(n_ok < length(ms)) > 0, ] <- NA_real_
    m[!is.finite(m)] <- NA_real_
    m
  }
  front <- mid(asis, need_all = TRUE)
  back <- mid(post, need_all = FALSE)
  if (!is.null(front) || !is.null(back)) {
    if (is.null(front)) return(back)
    if (is.null(back)) return(front)
    out <- (front + back) / 2
    only_f <- is.na(out[, 1]) & !is.na(front[, 1])
    only_b <- is.na(out[, 1]) & !is.na(back[, 1])
    out[only_f, ] <- front[only_f, ]
    out[only_b, ] <- back[only_b, ]
    return(out)
  }
  cands <- list(
    .first_present(x, c("mid_hip")),
    c(gait_find_marker(x, "hip", "left"), gait_find_marker(x, "hip", "right"))
  )
  for (cnd in cands) {
    cnd <- cnd[!is.na(cnd)]
    if (length(cnd) %in% c(1L, 2L)) {
      ms <- lapply(cnd, function(p) gait_point(x, p))
      return(Reduce(`+`, ms) / length(ms))
    }
  }
  # The Kuopio Pelvis1--4 markers form a rigid posterior cluster. Its fixed
  # centroid tracks progression but is not an anatomical pelvis/hip centre.
  # Require the same four markers at every usable frame: averaging a changing
  # subset would create artificial displacement when a marker disappears.
  cluster <- paste0("Pelvis", seq_len(4L))
  if (.has_kuopio_cluster(x)) {
    out <- mid(lapply(cluster, function(p) gait_point(x, p)), need_all = TRUE)
    attr(out, "source") <- "pelvis_cluster_centroid"
    return(out)
  }
  cli::cli_abort(c("Could not locate the pelvis.",
                   i = "Expected ASIS/PSIS markers, SACR, mid_hip, hip keypoints or the complete Pelvis1-4 cluster."))
}

#' Laboratory axes of a trial
#'
#' Determines the vertical axis (from the position of the pelvis relative to
#' the feet), the axis of walking progression and whether the trial was
#' recorded on a treadmill (pelvis displacement below 40 cm and below
#' 0.15 m/s on average). For image space
#' trials the vertical axis is `y` (pointing down) and progression is `x`.
#'
#' @param x A `gait_trial`.
#' @return A list with `vertical`, `vertical_sign` (+1 if up is positive),
#'   `progression`, `mediolateral` (axis names `"x"`, `"y"` or `"z"`) and
#'   `treadmill` (logical). `pelvis_source` identifies an explicitly recognised
#'   cluster-centroid fallback when used. Missing usable pelvis observations or
#'   an indeterminate upward direction cause an informative error.
#' @export
#' @examples
#' gait_axes(gait_simulate(n_strides = 2))
gait_axes <- function(x) {
  ax <- c("x", "y", "z")
  if (x$space == "image") {
    return(list(vertical = "y", vertical_sign = -1, progression = "x", mediolateral = "z",
                treadmill = FALSE))
  }
  pel <- .pelvis_centre(x)
  if (!any(stats::complete.cases(pel)))
    cli::cli_abort("Cannot determine gait axes: no finite complete pelvis positions are available.")
  # A recognised label can still contain no observations. Use a foot with
  # overlapping complete positions, preserving the preferred left-side order.
  candidates <- unique(c(gait_find_marker(x, "heel", "left"),
                         gait_find_marker(x, "ankle", "left"),
                         gait_find_marker(x, "heel", "right"),
                         gait_find_marker(x, "ankle", "right")))
  heel <- NA_character_
  foot <- NULL
  paired <- logical(0)
  for (candidate in candidates[!is.na(candidates)]) {
    positions <- gait_point(x, candidate)
    ok <- stats::complete.cases(pel, positions)
    if (any(ok)) {
      heel <- candidate
      foot <- positions
      paired <- ok
      break
    }
  }
  if (!is.na(x$vertical)) {
    v <- x$vertical
    sgn <- if (!is.na(heel)) sign(mean(pel[paired, v] - foot[paired, v])) else 1
  } else if (!is.na(heel)) {
    d <- colMeans(pel[paired, , drop = FALSE] - foot[paired, , drop = FALSE])
    v <- ax[which.max(abs(d))]
    sgn <- sign(d[v])
  } else {
    rng <- apply(pel, 2, function(c) diff(range(c, na.rm = TRUE)))
    v <- ax[which.min(rng)]
    sgn <- 1
  }
  if (length(v) != 1L || !v %in% ax || length(sgn) != 1L ||
      !is.finite(sgn) || sgn == 0)
    cli::cli_abort("Cannot determine an upward axis from the available pelvis and foot positions.")
  hor <- setdiff(ax, v)
  rng <- apply(pel[, hor, drop = FALSE], 2, function(c) diff(range(c, na.rm = TRUE)))
  # Treadmill: the pelvis stays within 40 cm and moves slower than
  # 0.15 m/s on average (short overground windows also cover little distance).
  dur <- gait_n_frames(x) / x$rate
  treadmill <- max(rng) < 400 && max(rng) / dur < 150
  if (treadmill && !is.na(heel)) {
    rel <- foot[, hor, drop = FALSE] - pel[, hor, drop = FALSE]
    rng <- apply(rel, 2, function(c) diff(range(c, na.rm = TRUE)))
  }
  prog <- hor[which.max(rng)]
  out <- list(vertical = v, vertical_sign = unname(sgn), progression = prog,
              mediolateral = setdiff(hor, prog), treadmill = treadmill)
  if (!is.null(attr(pel, "source"))) out$pelvis_source <- attr(pel, "source")
  out
}

#' Detect straight walking passes
#'
#' Splits a trial into passes of steady walking and excludes standing and
#' turning, which are common when participants walk back and forth across a
#' laboratory or in front of a camera. A frame belongs to a pass when the
#' pelvis moves faster than `speed_fraction` of the trial's typical speed and
#' the walking direction stays the same for at least `min_duration` seconds.
#' Treadmill trials form a single pass.
#'
#' @param x A `gait_trial`.
#' @param speed_fraction Fraction of the 90th percentile pelvis speed below
#'   which frames are treated as standing or turning.
#' @param min_duration Shortest pass in seconds.
#' @return A tibble with one row per frame: `frame`, `time`, `pass` (integer,
#'   `NA` outside passes) and `direction` (+1 or -1 along the progression axis).
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 4, passes = 2)
#' p <- gait_passes(tr)
#' table(p$pass, useNA = "ifany")
gait_passes <- function(x, speed_fraction = 0.3, min_duration = 0.8) {
  ax <- gait_axes(x)
  n <- gait_n_frames(x)
  pel <- .pelvis_centre(x)
  if (ax$treadmill) {
    heel <- gait_find_marker(x, "heel", "left")
    dir <- 1
    if (!is.na(heel)) {
      rel <- .na_interp(gait_point(x, heel)[, ax$progression] - pel[, ax$progression])
      dir <- -sign(stats::median(.deriv(rel, 1 / x$rate)))
    }
    return(tibble::tibble(frame = seq_len(n), time = gait_time(x), pass = 1L,
                          direction = rep(dir, n)))
  }
  p <- .na_interp(pel[, ax$progression])
  vel <- .deriv(.smooth(p, max(3L, round(x$rate / 10))), 1 / x$rate)
  vel <- .smooth(vel, max(3L, round(x$rate / 5)))
  spd <- abs(vel)
  thr <- speed_fraction * stats::quantile(spd, 0.9, na.rm = TRUE)
  dir <- sign(vel)
  dir[!(spd > thr)] <- 0
  r <- rle(dir)
  keep <- r$values != 0 & r$lengths >= round(min_duration * x$rate)
  pass_id <- rep(NA_integer_, length(r$values))
  pass_id[keep] <- seq_len(sum(keep))
  pass <- rep(pass_id, r$lengths)
  tibble::tibble(frame = seq_len(n), time = gait_time(x), pass = pass,
                 direction = ifelse(is.na(pass), NA_real_, dir))
}

# ---- numeric helpers ---------------------------------------------------------------

.na_interp <- function(v) {
  v <- as.numeric(v)
  ok <- which(is.finite(v))
  if (!length(ok)) return(v)
  if (length(ok) == 1L) return(rep(v[ok], length(v)))
  stats::approx(ok, v[ok], xout = seq_along(v), rule = 2)$y
}

.smooth <- function(v, k = 5L) {
  v <- .na_interp(v)
  n <- length(v)
  if (k <= 1L || n < 3L) return(v)
  if (k %% 2L == 0L) k <- k + 1L
  h <- k %/% 2L
  vp <- c(rep(v[1], h), v, rep(v[n], h))
  cs <- cumsum(c(0, vp))
  (cs[(k + 1L):(n + k)] - cs[1:n]) / k
}

.deriv <- function(v, dt = 1) {
  n <- length(v)
  if (n < 3L) return(rep(0, n))
  d <- numeric(n)
  d[2:(n - 1L)] <- (v[3:n] - v[1:(n - 2L)]) / (2 * dt)
  d[1] <- d[2]
  d[n] <- d[n - 1L]
  d
}

.find_peaks <- function(v, min_dist, mask = NULL, prominence = 0) {
  n <- length(v)
  if (n < 3L) return(integer(0))
  if (is.null(mask)) mask <- rep(TRUE, n)
  cand <- which(v[2:(n - 1L)] > v[1:(n - 2L)] & v[2:(n - 1L)] >= v[3:n]) + 1L
  # Ignore extremes at the edges of the masked region (start and end of a
  # pass): they reflect the cut, not a gait event.
  inner <- mask & c(FALSE, FALSE, mask[seq_len(n - 2L)]) & c(mask[-(1:2)], FALSE, FALSE)
  cand <- cand[inner[cand] & is.finite(v[cand])]
  if (prominence > 0 && length(cand)) {
    w <- max(1L, min_dist)
    prom <- vapply(cand, function(i) {
      lo <- max(1L, i - w)
      hi <- min(n, i + w)
      v[i] - max(min(v[lo:i], na.rm = TRUE), min(v[i:hi], na.rm = TRUE))
    }, numeric(1))
    cand <- cand[prom >= prominence]
  }
  if (!length(cand)) return(integer(0))
  cand <- cand[order(v[cand], decreasing = TRUE)]
  keep <- integer(0)
  for (p in cand) if (all(abs(p - keep) >= min_dist)) keep <- c(keep, p)
  sort(keep)
}

.refine_peak <- function(v, i) {
  if (i <= 1L || i >= length(v)) return(i)
  a <- v[i - 1L]
  b <- v[i]
  c <- v[i + 1L]
  den <- a - 2 * b + c
  if (!is.finite(den) || den == 0) return(i)
  i + max(-0.5, min(0.5, 0.5 * (a - c) / den))
}
