#' Exchange gait trials with Python
#'
#' gaitR is written in pure R. These functions let Python gait tools work on
#' the same data through 'reticulate': `gait_to_python()` converts a trial to
#' a Python dictionary of 'NumPy' arrays, `gait_from_python()` builds a trial
#' from such a dictionary (for example the output of a pose estimation or
#' 'OpenSim' pipeline run in Python).
#'
#' The dictionary layout is: `points` (array frames x points x 3), `names`
#' (list of point names), `rate` (Hz), and optionally `types`, `units`,
#' `confidence` (frames x points), `signals` (frames x channels),
#' `signal_names`, `signal_units`, `analogs`, `analog_names`, `analog_units`,
#' `analog_rate`, `events` (dictionary with lists `side`, `type`, `time`,
#' `source`, `method`), `space` (`"lab"` or `"image"`), `vertical`,
#' `start_time`, `meta` and `provenance`. Arrays use frames or samples as their
#' first dimension. Units, clocks and processing history survive the round
#' trip. Derived cycle tables are deliberately cleared: call [gait_cycles()]
#' after changes made in Python. Metadata and provenance may contain source
#' identifiers; use [gait_deidentify()] before sharing a dictionary.
#'
#' The C3D reader can also use the Python package 'ezc3d'
#' (`gait_read_c3d(path, engine = "ezc3d")`).
#'
#' @param x A `gait_trial`.
#' @param convert Return a Python object (`FALSE`) or an R list (`TRUE`).
#' @return `gait_to_python()`: a Python dictionary (or an R list).
#'   `gait_from_python()`: a `gait_trial`.
#' @export
#' @examples
#' # An R list in the same layout works without Python:
#' d <- gait_to_python(gait_simulate(n_strides = 2), convert = TRUE)
#' tr <- gait_from_python(d)
gait_to_python <- function(x, convert = FALSE) {
  validate_gait_trial(x)
  d <- list(points = unname(x$points), names = gait_point_names(x),
            types = x$point_info$type, units = x$point_info$unit, rate = x$rate,
            start_time = x$start_time, space = x$space,
            vertical = x$vertical, meta = x$meta, provenance = x$provenance,
            events = list(side = x$events$side, type = x$events$type, time = x$events$time,
                          source = x$events$source, method = x$events$method))
  if (!is.null(x$confidence)) d$confidence <- unname(x$confidence)
  if (!is.null(x$signals)) {
    d$signals <- unname(x$signals)
    d$signal_names <- colnames(x$signals)
    d$signal_units <- x$signal_info$unit
  }
  if (!is.null(x$analogs)) {
    d$analogs <- unname(x$analogs)
    d$analog_names <- colnames(x$analogs)
    d$analog_units <- x$analog_info$unit
    d$analog_rate <- x$analog_rate
  }
  if (!is.null(d$provenance$log)) {
    d$provenance$log <- as.list(d$provenance$log)
    d$provenance$log$when <- format(x$provenance$log$when,
                                    format = "%Y-%m-%dT%H:%M:%OS6", tz = "UTC")
  }
  # Reticulate otherwise turns NA_character_ into the literal string "NA".
  # Keep a parallel missing-value mask, so that a genuine "NA" string remains
  # distinct and the Python dictionary can still be edited normally.
  mask <- function(z) {
    if (is.character(z) && anyNA(z)) return(is.na(z))
    if (is.list(z)) return(lapply(z, mask))
    NULL
  }
  d$r_character_missing <- mask(d)
  if (convert) return(d)
  rlang::check_installed("reticulate", reason = "to convert trials to Python objects.")
  reticulate::r_to_py(d)
}

