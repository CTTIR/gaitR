#' Create a gait trial
#'
#' `gait_trial()` builds the central data object of gaitR from plain R arrays.
#' Readers such as [gait_read()] return the same object, so data from any
#' system can be processed with the same functions.
#'
#' Coordinates are stored as an array with dimensions frames x points x 3
#' (`x`, `y`, `z`). Lengths are kept in millimetres and angles in degrees. For
#' markerless keypoints in image space (`space = "image"`) the coordinates are
#' pixels, `z` is usually `NA`, and per-point detection confidence can be stored
#' in `confidence`.
#'
#' Side is always anatomical: a point named `heel_left` or `LHEE` belongs to the
#' participant's left foot, whatever side of the image it appears on.
#'
#' @param points Numeric array `[frames, points, 3]` with point names as the
#'   second dimension names, or `NULL`.
#' @param rate Sampling rate of `points` and `signals` in Hz.
#' @param point_type Character vector, one per point: `"marker"`, `"angle"`,
#'   `"force"`, `"moment"`, `"power"`, `"scalar"`, `"keypoint"` or `"virtual"`.
#'   Recycled if of length one.
#' @param point_unit Character vector of units, one per point (recycled).
#'   Laboratory marker, keypoint and virtual-point coordinates supplied in
#'   metres or centimetres are converted to millimetres. Unknown spatial units
#'   are rejected. Image coordinates must use pixels (`"px"`).
#' @param confidence Optional numeric matrix `[frames, points]` with values in
#'   0 to 1 (keypoint confidence or visibility).
#' @param signals Optional numeric matrix `[frames, channels]` of scalar time
#'   series at the point rate (for example 'OpenSim' joint coordinates).
#' @param signal_unit Units of `signals` (recycled).
#' @param analogs Optional numeric matrix `[samples, channels]` (force plates,
#'   EMG) sampled at `analog_rate`.
#' @param analog_rate Sampling rate of `analogs` in Hz.
#' @param analog_unit Units of `analogs` (recycled).
#' @param events Optional data frame of gait events with columns `side`
#'   (`"left"`, `"right"` or `"none"`), `type` (for example `"foot_strike"`,
#'   `"foot_off"`) and `time` (seconds, on the same clock as `start_time`:
#'   an event at the first frame has `time = start_time`). An optional `frame`
#'   column contains numeric whole-number nearest-sample indices or `NA`.
#' @param space `"lab"` for 3D laboratory coordinates or `"image"` for 2D image
#'   coordinates.
#' @param vertical Name of the vertical axis (`"x"`, `"y"` or `"z"`), or `NA` to
#'   let processing functions infer it.
#' @param start_time Time of the first frame in seconds.
#' @param meta Named list of descriptive metadata (`subject_id`, `session`,
#'   `trial`, `condition`, `system`, ...). Do not store names of persons here;
#'   see [gait_deidentify()].
#' @param source Character description of where the data came from (file path or
#'   `"simulation"`).
#'
#' @return An object of class `gait_trial`.
#' @export
#' @examples
#' xyz <- array(rnorm(300), dim = c(100, 1, 3),
#'              dimnames = list(NULL, "LHEE", c("x", "y", "z")))
#' tr <- gait_trial(xyz, rate = 100)
#' tr
gait_trial <- function(points = NULL, rate, point_type = "marker",
                       point_unit = NULL, confidence = NULL,
                       signals = NULL, signal_unit = "",
                       analogs = NULL, analog_rate = NA_real_,
                       analog_unit = "",
                       events = NULL, space = c("lab", "image"),
                       vertical = NA_character_, start_time = 0,
                       meta = list(), source = "user") {
  space <- match.arg(space)
  if (missing(rate) || !.finite_scalar(rate) || rate <= 0) {
    cli::cli_abort("{.arg rate} must be a single finite positive number (Hz).")
  }
  if (!.finite_scalar(start_time)) cli::cli_abort("{.arg start_time} must be a single finite number (s).")
  if (!is.list(meta)) cli::cli_abort("{.arg meta} must be a named list.")
  n_frames <- NA_integer_
  if (!is.null(points)) {
    if (is.data.frame(points) || length(dim(points)) != 3L || dim(points)[3] != 3L) {
      cli::cli_abort("{.arg points} must be an array [frames, points, 3].")
    }
    if (!is.numeric(points)) cli::cli_abort("{.arg points} must be numeric.")
    storage.mode(points) <- "double"
    nm <- dimnames(points)[[2]]
    if (is.null(nm)) nm <- paste0("P", seq_len(dim(points)[2]))
    dimnames(points) <- list(NULL, nm, c("x", "y", "z"))
    n_frames <- dim(points)[1]
  } else {
    points <- array(numeric(0), dim = c(0L, 0L, 3L),
                    dimnames = list(NULL, character(0), c("x", "y", "z")))
  }
  if (!is.null(signals)) {
    signals <- as.matrix(signals)
    if (!is.numeric(signals)) cli::cli_abort("{.arg signals} must be numeric.")
    storage.mode(signals) <- "double"
    if (is.null(colnames(signals))) colnames(signals) <- paste0("S", seq_len(ncol(signals)))
    if (is.na(n_frames)) n_frames <- nrow(signals)
  }
  # analog-only recordings (for example force plate calibrations): frames
  # from the analog samples
  if (is.na(n_frames) && !is.null(analogs) && isTRUE(is.finite(analog_rate)) && isTRUE(is.finite(rate)) &&
      rate > 0 && analog_rate >= rate) {
    n_frames <- as.integer(floor(NROW(analogs) * rate / analog_rate))
  }
  if (is.na(n_frames)) n_frames <- 0L
  if (dim(points)[1] == 0L && dim(points)[2] == 0L && n_frames > 0L) {
    points <- array(numeric(0), dim = c(n_frames, 0L, 3L),
                    dimnames = list(NULL, character(0), c("x", "y", "z")))
  }
  n_points <- dim(points)[2]
  if (is.null(point_unit)) {
    point_unit <- if (space == "image") "px" else "mm"
  }
  for (field in c("point_type", "point_unit")) {
    value <- get(field)
    if (!is.character(value) || anyNA(value) ||
        (n_points > 0L && !length(value) %in% c(1L, n_points))) {
      cli::cli_abort("{.arg {field}} must contain one value or one per point.")
    }
  }
  point_info <- tibble::tibble(
    name = as.character(dimnames(points)[[2]]),
    type = rep_len(point_type, n_points),
    unit = rep_len(point_unit, n_points)
  )
  if (!is.null(confidence)) {
    confidence <- as.matrix(confidence)
    if (!is.numeric(confidence)) cli::cli_abort("{.arg confidence} must be numeric.")
    storage.mode(confidence) <- "double"
    colnames(confidence) <- dimnames(points)[[2]]
  }
  if (!is.null(signals) && (!is.character(signal_unit) || anyNA(signal_unit) ||
      !length(signal_unit) %in% c(1L, ncol(signals)))) {
    cli::cli_abort("{.arg signal_unit} must contain one text value or one per channel.")
  }
  signal_info <- if (is.null(signals)) NULL else
    tibble::tibble(name = colnames(signals),
                   unit = rep_len(signal_unit, ncol(signals)))
  analog_info <- NULL
  if (!is.null(analogs)) {
    analogs <- as.matrix(analogs)
    if (!is.numeric(analogs)) cli::cli_abort("{.arg analogs} must be numeric.")
    storage.mode(analogs) <- "double"
    if (is.null(colnames(analogs))) colnames(analogs) <- paste0("A", seq_len(ncol(analogs)))
    if (!.finite_scalar(analog_rate) || analog_rate <= 0) {
      cli::cli_abort("A finite positive {.arg analog_rate} is required with {.arg analogs}.")
    }
    if (!is.character(analog_unit) || anyNA(analog_unit) ||
        !length(analog_unit) %in% c(1L, ncol(analogs))) {
      cli::cli_abort("{.arg analog_unit} must contain one text value or one per channel.")
    }
    analog_info <- tibble::tibble(name = colnames(analogs),
                                  unit = rep_len(analog_unit, ncol(analogs)))
  }
  tr <- structure(list(
    meta = utils::modifyList(list(subject_id = NA_character_, session = NA_character_,
                                  trial = NA_character_, condition = NA_character_,
                                  system = NA_character_), meta),
    rate = as.numeric(rate),
    start_time = as.numeric(start_time),
    space = space,
    vertical = vertical,
    points = points,
    point_info = point_info,
    confidence = confidence,
    signals = signals,
    signal_info = signal_info,
    analogs = analogs,
    analog_rate = as.numeric(analog_rate),
    analog_info = analog_info,
    events = .as_events(events),
    cycles = .empty_cycles(),
    provenance = list(source = source, log = .empty_log())
  ), class = "gait_trial")
  tr <- .normalise_spatial_units(tr)
  tr <- .log_step(tr, "create", paste0("source = ", source))
  validate_gait_trial(tr)
}

