#' Compare detected gait events with reference events
#'
#' Matches events of the same side and type one to one within a tolerance.
#' The assignment first maximises the number of matches, then minimises the
#' total absolute timing error. Events are ordered by time; exact ties retain
#' their input order. Duplicate reference annotations remain in the denominator
#' and cannot reuse a detection. Use this to check detection on your own data.
#'
#' @param x A `gait_trial` with events from at least two sources.
#' @param reference Source of the reference events (`"forceplate"`, `"file"`,
#'   `"user"` or `"algorithm"`).
#' @param detected Source of the events to check.
#' @param tolerance Largest time difference (s) that counts as a match.
#' @param edge Ignore reference events closer than this (s) to the start or
#'   end of the recording, where detectors cannot see the whole step.
#' @return A tibble with one row per eligible reference event (`side`, `type`,
#'   `reference_time`, `detected_time`, `error` in s; `NA` when unmatched),
#'   plus `reference_index` and `detected_index` identifying the original rows
#'   in `x$events`. Attributes: `summary` gives reference, matched and missed
#'   counts, detection percentage, bias, SD and mean absolute error in ms,
#'   the percentage of matched events within 20 ms, and the percentage of
#'   all reference events within 20 ms. `extra` contains unused detections in
#'   reference-annotated side/type groups within the labelled interval (first
#'   to last eligible reference, extended by `tolerance`). In-window detections
#'   from groups with no references are returned separately as `unassessed`;
#'   neither is a false-positive rate for partially labelled data.
#'   `duplicate_references` counts repeated side/type/time annotations.
#' @export
#' @examples
#' tr <- vancriekinge_trials$healthy_1
#' tr <- gait_events_forceplate(tr)
#' tr <- gait_detect_events(gait_filter(gait_fill_gaps(tr), 6))
#' cmp <- gait_compare_events(tr, reference = "forceplate")
#' attr(cmp, "summary")
gait_compare_events <- function(x, reference = "file", detected = "algorithm",
                                tolerance = 0.15, edge = 0.1) {
  if (length(edge) != 1L || !is.finite(edge) || edge < 0)
    cli::cli_abort("{.arg edge} must be a finite non-negative number of seconds.")
  if (length(reference) != 1L || length(detected) != 1L ||
      is.na(reference) || is.na(detected) || reference == detected)
    cli::cli_abort("Choose two different event sources.")
  ev <- x$events
  ev$.row <- seq_len(nrow(ev))
  ev <- ev[ev$type %in% c("foot_strike", "foot_off") & is.finite(ev$time), ]
  ref <- ev[ev$source == reference, ]
  det <- ev[ev$source == detected, ]
  if (!nrow(ref)) cli::cli_abort("No events from source {.val {reference}}.")
  t <- gait_time(x)
  ref <- ref[ref$time >= min(t) + edge & ref$time <= max(t) - edge, ]
  matched <- .match_gait_events(ref, det, tolerance)
  res <- matched$matched
  res$reference_index <- ref$.row[res$reference_index]
  res$detected_index <- det$.row[res$detected_index]
  res <- tibble::as_tibble(res)
  attr(res, "summary") <- tibble::as_tibble(.event_match_summary(res))
  extra <- det[matched$extra, setdiff(names(det), ".row"), drop = FALSE]
  attr(res, "extra") <- extra
  attr(res, "unassessed") <- det[matched$unassessed, setdiff(names(det), ".row"), drop = FALSE]
  attr(res, "duplicate_references") <- matched$duplicate_references
  res
}

