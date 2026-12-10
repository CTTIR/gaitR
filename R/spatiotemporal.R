#' Spatiotemporal gait parameters
#'
#' Computes temporal and spatial parameters for every valid gait cycle.
#' Spatial parameters use the heel position at foot strike in the horizontal
#' plane. The walking direction of each stride is the line between the two
#' foot strikes of the same foot, so the results do not depend on how the
#' walkway is aligned with the laboratory axes. They need 3D data; on a
#' treadmill (see [gait_axes()]) the belt movement is added back with
#' [gait_treadmill_to_overground()], from `treadmill_speed` when given and
#' otherwise from the estimated belt speed. For image space trials only
#' temporal parameters are returned.
#'
#' Definitions per cycle of side S (starting with foot strike of S):
#'
#' * stride time: time between consecutive foot strikes of S;
#' * cadence: 120 / stride time (steps per minute);
#' * stance and swing: foot off of S as percentage of the cycle;
#' * double support: initial (foot strike of S to foot off of the other side)
#'   plus terminal (foot strike of the other side to foot off of S), in percent;
#' * step time: time from the preceding foot strike of the other side to the
#'   foot strike of S;
#' * stride length: horizontal distance of S's heel between its consecutive
#'   foot strikes; speed = stride length / stride time;
#' * step length and step width: distance along and perpendicular to the
#'   stride line of S between the other heel at its preceding foot strike and
#'   S's heel at foot strike.
#'
#' 'Vicon Nexus' uses the toe marker and counts the step from the opposite
#' foot strike inside the cycle; pass `markers = list(heel_left = "LTOE",
#' heel_right = "RTOE")` to reproduce its lengths and widths. The first cycle
#' of a side has no step time when no opposite foot strike precedes it.
#'
#' @param x A `gait_trial` with cycles (see [gait_cycles()]).
#' @param treadmill_speed Belt speed in m/s for treadmill trials, or `NULL` to
#'   estimate it.
#' @param markers Optional named list with `heel_left`, `heel_right`.
#' @return A tibble with one row per valid cycle. Times in seconds, lengths in
#'   metres, speed in m/s, cadence in steps/min, phases in percent of the
#'   cycle.
#' @seealso [gait_spatiotemporal_summary()]
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 6, speed = 1.3)
#' tr <- gait_cycles(gait_detect_events(tr))
#' st <- gait_spatiotemporal(tr)
#' gait_spatiotemporal_summary(st)
gait_spatiotemporal <- function(x, treadmill_speed = NULL, markers = NULL) {
  validate_gait_trial(x)
  cyc <- x$cycles
  if (!nrow(cyc)) cli::cli_abort("No cycles; run {.fn gait_cycles} first or check the events.")
  cyc <- cyc[cyc$valid, ]
  if (!nrow(cyc)) {
    cli::cli_abort(c("None of the {nrow(x$cycles)} cycles is valid.",
                     i = "See {.code x$cycles$reason}."))
  }
  ev <- x$events[x$events$type == "foot_strike", ]
  src <- if ("source" %in% names(cyc)) cyc$source[1] else
    if (any(ev$source == "algorithm")) "algorithm" else unique(ev$source)[1]
  ev <- ev[ev$source == src, ]
  lab <- x$space == "lab"
  ax <- if (lab) gait_axes(x) else NULL
  # On a treadmill, lengths and speed come from the trial with the belt
  # movement added back (gait_treadmill_to_overground()).
  xp <- x
  if (lab && isTRUE(ax$treadmill)) {
    ov <- tryCatch(gait_treadmill_to_overground(x, speed = treadmill_speed),
                   error = function(e) NULL)
    if (!is.null(ov)) {
      xp <- ov
      ax <- gait_axes(xp)
    }
  }
  passes <- if (lab) gait_passes(xp) else NULL
  heel <- list()
  if (lab) for (s in c("left", "right")) {
    nm <- markers[[paste0("heel_", s)]] %||% gait_find_marker(x, "heel", s)
    heel[[s]] <- if (is.na(nm)) NULL else gait_point(xp, nm)
  }
  # position at an event time, interpolated between the two frames around it;
  # NA when either is missing (never across a marker gap)
  at <- function(m, tm) {
    f <- (tm - x$start_time) * x$rate + 1
    i0 <- floor(f)
    if (!is.finite(f) || i0 < 1L || i0 > nrow(m)) return(rep(NA_real_, ncol(m)))
    i1 <- min(i0 + 1L, nrow(m))
    w <- f - i0
    v <- (1 - w) * m[i0, ] + w * m[i1, ]
    v[!is.finite(m[i0, ]) | !is.finite(m[i1, ])] <- NA_real_
    unname(v)
  }
  rows <- lapply(seq_len(nrow(cyc)), function(i) {
    cc <- cyc[i, ]
    s <- cc$side
    o <- if (s == "left") "right" else "left"
    st <- cc$end_time - cc$start_time
    prev_ofs <- ev$time[ev$side == o & ev$time < cc$start_time]
    prev_ofs <- if (length(prev_ofs)) max(prev_ofs) else NA_real_
    step_time <- cc$start_time - prev_ofs
    if (is.finite(step_time) && step_time > st) step_time <- NA_real_
    ds <- ((cc$opposite_foot_off_time - cc$start_time) +
             (cc$foot_off_time - cc$opposite_foot_strike_time)) / st * 100
    stride_len <- step_len <- step_wid <- NA_real_
    if (lab && !is.null(heel[[s]])) {
      f0 <- min(max(1L, .time_to_frame(x, cc$start_time)), gait_n_frames(x))
      d <- passes$direction[f0]
      if (!ax$treadmill && is.finite(d)) {
        h0 <- at(heel[[s]], cc$start_time)
        h1 <- at(heel[[s]], cc$end_time)
        names(h0) <- names(h1) <- c("x", "y", "z")
        hp <- c(ax$progression, ax$mediolateral)
        v <- (h1 - h0)[hp]
        stride_len <- sqrt(sum(v^2)) / 1000
        if (is.finite(stride_len) && stride_len > 0 && is.finite(step_time) &&
            !is.null(heel[[o]])) {
          u <- v / sqrt(sum(v^2))
          ho <- at(heel[[o]], prev_ofs)
          names(ho) <- c("x", "y", "z")
          w <- (h0 - ho)[hp]
          step_len <- sum(w * u) / 1000
          step_wid <- abs(w[1] * u[2] - w[2] * u[1]) / 1000
        }
      }
    }
    tibble::tibble(
      side = s, cycle = cc$cycle, start_time = cc$start_time,
      stride_time = st, step_time = step_time, cadence = 120 / st,
      stance_pct = (cc$foot_off_time - cc$start_time) / st * 100,
      swing_pct = 100 - (cc$foot_off_time - cc$start_time) / st * 100,
      double_support_pct = ds,
      stride_length = unname(stride_len), step_length = unname(step_len),
      step_width = unname(step_wid), speed = unname(stride_len) / st
    )
  })
  if (!length(rows)) cli::cli_abort("No valid cycles.")
  do.call(rbind, rows)
}