#' Check a gait trial
#'
#' Checks dimensions, names and units of a `gait_trial` and stops with an
#' informative error if the object is inconsistent.
#'
#' @param x A `gait_trial`.
#' @param event_bounds Whether to retain annotations outside the acquired
#'   recording (`"allow"`, the default for readers of cropped C3D trials), or
#'   reject them (`"error"`). Event times must always be finite and any supplied
#'   frame indices must identify a nearest sample on the trial clock. At an
#'   exact half-frame tie, either adjacent sample is accepted.
#' @return `x`, invisibly.
#' @export
validate_gait_trial <- function(x, event_bounds = c("allow", "error")) {
  event_bounds <- match.arg(event_bounds)
  if (!inherits(x, "gait_trial")) cli::cli_abort("{.arg x} is not a {.cls gait_trial}.")
  if (!.finite_scalar(x$rate) || x$rate <= 0) cli::cli_abort("{.field rate} must be finite and positive.")
  if (!.finite_scalar(x$start_time)) cli::cli_abort("{.field start_time} must be finite.")
  if (length(x$space) != 1L || is.na(x$space) || !x$space %in% c("lab", "image")) {
    cli::cli_abort("{.field space} must be lab or image.")
  }
  if (length(x$vertical) != 1L ||
      (!is.na(x$vertical) && !x$vertical %in% c("x", "y", "z"))) {
    cli::cli_abort("{.field vertical} must be x, y, z or NA.")
  }
  d <- dim(x$points)
  if (length(d) != 3L || d[3] != 3L) cli::cli_abort("Points must be [frames, points, 3].")
  if (!is.numeric(x$points) || any(is.infinite(x$points))) {
    cli::cli_abort("Points must be numeric; use NA for missing coordinates, not Inf.")
  }
  nm <- dimnames(x$points)[[2]]
  if (length(nm) != d[2] || anyNA(nm) || any(!nzchar(nm)) || anyDuplicated(nm)) {
    cli::cli_abort("Point names must be nonempty and unique.")
  }
  if (!is.data.frame(x$point_info) ||
      !all(c("name", "type", "unit") %in% names(x$point_info)) ||
      nrow(x$point_info) != d[2] || !identical(as.character(x$point_info$name), as.character(nm))) {
    cli::cli_abort("{.field point_info} names and rows must match points in order.")
  }
  if (anyNA(x$point_info$type) || any(!x$point_info$type %in%
      c("marker", "angle", "force", "moment", "power", "scalar", "keypoint", "virtual"))) {
    cli::cli_abort("Unsupported point type in {.field point_info}.")
  }
  if (!is.character(x$point_info$unit) || anyNA(x$point_info$unit)) {
    cli::cli_abort("Point units must be text.")
  }
  spatial <- x$point_info$type %in% c("marker", "keypoint", "virtual")
  expected <- if (x$space == "lab") "mm" else "px"
  if (any(x$point_info$unit[spatial] != expected)) {
    cli::cli_abort("Spatial points in {.val {x$space}} space must use {.val {expected}}. Supply known units to {.fn gait_trial} for conversion; unknown spatial units cannot be analysed.")
  }
  if (!is.null(x$confidence)) {
    if (!is.numeric(x$confidence) || !identical(dim(x$confidence), d[1:2]) ||
        any(x$confidence < 0 | x$confidence > 1, na.rm = TRUE)) {
      cli::cli_abort("{.field confidence} must be [frames, points], with values in 0 to 1 or NA.")
    }
  }
  for (stream in c("signals", "analogs")) {
    values <- x[[stream]]
    if (is.null(values)) next
    info <- x[[if (stream == "signals") "signal_info" else "analog_info"]]
    sn <- colnames(values)
    if (!is.matrix(values) || !is.numeric(values) || any(is.infinite(values))) {
      cli::cli_abort("{.field {stream}} must be a numeric matrix; use NA for missing samples.")
    }
    if (length(sn) != ncol(values) || anyNA(sn) || any(!nzchar(sn)) || anyDuplicated(sn)) {
      cli::cli_abort("Names of {.field {stream}} must be nonempty and unique.")
    }
    if (!is.data.frame(info) || !all(c("name", "unit") %in% names(info)) ||
        !identical(as.character(info$name), sn) || nrow(info) != ncol(values) ||
        !is.character(info$unit) || anyNA(info$unit)) {
      cli::cli_abort("Metadata for {.field {stream}} must match its channels and units.")
    }
    if (stream == "signals" && nrow(values) != d[1]) {
      cli::cli_abort("{.field signals} must have one row per frame.")
    }
    if (stream == "analogs") {
      if (!.finite_scalar(x$analog_rate) || x$analog_rate <= 0) {
        cli::cli_abort("{.field analog_rate} must be finite and positive.")
      }
      if (abs(nrow(values) / x$analog_rate - d[1] / x$rate) >
          max(1 / x$rate, 1 / x$analog_rate) + 1e-8) {
        cli::cli_abort("Analog and point recording durations differ by more than one sample interval.")
      }
    }
  }
  ev <- x$events
  if (!is.data.frame(ev) || !all(c("side", "type", "time", "frame", "source") %in% names(ev)) ||
      !is.numeric(ev$time) || any(!is.finite(ev$time)) ||
      anyNA(ev$side) || any(!ev$side %in% c("left", "right", "none")) ||
      anyNA(ev$type) || any(!nzchar(ev$type)) || anyNA(ev$source)) {
    cli::cli_abort("Events need valid sides, event types, sources and finite times.")
  }
  frame_position <- (ev$time - x$start_time) * x$rate + 1
  frame_tolerance <- 64 * .Machine$double.eps * pmax(1, abs(frame_position))
  # Either adjacent sample is a nearest frame at an exact half-frame tie.
  # Requiring one rounded result makes validity depend on floating-point
  # evaluation and on whether rounding precedes the one-based offset.
  if (!is.numeric(ev$frame) || any(!is.na(ev$frame) &
      (!is.finite(ev$frame) | !is.finite(frame_position) | ev$frame != round(ev$frame) |
       abs(ev$frame - frame_position) > 0.5 + frame_tolerance))) {
    cli::cli_abort("Event frames must agree with event times and the trial clock.")
  }
  if (event_bounds == "error" && nrow(ev) && (d[1] == 0L ||
      any(ev$time < x$start_time - 1e-8 |
          ev$time > x$start_time + (d[1] - 1) / x$rate + 1e-8))) {
    cli::cli_abort("Event times outside the acquired recording; window or review these annotations.")
  }
  invisible(x)
}

