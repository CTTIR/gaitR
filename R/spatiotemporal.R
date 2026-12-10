#' Spatiotemporal gait parameters
#'
#' Computes temporal and spatial parameters for every valid gait cycle.
#' Spatial parameters use the heel position at foot strike, measured along the
#' walking direction (lengths) and perpendicular to it (width). They need 3D
#' data walked over ground; for treadmill trials pass `treadmill_speed`, for
#' image space trials only temporal parameters are returned.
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
#' * stride length: progression of S's heel between its consecutive foot
#'   strikes; speed = stride length / stride time;
#' * step length and step width: distance along and across the walking
#'   direction between the other heel at its preceding foot strike and S's
#'   heel at foot strike.
#'
#' @param x A `gait_trial` with cycles (see [gait_cycles()]).
#' @param treadmill_speed Belt speed in m/s for treadmill trials.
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
  cyc <- x$cycles
  if (!nrow(cyc)) cli::cli_abort("No cycles; run {.fn gait_cycles} first.")
  cyc <- cyc[cyc$valid, ]
  ev <- x$events[x$events$type == "foot_strike", ]
  src <- if (any(ev$source == "algorithm")) "algorithm" else unique(ev$source)[1]
  ev <- ev[ev$source == src, ]
  lab <- x$space == "lab"
  ax <- if (lab) gait_axes(x) else NULL
  passes <- if (lab) gait_passes(x) else NULL
  heel <- list()
  if (lab) for (s in c("left", "right")) {
    nm <- markers[[paste0("heel_", s)]] %||% gait_find_marker(x, "heel", s)
    heel[[s]] <- if (is.na(nm)) NULL else gait_point(x, nm)
  }
  at <- function(m, tm) {
    f <- (tm - x$start_time) * x$rate + 1
    vapply(seq_len(ncol(m)), function(k) stats::approx(seq_len(nrow(m)), m[, k], xout = f)$y,
           numeric(1))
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
        stride_len <- abs(h1[ax$progression] - h0[ax$progression]) / 1000
        if (is.finite(step_time) && !is.null(heel[[o]])) {
          ho <- at(heel[[o]], prev_ofs)
          names(ho) <- c("x", "y", "z")
          step_len <- (h0[ax$progression] - ho[ax$progression]) * d / 1000
          step_wid <- abs(h0[ax$mediolateral] - ho[ax$mediolateral]) / 1000
        }
      }
    }
    if (!is.null(treadmill_speed)) {
      stride_len <- treadmill_speed * st
      step_len <- if (is.finite(step_time)) treadmill_speed * step_time else NA_real_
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