# Ordered one-dimensional assignment. An uncrossed assignment is at least as
# good as a crossed one for absolute distance, so sequence alignment gives a
# maximum-cardinality minimum-cost solution without an optimisation dependency.
.match_event_times <- function(reference, detected, tolerance) {
  nr <- length(reference)
  nd <- length(detected)
  ans <- rep(NA_integer_, nr)
  if (!nr || !nd) return(ans)
  ri <- order(reference, seq_along(reference))
  di <- order(detected, seq_along(detected))
  r <- reference[ri]
  d <- detected[di]
  count <- matrix(0L, nr + 1L, nd + 1L)
  cost <- matrix(0, nr + 1L, nd + 1L)
  action <- matrix(0L, nr, nd)
  for (i in rev(seq_len(nr))) for (j in rev(seq_len(nd))) {
    # Prefer retaining the earlier reference when otherwise tied.
    best_n <- count[i, j + 1L]
    best_c <- cost[i, j + 1L]
    a <- 2L
    n <- count[i + 1L, j]
    c <- cost[i + 1L, j]
    if (n > best_n || (n == best_n && c < best_c - 1e-14)) {
      best_n <- n; best_c <- c; a <- 1L
    }
    delta <- abs(r[i] - d[j])
    if (delta <= tolerance + 1e-12) {
      n <- 1L + count[i + 1L, j + 1L]
      c <- delta + cost[i + 1L, j + 1L]
      if (n > best_n || (n == best_n && c <= best_c + 1e-14)) {
        best_n <- n; best_c <- c; a <- 3L
      }
    }
    count[i, j] <- best_n
    cost[i, j] <- best_c
    action[i, j] <- a
  }
  i <- j <- 1L
  while (i <= nr && j <= nd) {
    a <- action[i, j]
    if (a == 3L) ans[ri[i]] <- di[j]
    if (a != 2L) i <- i + 1L
    if (a != 1L) j <- j + 1L
  }
  ans
}

.match_gait_events <- function(ref, det, tolerance = 0.15) {
  if (length(tolerance) != 1L || !is.finite(tolerance) || tolerance < 0)
    cli::cli_abort("{.arg tolerance} must be a finite non-negative number of seconds.")
  cols <- c("side", "type", "time")
  if (!all(cols %in% names(ref)) || !all(cols %in% names(det)))
    cli::cli_abort("Event tables must contain side, type and time columns.")
  if (any(!is.finite(ref$time)) || any(!is.finite(det$time)) ||
      anyNA(ref$side) || anyNA(det$side) || anyNA(ref$type) || anyNA(det$type))
    cli::cli_abort("Event times, sides and types must be present and finite.")
  hit <- rep(NA_integer_, nrow(ref))
  groups <- unique(ref[c("side", "type")])
  for (k in seq_len(nrow(groups))) {
    r <- which(ref$side == groups$side[k] & ref$type == groups$type[k])
    d <- which(det$side == groups$side[k] & det$type == groups$type[k])
    hit[r] <- d[.match_event_times(ref$time[r], det$time[d], tolerance)]
  }
  res <- data.frame(side = ref$side, type = ref$type, reference_time = ref$time,
                    detected_time = det$time[hit], error = det$time[hit] - ref$time,
                    reference_index = seq_len(nrow(ref)), detected_index = hit)
  inside <- if (nrow(ref)) det$time >= min(ref$time) - tolerance &
    det$time <= max(ref$time) + tolerance else rep(FALSE, nrow(det))
  annotated <- paste(det$side, det$type, sep = "\r") %in%
    paste(groups$side, groups$type, sep = "\r")
  unused <- inside & !seq_len(nrow(det)) %in% hit
  extra <- which(unused & annotated)
  unassessed <- which(unused & !annotated)
  list(matched = res, extra = extra, unassessed = unassessed,
       duplicate_references = sum(duplicated(ref[cols])))
}

.event_match_summary <- function(res) {
  empty <- data.frame(type = character(), n = integer(), n_matched = integer(),
                      n_missed = integer(), detected_pct = numeric(), bias_ms = numeric(),
                      sd_ms = numeric(), mae_ms = numeric(), within_20ms_pct = numeric(),
                      all_reference_within_20ms_pct = numeric())
  if (!nrow(res)) return(empty)
  sm <- do.call(rbind, lapply(split(res, res$type), function(d) {
    e <- d$error[is.finite(d$error)] * 1000
    data.frame(type = d$type[1], n = nrow(d), n_matched = length(e),
               n_missed = nrow(d) - length(e), detected_pct = 100 * length(e) / nrow(d),
               bias_ms = if (length(e)) mean(e) else NA_real_,
               sd_ms = if (length(e) > 1L) stats::sd(e) else NA_real_,
               mae_ms = if (length(e)) mean(abs(e)) else NA_real_,
               within_20ms_pct = if (length(e)) 100 * mean(abs(e) <= 20 + 1e-9) else NA_real_,
               all_reference_within_20ms_pct = 100 * sum(abs(e) <= 20 + 1e-9) / nrow(d))
  }))
  rownames(sm) <- NULL
  sm
}