# Canonical spatial units at construction and supported import boundaries.
.normalise_spatial_units <- function(x) {
  if (x$space != "lab" || !nrow(x$point_info)) return(x)
  spatial <- x$point_info$type %in% c("marker", "keypoint", "virtual")
  unit <- tolower(trimws(x$point_info$unit))
  scale <- c(mm = 1, m = 1000, cm = 10,
    millimeter = 1, millimeters = 1, millimetre = 1, millimetres = 1,
    centimeter = 10, centimeters = 10, centimetre = 10, centimetres = 10,
    meter = 1000, meters = 1000, metre = 1000, metres = 1000)[unit]
  for (i in which(spatial & !is.na(scale))) {
    if (scale[i] != 1) x$points[, i, ] <- x$points[, i, ] * scale[i]
    x$point_info$unit[i] <- "mm"
  }
  x
}

#' @export
print.gait_trial <- function(x, ...) {
  line <- function(...) cat(cli::format_inline(..., .envir = parent.frame()), "\n", sep = "")
  n <- gait_n_frames(x)
  line("{.cls gait_trial} {.field {x$space}} space, {n} frame{?s} at ",
                "{format(x$rate)} Hz ({format(round(n / x$rate, 2))} s)")
  types <- table(x$point_info$type)
  if (length(types)) {
    line("Points: ", paste0(names(types), " ", as.integer(types), collapse = ", "))
  }
  if (!is.null(x$signals)) line("Signals: {ncol(x$signals)} channel{?s}")
  if (!is.null(x$analogs)) {
    line("Analogs: {ncol(x$analogs)} channel{?s} at {format(x$analog_rate)} Hz")
  }
  if (nrow(x$events)) {
    ev <- table(paste(x$events$side, x$events$type))
    line("Events: ", paste0(names(ev), " ", as.integer(ev), collapse = ", "))
  }
  if (nrow(x$cycles)) line("Cycles: {sum(x$cycles$valid)} valid of {nrow(x$cycles)}")
  m <- x$meta[!vapply(x$meta, function(v) length(v) == 1L && is.na(v), logical(1))]
  if (length(m)) {
    line("Meta: ", paste0(names(m), " = ", vapply(m, function(v)
      paste(format(v), collapse = " "), character(1)), collapse = "; "))
  }
  invisible(x)
}

