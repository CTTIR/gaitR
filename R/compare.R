#' Compare detected gait events with reference events
#'
#' Matches every reference event (for example from force plates or from the
#' file) to the nearest detected event of the same side and type within a
#' tolerance, one to one, and reports the timing error. Use it to check event
#' detection on your own data, as was done for the published validation of
#' gaitR (see the `validation/` folder of the source repository).
#'
#' @param x A `gait_trial` with events from at least two sources.
#' @param reference Source of the reference events (`"forceplate"`, `"file"`,
#'   `"user"` or `"algorithm"`).
#' @param detected Source of the events to check.
#' @param tolerance Largest time difference (s) that counts as a match.
#' @param edge Ignore reference events closer than this (s) to the start or
#'   end of the recording, where detectors cannot see the whole step.
#' @return A tibble with one row per reference event (`side`, `type`,
#'   `reference_time`, `detected_time`, `error` in s; `NA` when unmatched) and
#'   attributes `summary` (per type: n, detected %, bias, SD, mean absolute
#'   error in ms, % within 20 ms) and `extra` (detected events without a
#'   reference partner).
#' @export
#' @examples
#' tr <- vancriekinge_trials$healthy_1
#' tr <- gait_events_forceplate(tr)
#' tr <- gait_detect_events(gait_filter(gait_fill_gaps(tr), 6))
#' cmp <- gait_compare_events(tr, reference = "forceplate")
#' attr(cmp, "summary")
gait_compare_events <- function(x, reference = "file", detected = "algorithm",
                                 tolerance = 0.15, edge = 0.1) {
  ev <- x$events[x$events$type %in% c("foot_strike", "foot_off") & is.finite(x$events$time), ]
  ref <- ev[ev$source == reference, ]
  det <- ev[ev$source == detected, ]
  if (!nrow(ref)) cli::cli_abort("No events from source {.val {reference}}.")
  if (!nrow(det)) cli::cli_abort("No events from source {.val {detected}}.")
  t <- gait_time(x)
  ref <- ref[ref$time >= min(t) + edge & ref$time <= max(t) - edge, ]
  used <- rep(FALSE, nrow(det))
  out <- vector("list", nrow(ref))
  for (i in seq_len(nrow(ref))) {
    cand <- which(!used & det$side == ref$side[i] & det$type == ref$type[i])
    dt <- det$time[cand] - ref$time[i]
    j <- if (length(cand)) cand[which.min(abs(dt))] else NA_integer_
    ok <- !is.na(j) && abs(det$time[j] - ref$time[i]) <= tolerance
    if (ok) used[j] <- TRUE
    out[[i]] <- data.frame(side = ref$side[i], type = ref$type[i],
                           reference_time = ref$time[i],
                           detected_time = if (ok) det$time[j] else NA_real_,
                           error = if (ok) det$time[j] - ref$time[i] else NA_real_)
  }
  res <- if (length(out)) do.call(rbind, out) else
    data.frame(side = character(0), type = character(0), reference_time = numeric(0),
               detected_time = numeric(0), error = numeric(0))
  res <- tibble::as_tibble(res)
  sm <- do.call(rbind, lapply(split(res, res$type), function(d) {
    e <- d$error[is.finite(d$error)] * 1000
    data.frame(type = d$type[1], n = nrow(d), detected_pct = 100 * length(e) / nrow(d),
               bias_ms = if (length(e)) mean(e) else NA_real_,
               sd_ms = if (length(e) > 1L) stats::sd(e) else NA_real_,
               mae_ms = if (length(e)) mean(abs(e)) else NA_real_,
               within_20ms_pct = if (length(e)) 100 * mean(abs(e) <= 20) else NA_real_)
  }))
  rownames(sm) <- NULL
  t_rng <- range(ref$time)
  extra <- det[!used & det$time >= t_rng[1] - tolerance & det$time <= t_rng[2] + tolerance, ]
  attr(res, "summary") <- tibble::as_tibble(sm)
  attr(res, "extra") <- extra
  res
}