#' @rdname gait_to_python
#' @param data A Python dictionary or an R list in the layout described above.
#' @export
gait_from_python <- function(data) {
  if (inherits(data, "python.builtin.object")) {
    rlang::check_installed("reticulate")
    data <- reticulate::py_to_r(data)
  }
  if (!is.list(data) || is.null(data$rate)) {
    cli::cli_abort("{.arg data} must be a dictionary or list with a sampling rate.")
  }
  restore <- function(z, missing) {
    if (is.logical(missing) && length(z) == length(missing)) {
      still_missing <- is.na(z) | (!is.na(z) & z == "NA")
      z[missing & still_missing] <- NA_character_
    }
    if (is.list(missing) && is.list(z)) {
      for (nm in intersect(names(missing), names(z))) z[[nm]] <- restore(z[[nm]], missing[[nm]])
    }
    z
  }
  if (!is.null(data$r_character_missing)) data <- restore(data, data$r_character_missing)
  pts <- data$points
  if (!is.null(pts)) {
    if (length(dim(pts)) != 3L || dim(pts)[3] != 3L ||
        length(unlist(data$names)) != dim(pts)[2]) {
      cli::cli_abort("Python points must be [frames, points, 3] with one name per point.")
    }
    pts <- array(as.numeric(pts), dim = dim(pts))
    dimnames(pts) <- list(NULL, unlist(data$names), c("x", "y", "z"))
  }
  sig <- data$signals
  if (!is.null(sig)) {
    if (length(dim(sig)) != 2L || length(unlist(data$signal_names)) != ncol(sig)) {
      cli::cli_abort("Python signals must be [frames, channels] with one name per channel.")
    }
    sig <- matrix(as.numeric(sig), nrow = nrow(sig))
    colnames(sig) <- unlist(data$signal_names)
  }
  analogs <- data$analogs
  if (!is.null(analogs)) {
    if (length(dim(analogs)) != 2L || length(unlist(data$analog_names)) != ncol(analogs)) {
      cli::cli_abort("Python analogs must be [samples, channels] with one name per channel.")
    }
    analogs <- matrix(as.numeric(analogs), nrow = nrow(analogs))
    colnames(analogs) <- unlist(data$analog_names)
  }
  ev <- data$events
  if (!is.null(ev) && length(ev$time)) {
    # Events keep their source (file, algorithm, ...) so that gait_cycles()
    # can select them; events created in Python count as user events.
    src <- if (length(ev$source)) unlist(ev$source) else "user"
    ev <- data.frame(side = unlist(ev$side), type = unlist(ev$type), time = unlist(ev$time),
                     source = src, method = if (length(ev$method)) unlist(ev$method) else "python")
  } else ev <- NULL
  space <- data$space %||% "lab"
  conf <- data$confidence
  if (!is.null(conf)) conf <- matrix(as.numeric(conf), nrow = nrow(conf))
  tr <- gait_trial(points = pts, rate = as.numeric(data$rate),
                   point_type = unlist(data$types %||% if (space == "image") "keypoint" else
                     "marker"),
                   point_unit = if (is.null(data$units)) NULL else unlist(data$units),
                   confidence = conf, signals = sig,
                   signal_unit = unlist(data$signal_units %||% ""),
                   analogs = analogs, analog_rate = as.numeric(data$analog_rate %||% NA_real_),
                   analog_unit = unlist(data$analog_units %||% ""), events = ev, space = space,
                   vertical = data$vertical %||% NA_character_, meta = data$meta %||% list(),
                   start_time = as.numeric(data$start_time %||% 0), source = "python")
  tr$events$frame <- .time_to_frame(tr, tr$events$time)
  if (!is.null(data$provenance)) {
    if (!is.list(data$provenance)) cli::cli_abort("Python provenance must be a dictionary or list.")
    tr$provenance <- data$provenance
    h <- tr$provenance$log
    if (!is.null(h)) {
      if (!all(c("step", "details", "when") %in% names(h))) {
        cli::cli_abort("Python provenance log needs step, details and when columns.")
      }
      h <- as.data.frame(h)
      h$when <- if (is.character(h$when)) as.POSIXct(h$when, format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC") else
        as.POSIXct(h$when, origin = "1970-01-01", tz = "UTC")
      tr$provenance$log <- tibble::as_tibble(h)
    } else tr$provenance$log <- .empty_log()
  }
  tr <- .log_step(tr, "from_python", "array interchange; derived cycles cleared")
  validate_gait_trial(tr)
  tr
}