#' @export
summary.gait_trial <- function(object, ...) {
  pts <- object$points
  if (dim(pts)[2] == 0L) {
    return(tibble::tibble(name = character(0), type = character(0), unit = character(0),
                          missing = numeric(0)))
  }
  miss <- apply(pts, 2, function(m) mean(!stats::complete.cases(m)))
  tibble::tibble(name = object$point_info$name, type = object$point_info$type,
                 unit = object$point_info$unit, missing = unname(miss))
}

#' Basic properties of a gait trial
#'
#' @param x A `gait_trial`.
#' @return `gait_n_frames()` the number of frames, `gait_time()` the time of
#'   each frame in seconds, `gait_point_names()` the point names (optionally of
#'   one type).
#' @name gait_properties
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' gait_n_frames(tr)
#' head(gait_point_names(tr))
NULL

#' @rdname gait_properties
#' @export
gait_n_frames <- function(x) {
  n <- dim(x$points)[1]
  if (!length(n) || (n == 0L && !is.null(x$signals))) n <- nrow(x$signals)
  as.integer(n)
}

#' @rdname gait_properties
#' @export
gait_time <- function(x) {
  x$start_time + (seq_len(gait_n_frames(x)) - 1) / x$rate
}

#' @rdname gait_properties
#' @param type Optional point type to filter on.
#' @export
gait_point_names <- function(x, type = NULL) {
  pi <- x$point_info
  if (!is.null(type)) pi <- pi[pi$type %in% type, , drop = FALSE]
  pi$name
}

