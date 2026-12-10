#' Detect gait events from kinematics
#'
#' Detects foot strike (initial contact) and foot off (toe off) for each side
#' from marker or keypoint trajectories. Detection is restricted to walking
#' passes (see [gait_passes()]), so standing and turning do not create false
#' events.
#'
#' Methods:
#'
#' * `"velocity"` (default): foot strike is the first frame in which the
#'   sagittal speed of the heel falls below `threshold` times the walking
#'   speed (after Ghoussayni et al. 2004), searched around the Zeni estimate;
#'   sub-frame refinement requires adjacent finite heel observations that
#'   bracket the threshold. A search window already below threshold uses its
#'   first observed qualifying sample. Foot off follows Zeni. On a treadmill (see [gait_axes()]) the heel
#'   does not come to rest in the laboratory; the method then works on the
#'   trial with the belt movement added back
#'   ([gait_treadmill_to_overground()]), with a message. On 50 adults walking overground at five speeds
#'   (Schreiber and Moissenet 2019; threshold chosen on 25, tested on the other
#'   25) foot strike had a bias of +4 ms and a mean absolute error of 10 ms at
#'   self-selected speed, against -37 ms and 37 ms for Zeni. See
#'   `validation/README.md` in the source repository.
#' * `"zeni"` (Zeni et al. 2008): foot strike at the most anterior
#'   position of the heel relative to the pelvis, foot off at the most
#'   posterior position of the toe, along the walking direction. Works for 3D
#'   data, treadmill walking and sagittal-view video. Detects foot strike
#'   systematically early in overground walking (about 30 to 40 ms at normal
#'   speed, more when walking slowly).
#' * `"oconnor"` (foot velocity algorithm, O'Connor et al. 2007): foot strike
#'   at the trough of the vertical velocity of the foot centre (midpoint of
#'   heel and toe) before it comes to rest, foot off at the peak vertical
#'   velocity. Needs 3D data or sagittal video.
#' * `"frontal"`: for frontal-view video, where the walking direction points
#'   into the camera. Foot strike is the end of the downward movement of the
#'   heel in the image, foot off the start of the upward movement of the toe.
#'   Experimental; validate against a reference system before use.
#'
#' All methods lose accuracy at very slow walking (below about 0.4 m/s).
#'
#' Events detected by an earlier call (with any method) are replaced, so the
#' algorithm events of a trial always come from one method; to compare
#' methods, run them on copies of the trial. Events read from the file and
#' derived from force plates are kept unless `replace = TRUE`.
#'
#' @param x A `gait_trial`.
#' @param method Detection method.
#' @param sides Sides to process.
#' @param markers Optional named list overriding the automatic choice of
#'   points, with elements `heel_left`, `heel_right`, `toe_left`, `toe_right`.
#' @param min_stride_time Shortest plausible stride in seconds; events of the
#'   same type on the same side are at least 0.5 times this far apart.
#' @param replace Remove all existing events (including those from the file)
#'   first.
#' @param threshold For `method = "velocity"`: heel speed at foot strike as a
#'   fraction of the walking speed (values below 5), or as an absolute speed
#'   in mm/s (values of 5 and above).
#' @param ... Passed to [gait_passes()].
#' @return The `gait_trial` with events (`source = "algorithm"`).
#' @references
#' Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
#' determining gait events during treadmill and overground walking using
#' kinematic data. *Gait & Posture* 27(4):710-714.
#' \doi{10.1016/j.gaitpost.2007.07.007}
#'
#' Ghoussayni S, Stevens C, Durham S, Ewins D (2004). Assessment and
#' validation of a simple automated method for the detection of gait events
#' and intervals. *Gait & Posture* 20(3):266-272.
#' \doi{10.1016/j.gaitpost.2003.10.001}
#'
#' Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at
#' different walking speeds established on injury-free adult participants.
#' *Scientific Data* 6:111. \doi{10.1038/s41597-019-0124-4}
#'
#' O'Connor CM, Thorpe SK, O'Malley MJ, Vaughan CL (2007). Automatic
#' detection of gait events using kinematic data. *Gait & Posture*
#' 25(3):469-474. \doi{10.1016/j.gaitpost.2006.05.016}
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 5)
#' tr <- gait_detect_events(tr)
#' tr$events
gait_detect_events <- function(x, method = c("velocity", "zeni", "oconnor", "frontal"),
                               sides = c("left", "right"), markers = NULL,
                               min_stride_time = 0.7, replace = FALSE, threshold = 0.35,
                               ...) {
  method <- match.arg(method)
  sides <- match.arg(sides, several.ok = TRUE)
  passes <- gait_passes(x, ...)
  ax <- gait_axes(x)
  pel <- .pelvis_centre(x)
  # On a treadmill the stance foot moves with the belt and never comes to rest
  # in the laboratory: the velocity method works on the trial with the belt
  # movement added back (gait_treadmill_to_overground()); event times do not
  # change.
  xs <- x
  if (method == "velocity" && isTRUE(ax$treadmill)) {
    ov <- tryCatch(gait_treadmill_to_overground(x), error = function(e) NULL)
    if (is.null(ov)) {
      cli::cli_inform(c("i" = "Treadmill walking with unknown belt speed: using the {.val zeni}
        method instead of {.val velocity}."))
      method <- "zeni"
    } else {
      cli::cli_inform(c("i" = "Treadmill walking: belt speed {round(ov$meta$treadmill_speed, 2)} m/s
        added back for the {.val velocity} method."))
      xs <- ov
      passes <- gait_passes(xs, ...)
      ax <- gait_axes(xs)
      pel <- .pelvis_centre(xs)
    }
  }
  out <- list()
  for (side in sides) {
    heel <- markers[[paste0("heel_", side)]] %||% gait_find_marker(x, "heel", side)
    toe <- markers[[paste0("toe_", side)]] %||% gait_find_marker(x, "toe", side)
    if (is.na(heel) || is.na(toe)) {
      cli::cli_warn("No heel or toe point found for the {side} side; skipped.")
      next
    }
    h <- gait_point(xs, heel)
    t <- gait_point(xs, toe)
    ev <- switch(method,
      zeni = .events_zeni(h, t, pel, ax, passes, x$rate, min_stride_time),
      velocity = .events_velocity(h, t, pel, ax, passes, x$rate, min_stride_time,
                                  threshold),
      oconnor = .events_oconnor(h, t, ax, passes, x$rate, min_stride_time),
      frontal = .events_frontal(h, t, passes, x$rate, min_stride_time)
    )
    if (nrow(ev)) {
      ev$side <- side
      out[[side]] <- ev
    }
  }
  new <- if (length(out)) do.call(rbind, out) else NULL
  old <- x$events
  if (replace) {
    old <- .empty_events()
  } else {
    old <- old[!(old$source == "algorithm" & old$side %in% sides), ]
  }
  if (!is.null(new)) {
    new_ev <- tibble::tibble(side = new$side, type = new$type,
                             time = x$start_time + (new$index - 1) / x$rate,
                             frame = as.integer(round(new$index)), source = "algorithm",
                             method = method)
    old <- rbind(old, new_ev)
  }
  x$events <- old[order(old$time), ]
  x$cycles <- .empty_cycles()
  n_new <- if (is.null(new)) 0L else nrow(new)
  .log_step(x, "detect_events", sprintf("method = %s, sides = %s, events = %d",
                                        method, paste(sides, collapse = "/"), n_new))
}

.pass_mask <- function(passes) !is.na(passes$pass)

.events_df <- function(fs, fo) {
  data.frame(type = c(rep("foot_strike", length(fs)), rep("foot_off", length(fo))),
             index = c(fs, fo), stringsAsFactors = FALSE)
}

.events_zeni <- function(h, t, pel, ax, passes, rate, min_stride_time) {
  pa <- ax$progression
  dir <- passes$direction
  dir[is.na(dir)] <- 0
  k <- max(3L, round(rate / 25))
  heel_rel <- .smooth(h[, pa] - pel[, pa], k) * dir
  toe_rel <- .smooth(t[, pa] - pel[, pa], k) * dir
  mask <- .pass_mask(passes) & is.finite(h[, pa]) & is.finite(t[, pa])
  md <- max(2L, round(0.5 * min_stride_time * rate))
  amp <- stats::quantile(abs(heel_rel[mask]), 0.9, na.rm = TRUE)
  prom <- if (is.finite(amp)) 0.2 * amp else 0
  fs <- .find_peaks(heel_rel, md, mask, prominence = prom)
  fo <- .find_peaks(-toe_rel, md, mask, prominence = prom)
  fs <- vapply(fs, function(i) .refine_peak(heel_rel, i), numeric(1))
  fo <- vapply(fo, function(i) .refine_peak(-toe_rel, i), numeric(1))
  .events_df(fs, fo)
}

# Foot velocity refinement (after Ghoussayni et al. 2004): Zeni events give
# the search windows; foot strike is the first frame in which the sagittal
# heel speed falls below `threshold` times the walking speed (interpolated
# between frames). Foot off is kept from the Zeni method, which agreed better
# with force plates in the validation.
.events_velocity <- function(h, t, pel, ax, passes, rate, min_stride_time, threshold) {
  z <- .events_zeni(h, t, pel, ax, passes, rate, min_stride_time)
  pa <- ax$progression
  va <- ax$vertical
  k <- max(3L, round(rate / 25))
  sp <- function(m) {
    vx <- .deriv(.smooth(m[, pa], k), 1 / rate)
    vz <- .deriv(.smooth(m[, va], k), 1 / rate)
    sqrt(vx^2 + vz^2)
  }
  hs <- sp(h)
  hs[!is.finite(h[, pa]) | !is.finite(h[, va])] <- NA_real_
  pv <- abs(.deriv(.smooth(pel[, pa], k), 1 / rate))
  mask <- .pass_mask(passes)
  walk <- stats::median(pv[mask], na.rm = TRUE)
  if (!is.finite(walk) || walk <= 0) {
    cli::cli_inform(c("i" = "No forward movement of the pelvis: foot strike from the
      {.val zeni} method."))
    return(z)
  }
  thr <- if (threshold < 5) threshold * walk else threshold
  n <- length(hs)
  w_before <- round(0.10 * rate)
  w_after <- round(0.25 * rate)
  refine <- function(i) {
    i0 <- floor(i)
    idx <- max(1L, i0 - w_before):min(n, i0 + w_after)
    hit <- idx[which(is.finite(hs[idx]) & hs[idx] < thr)]
    if (!length(hit)) return(NA_real_)
    j <- hit[1]
    if (j > 1L && is.finite(hs[j - 1L]) && hs[j - 1L] >= thr) {
      j <- j - 1 + (hs[j - 1L] - thr) / (hs[j - 1L] - hs[j])
    }
    max(1, j)
  }
  fs <- z$type == "foot_strike"
  if (any(fs)) z$index[fs] <- vapply(z$index[fs], refine, numeric(1))
  z[is.finite(z$index), , drop = FALSE]
}

.events_oconnor <- function(h, t, ax, passes, rate, min_stride_time) {
  va <- ax$vertical
  fc <- (h[, va] + t[, va]) / 2 * ax$vertical_sign
  fc <- .smooth(fc, max(3L, round(rate / 25)))
  vz <- .smooth(.deriv(fc, 1 / rate), max(3L, round(rate / 25)))
  mask <- .pass_mask(passes) & is.finite(fc)
  md <- max(2L, round(0.5 * min_stride_time * rate))
  amp <- stats::quantile(abs(vz[mask]), 0.95, na.rm = TRUE)
  rng <- stats::quantile(fc[mask], c(0.02, 0.98), na.rm = TRUE)
  low <- fc < rng[[1]] + 0.6 * (rng[[2]] - rng[[1]])
  fs <- .find_peaks(-vz, md, mask & low, prominence = 0.3 * amp)
  fo <- .find_peaks(vz, md, mask, prominence = 0.3 * amp)
  fs <- vapply(fs, function(i) .refine_peak(-vz, i), numeric(1))
  fo <- vapply(fo, function(i) .refine_peak(vz, i), numeric(1))
  .events_df(fs, fo)
}

.events_frontal <- function(h, t, passes, rate, min_stride_time) {
  k <- max(3L, round(rate / 10))
  hy <- .smooth(h[, "y"], k)
  ty <- .smooth(t[, "y"], k)
  vh <- .deriv(hy, 1 / rate)
  vt <- .deriv(ty, 1 / rate)
  mask <- .pass_mask(passes) & is.finite(hy)
  md <- max(2L, round(0.5 * min_stride_time * rate))
  sh <- stats::quantile(abs(vh[mask]), 0.9, na.rm = TRUE)
  down <- which(vh[-length(vh)] > 0.15 * sh & vh[-1] <= 0.15 * sh) + 1L
  up <- which(vt[-length(vt)] > -0.15 * sh & vt[-1] <= -0.15 * sh) + 1L
  thin <- function(idx) {
    idx <- idx[mask[idx]]
    keep <- integer(0)
    for (i in idx) if (!length(keep) || i - keep[length(keep)] >= md) keep <- c(keep, i)
    keep
  }
  .events_df(thin(down), thin(up))
}

#' Segment gait cycles
#'
#' Builds gait cycles (strides) from consecutive foot strikes of the same side
#' and checks each cycle: it must lie within one walking pass, its duration
#' must lie within `stride_time` (seconds), and it must contain exactly one
#' foot off of the same side. A missed foot strike merges two strides into one
#' cycle; such cycles are recognised by two opposite-side foot strikes or foot
#' offs inside (`reason` `"opposite_events"`) or by a duration above 1.5 times
#' the median of the other valid cycles of that side (`"long"`, with at least
#' three cycles).
#' Opposite-side foot off and foot strike within the cycle are recorded when
#' present; they are needed for double support and step parameters.
#'
#' @param x A `gait_trial` with events (see [gait_detect_events()]).
#' @param stride_time Plausible range of stride durations in seconds.
#' @param source Which events to use: `"auto"` takes the first available of
#'   algorithm, file, force-plate and user events; or name one of them. The
#'   choice is stored in the column `source` and used by
#'   [gait_spatiotemporal()].
#' @param ... Passed to [gait_passes()].
#' @return The `gait_trial` with `x$cycles` filled. When force-plate events
#'   are present (see [gait_events_forceplate()]), the column `force_plate`
#'   marks cycles whose foot strike lies within 50 ms of a clean plate contact
#'   of the same foot. Joint moments and powers of inverse-dynamics models such
#'   as 'Plug-in Gait' are only meaningful in those cycles.
#' @export
#' @examples
#' tr <- gait_detect_events(gait_simulate(n_strides = 5))
#' tr <- gait_cycles(tr)
#' tr$cycles
gait_cycles <- function(x, stride_time = c(0.6, 2.5),
                        source = c("auto", "algorithm", "file", "forceplate", "user"), ...) {
  source <- match.arg(source)
  ev <- x$events
  if (source == "auto") {
    have <- intersect(c("algorithm", "file", "forceplate", "user"), ev$source)
    source <- if (length(have)) have[1] else "algorithm"
  }
  ev <- ev[ev$source == source & ev$type %in% c("foot_strike", "foot_off"), ]
  if (!nrow(ev)) {
    cli::cli_abort(c("No foot strike/foot off events from source {.val {source}}.",
                     i = "Run {.fn gait_detect_events} or choose another {.arg source}."))
  }
  passes <- tryCatch(gait_passes(x, ...), error = function(e) NULL)
  pass_at <- function(tm) {
    if (is.null(passes)) return(1L)
    f <- pmin(pmax(.time_to_frame(x, tm), 1L), gait_n_frames(x))
    passes$pass[f]
  }
  rows <- list()
  for (side in c("left", "right")) {
    opp <- if (side == "left") "right" else "left"
    fs <- sort(ev$time[ev$side == side & ev$type == "foot_strike"])
    fo <- sort(ev$time[ev$side == side & ev$type == "foot_off"])
    ofo <- sort(ev$time[ev$side == opp & ev$type == "foot_off"])
    ofs <- sort(ev$time[ev$side == opp & ev$type == "foot_strike"])
    if (length(fs) < 2L) next
    for (k in seq_len(length(fs) - 1L)) {
      a <- fs[k]
      b <- fs[k + 1L]
      inside <- function(v) v[v > a & v < b]
      f_off <- inside(fo)
      reason <- character(0)
      if (b - a < stride_time[1] || b - a > stride_time[2]) reason <- c(reason, "duration")
      if (length(f_off) != 1L) reason <- c(reason, "foot_off")
      pa <- pass_at(a)
      pb <- pass_at(b)
      if (is.na(pa) || is.na(pb) || pa != pb) reason <- c(reason, "pass")
      o_off <- inside(ofo)
      o_fs <- inside(ofs)
      # two opposite foot strikes (or foot offs) inside: a foot strike of
      # this side was missed and two strides merged
      if (length(o_fs) > 1L || length(o_off) > 1L) reason <- c(reason, "opposite_events")
      rows[[length(rows) + 1L]] <- tibble::tibble(
        side = side, cycle = NA_integer_, start_time = a, end_time = b,
        foot_off_time = if (length(f_off)) f_off[1] else NA_real_,
        opposite_foot_off_time = if (length(o_off)) o_off[1] else NA_real_,
        opposite_foot_strike_time = if (length(o_fs)) o_fs[1] else NA_real_,
        valid = !length(reason), reason = paste(reason, collapse = ", "))
    }
  }
  cyc <- if (length(rows)) do.call(rbind, rows) else .empty_cycles()
  # a cycle much longer than the other cycles of the same side also points to
  # a missed foot strike
  if (nrow(cyc)) {
    for (sd in unique(cyc$side)) {
      k <- cyc$side == sd & cyc$valid
      if (sum(k) < 3L) next
      dur <- cyc$end_time - cyc$start_time
      long <- k & dur > 1.5 * stats::median(dur[k])
      cyc$reason[long] <- ifelse(nzchar(cyc$reason[long]), paste(cyc$reason[long], "long", sep = ", "),
                                 "long")
      cyc$valid[long] <- FALSE
    }
  }
  if (nrow(cyc)) {
    cyc <- cyc[order(cyc$side, cyc$start_time), ]
    cyc$cycle <- stats::ave(seq_len(nrow(cyc)), cyc$side, FUN = seq_along)
  }
  fp <- x$events[x$events$source == "forceplate" & x$events$type == "foot_strike", ]
  if (nrow(fp) && nrow(cyc)) {
    cyc$force_plate <- vapply(seq_len(nrow(cyc)), function(i)
      any(fp$side == cyc$side[i] & abs(fp$time - cyc$start_time[i]) < 0.05), logical(1))
  }
  cyc$source <- rep(source, nrow(cyc))
  x$cycles <- cyc
  .log_step(x, "cycles", sprintf("source = %s, cycles = %d, valid = %d", source, nrow(cyc),
                                 sum(cyc$valid)))
}

#' Time-normalise variables over gait cycles
#'
#' Resamples variables to `n` points from 0 to 100 % of each valid gait cycle.
#' Points with a side prefix or suffix (`LHipAngles`, `hip_flexion_r`,
#' `knee_left`) are normalised over cycles of their own side; other variables
#' over the cycles of both sides.
#'
#' @param x A `gait_trial` with cycles (see [gait_cycles()]).
#' @param variables Names of points or signals. By default all points of type
#'   angle, moment, power and force, and all signals.
#' @param n Number of samples per cycle (101 gives 1 % steps).
#' @param include_invalid Also normalise cycles flagged as invalid.
#' @param max_gap Longest run of missing frames inside a cycle that is still
#'   bridged by interpolation. Curves with a longer gap, with missing data at
#'   the start or end of the cycle, or with less than 90 % of samples are
#'   returned as `NA` (fill short gaps first with [gait_fill_gaps()]).
#' @return A tibble with columns `variable`, `component` (`x`, `y`, `z` or
#'   `value` for signals), `side`, `cycle`, `percent` and `value`.
#' @export
#' @examples
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5)))
#' nd <- gait_normalise(tr)
#' head(nd)
gait_normalise <- function(x, variables = NULL, n = 101L, include_invalid = FALSE,
                           max_gap = 5L) {
  cyc <- x$cycles
  if (!nrow(cyc)) cli::cli_abort("No cycles; run {.fn gait_cycles} first.")
  if (!include_invalid) cyc <- cyc[cyc$valid, ]
  if (!nrow(cyc)) cli::cli_abort("No valid cycles to normalise.")
  pnames <- gait_point_names(x)
  snames <- if (is.null(x$signals)) character(0) else colnames(x$signals)
  if (is.null(variables)) {
    variables <- c(gait_point_names(x, c("angle", "moment", "power", "force")), snames)
  }
  tt <- gait_time(x)
  pct <- seq(0, 100, length.out = n)
  out <- list()
  n_gappy <- 0L
  for (v in variables) {
    vside <- .variable_side(v)
    cc <- if (is.na(vside)) cyc else cyc[cyc$side == vside, ]
    if (!nrow(cc)) next
    if (v %in% pnames) {
      m <- gait_point(x, v)
      comps <- c("x", "y", "z")
    } else if (v %in% snames) {
      m <- matrix(x$signals[, v], ncol = 1L, dimnames = list(NULL, "value"))
      comps <- "value"
    } else {
      cli::cli_warn("Variable {.val {v}} not found; skipped.")
      next
    }
    for (j in seq_len(nrow(cc))) {
      sel <- tt >= cc$start_time[j] - 0.5 / x$rate & tt <= cc$end_time[j] + 0.5 / x$rate
      ts <- (tt[sel] - cc$start_time[j]) / (cc$end_time[j] - cc$start_time[j]) * 100
      for (ci in seq_along(comps)) {
        y <- m[sel, ci]
        val <- if (.curve_complete(y, max_gap)) {
          stats::approx(ts, y, xout = pct, rule = 2)$y
        } else {
          if (any(is.finite(y))) n_gappy <- n_gappy + 1L
          rep(NA_real_, n)
        }
        out[[length(out) + 1L]] <- tibble::tibble(variable = v, component = comps[ci],
                                                  side = cc$side[j], cycle = cc$cycle[j],
                                                  percent = pct, value = val)
      }
    }
  }
  if (!length(out)) cli::cli_abort("Nothing to normalise.")
  if (n_gappy > 0L) {
    cli::cli_inform(c("i" = "{n_gappy} curve{?s} with missing data at the cycle ends, a gap
      longer than {max_gap} frame{?s} or less than 90% of samples set to {.val NA}.",
      " " = "Fill short gaps first with {.fn gait_fill_gaps}."))
  }
  do.call(rbind, out)
}

# A cycle curve can be interpolated when both ends are present, no internal
# gap exceeds `max_gap` frames and at least 90 % of samples are present.
.curve_complete <- function(y, max_gap) {
  ok <- is.finite(y)
  n <- length(y)
  if (n < 3L || !ok[1] || !ok[n] || mean(ok) < 0.9) return(FALSE)
  if (all(ok)) return(TRUE)
  r <- rle(ok)
  max(r$lengths[!r$values]) <= max_gap
}

# Side markers in point and variable names: Plug-in Gait prefixes (LKNE,
# LKneeAngles), ISB and OpenSim prefixes and suffixes (L_IAS, hip_flexion_l),
# keypoint names (knee_left, left_knee) and infixes (knee_left_angle).
.side_patterns <- list(
  left = c("^L(?=[A-Z])", "^L_", "^l_", "^left_", "^Left_?(?=[A-Z])", "_l$", "_L$",
           "_left$", "_left(?=_)", "(?<=[a-z])Left$"),
  right = c("^R(?=[A-Z])", "^R_", "^r_", "^right_", "^Right_?(?=[A-Z])", "_r$", "_R$",
            "_right$", "_right(?=_)", "(?<=[a-z])Right$")
)

.variable_side <- function(v) {
  for (s in names(.side_patterns)) {
    if (any(vapply(.side_patterns[[s]], grepl, logical(1), x = v, perl = TRUE))) return(s)
  }
  NA_character_
}

# The name without its side marker (for pairing left and right).
.strip_side <- function(v) {
  side <- .variable_side(v)
  if (is.na(side)) return(v)
  for (pat in .side_patterns[[side]]) if (grepl(pat, v, perl = TRUE)) return(sub(pat, "", v, perl = TRUE))
  v
}