#' Summarise spatiotemporal parameters
#'
#' @param st Output of [gait_spatiotemporal()].
#' @return A tibble with one row per parameter and side (`"left"`, `"right"`,
#'   `"both"`): `n`, `mean`, `sd`, coefficient of variation `cv` (percent) and,
#'   for the rows of side `"both"`, the symmetry index
#'   `100 * (left - right) / (0.5 * (left + right))`.
#' @export
gait_spatiotemporal_summary <- function(st) {
  pars <- c("stride_time", "step_time", "cadence", "stance_pct", "swing_pct",
            "double_support_pct", "stride_length", "step_length", "step_width", "speed")
  pars <- intersect(pars, names(st))
  out <- list()
  for (p in pars) {
    for (s in c("left", "right", "both")) {
      v <- if (s == "both") st[[p]] else st[[p]][st$side == s]
      v <- v[is.finite(v)]
      m <- if (length(v)) mean(v) else NA_real_
      sdv <- if (length(v) > 1L) stats::sd(v) else NA_real_
      si <- NA_real_
      if (s == "both") {
        l <- mean(st[[p]][st$side == "left"], na.rm = TRUE)
        r <- mean(st[[p]][st$side == "right"], na.rm = TRUE)
        si <- 100 * (l - r) / (0.5 * (l + r))
      }
      out[[length(out) + 1L]] <- tibble::tibble(parameter = p, side = s, n = length(v),
                                                mean = m, sd = sdv, cv = 100 * sdv / m,
                                                symmetry_index = si)
    }
  }
  do.call(rbind, out)
}