#' Extract point trajectories
#'
#' `gait_point()` returns the trajectory of one point as a matrix with columns
#' `x`, `y`, `z`. `gait_points_long()` returns all (or selected) points as a
#' long tibble, convenient for plotting and summaries.
#'
#' @param x A `gait_trial`.
#' @param name Point name. Matching is exact first, then case-insensitive.
#' @return A numeric matrix `[frames, 3]`.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' head(gait_point(tr, "LHEE"))
gait_point <- function(x, name) {
  i <- .point_index(x, name)
  if (is.na(i)) cli::cli_abort("Point {.val {name}} not found.")
  m <- x$points[, i, , drop = TRUE]
  if (is.null(dim(m))) m <- matrix(m, ncol = 3L, dimnames = list(NULL, c("x", "y", "z")))
  m
}

#' @rdname gait_point
#' @param names Point names to include; all points if `NULL`.
#' @return `gait_points_long()`: tibble with columns `frame`, `time`, `point`,
#'   `type`, `x`, `y`, `z` (and `confidence` if present).
#' @export
gait_points_long <- function(x, names = NULL) {
  nm <- gait_point_names(x)
  if (!is.null(names)) nm <- intersect(names, nm)
  n <- gait_n_frames(x)
  idx <- match(nm, gait_point_names(x))
  p <- x$points
  out <- tibble::tibble(
    frame = rep(seq_len(n), times = length(idx)),
    time = rep(gait_time(x), times = length(idx)),
    point = rep(nm, each = n),
    type = rep(x$point_info$type[idx], each = n),
    x = as.vector(p[, idx, 1]),
    y = as.vector(p[, idx, 2]),
    z = as.vector(p[, idx, 3])
  )
  if (!is.null(x$confidence)) out$confidence <- as.vector(x$confidence[, idx])
  out
}

#' Add or replace points in a trial
#'
#' @param x A `gait_trial`.
#' @param name Name of the new point.
#' @param value Numeric matrix `[frames, 3]`.
#' @param type Point type (see [gait_trial()]).
#' @param unit Unit of the point. Spatial units follow [gait_trial()]; laboratory
#'   coordinates in metres or centimetres are converted to millimetres.
#' @return The modified `gait_trial`.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' mid <- (gait_point(tr, "LASI") + gait_point(tr, "RASI")) / 2
#' tr <- gait_set_point(tr, "ASIS_mid", mid, type = "virtual")
gait_set_point <- function(x, name, value, type = "virtual", unit = NULL) {
  value <- as.matrix(value)
  if (!identical(dim(value), c(gait_n_frames(x), 3L))) {
    cli::cli_abort("{.arg value} must be a [frames, 3] matrix.")
  }
  if (is.null(unit)) unit <- if (x$space == "image") "px" else "mm"
  i <- match(name, gait_point_names(x))
  if (is.na(i)) {
    old <- x$points
    nm <- c(dimnames(old)[[2]], name)
    new <- array(NA_real_, dim = c(dim(old)[1], dim(old)[2] + 1L, 3L),
                 dimnames = list(NULL, nm, c("x", "y", "z")))
    if (dim(old)[2]) new[, seq_len(dim(old)[2]), ] <- old
    new[, dim(new)[2], ] <- value
    x$points <- new
    x$point_info <- rbind(x$point_info, tibble::tibble(name = name, type = type, unit = unit))
    if (!is.null(x$confidence)) {
      x$confidence <- cbind(x$confidence, NA_real_)
      colnames(x$confidence) <- nm
    }
  } else {
    x$points[, i, ] <- value
    x$point_info$type[i] <- type
    x$point_info$unit[i] <- unit
  }
  validate_gait_trial(.normalise_spatial_units(x))
}

#' Keep a time window of a trial
#'
#' @param x A `gait_trial`.
#' @param from,to Start and end time in seconds (inclusive).
#' @return A shorter `gait_trial`; events outside the window are dropped and
#'   cycles are cleared.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 5)
#' gait_window(tr, 1, 2)
gait_window <- function(x, from = -Inf, to = Inf) {
  t <- gait_time(x)
  keep <- which(t >= from & t <= to)
  if (!length(keep)) cli::cli_abort("No frames between {from} and {to} s.")
  x$points <- x$points[keep, , , drop = FALSE]
  if (!is.null(x$confidence)) x$confidence <- x$confidence[keep, , drop = FALSE]
  if (!is.null(x$signals)) x$signals <- x$signals[keep, , drop = FALSE]
  if (!is.null(x$analogs)) {
    ta <- x$start_time + (seq_len(nrow(x$analogs)) - 1) / x$analog_rate
    x$analogs <- x$analogs[ta >= t[keep[1]] - 1e-9 & ta < t[keep[length(keep)]] + 1 / x$rate,
                           , drop = FALSE]
  }
  x$start_time <- t[keep[1]]
  x$events <- x$events[x$events$time >= t[keep[1]] & x$events$time <= t[keep[length(keep)]], ]
  x$events$frame <- .time_to_frame(x, x$events$time)
  x$cycles <- .empty_cycles()
  .log_step(x, "window", sprintf("from = %g, to = %g", from, to))
}

#' Processing history of a trial
#'
#' Every reader and processing function records what it did. The log makes a
#' processed trial reproducible and can be reported in a methods section.
#'
#' @param x A `gait_trial`.
#' @return A tibble with columns `step`, `details` and `when`.
#' @export
#' @examples
#' tr <- gait_filter(gait_simulate(n_strides = 3), cutoff = 6)
#' gait_history(tr)
gait_history <- function(x) {
  x$provenance$log
}

# Only the file name is kept as provenance: directory paths often hold names
# of people or clinics.
.source_label <- function(path) {
  if (dir.exists(path)) basename(normalizePath(path, mustWork = FALSE)) else basename(path)
}


# ---- internal helpers --------------------------------------------------------

.finite_scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)

.empty_log <- function() {
  tibble::tibble(step = character(0), details = character(0),
                 when = as.POSIXct(character(0), tz = "UTC"))
}

.log_step <- function(x, step, details = "") {
  x$provenance$log <- rbind(x$provenance$log, tibble::tibble(
    step = step, details = details, when = as.POSIXct(Sys.time(), tz = "UTC")))
  x
}

.empty_events <- function() {
  tibble::tibble(side = character(0), type = character(0), time = numeric(0),
                 frame = integer(0), source = character(0), method = character(0))
}

.empty_cycles <- function() {
  tibble::tibble(side = character(0), cycle = integer(0), start_time = numeric(0),
                 end_time = numeric(0), foot_off_time = numeric(0),
                 opposite_foot_off_time = numeric(0),
                 opposite_foot_strike_time = numeric(0),
                 valid = logical(0), reason = character(0), source = character(0))
}

.as_events <- function(events) {
  if (is.null(events) || !nrow(events)) return(.empty_events())
  events <- as.data.frame(events)
  need <- c("side", "type", "time")
  if (!all(need %in% names(events))) {
    cli::cli_abort("{.arg events} needs columns {.field {need}}.")
  }
  frame <- rep(NA_integer_, nrow(events))
  if ("frame" %in% names(events) && !all(is.na(events$frame))) {
    value <- events$frame
    if (!is.numeric(value) || any(!is.na(value) &
        (!is.finite(value) | value != round(value) | abs(value) > .Machine$integer.max))) {
      cli::cli_abort("Event frames must be numeric whole-number indices representable as integers, or {.val NA}.")
    }
    frame <- as.integer(value)
  }
  out <- tibble::tibble(
    side = .norm_side(events$side),
    type = as.character(events$type),
    time = as.numeric(events$time),
    frame = frame,
    source = if ("source" %in% names(events)) as.character(events$source) else "user",
    method = if ("method" %in% names(events)) as.character(events$method) else NA_character_
  )
  out[order(out$time), ]
}

.norm_side <- function(s) {
  s <- tolower(trimws(as.character(s)))
  s[s %in% c("l", "left", "links", "li")] <- "left"
  s[s %in% c("r", "right", "rechts", "re")] <- "right"
  s[!s %in% c("left", "right")] <- "none"
  s
}

.time_to_frame <- function(x, time) {
  as.integer(round((time - x$start_time) * x$rate)) + 1L
}

.point_index <- function(x, name) {
  nm <- gait_point_names(x)
  i <- match(name, nm)
  if (is.na(i)) i <- match(tolower(name), tolower(nm))
  i
}

.has_point <- function(x, name) !is.na(.point_index(x, name))

.first_present <- function(x, candidates) {
  for (c in candidates) if (.has_point(x, c)) return(gait_point_names(x)[.point_index(x, c)])
  NA_character_
}

# Harmonise event names from different systems ("Foot Strike1", "Heel Strike",
# "Initial Contact", "Toe Off", ...) to foot_strike and foot_off.
.norm_event_type <- function(x) {
  t <- tolower(gsub("[^A-Za-z0-9]+", "_", trimws(x)))
  t <- sub("_?[0-9]+$", "", t)
  t <- gsub("^_+|_+$", "", t)
  strike <- c("foot_strike", "heel_strike", "initial_contact", "foot_contact", "heel_contact",
              "hs", "fs", "ic", "contact")
  off <- c("foot_off", "toe_off", "final_contact", "terminal_contact", "to", "fo", "tc")
  t[t %in% strike] <- "foot_strike"
  t[t %in% off] <- "foot_off"
  t
}
