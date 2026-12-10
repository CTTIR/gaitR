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
#' `signal_names`, `events` (dictionary with lists `side`, `type`, `time`),
#' `space` (`"lab"` or `"image"`) and `start_time`.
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
  d <- list(points = unname(x$points), names = gait_point_names(x),
            types = x$point_info$type, units = x$point_info$unit, rate = x$rate,
            start_time = x$start_time, space = x$space,
            vertical = x$vertical, meta = x$meta,
            events = list(side = x$events$side, type = x$events$type, time = x$events$time,
                          source = x$events$source, method = x$events$method))
  if (!is.null(x$confidence)) d$confidence <- unname(x$confidence)
  if (!is.null(x$signals)) {
    d$signals <- unname(x$signals)
    d$signal_names <- colnames(x$signals)
  }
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
  pts <- data$points
  if (!is.null(pts)) {
    pts <- array(as.numeric(pts), dim = dim(pts))
    dimnames(pts) <- list(NULL, unlist(data$names), c("x", "y", "z"))
  }
  sig <- data$signals
  if (!is.null(sig)) {
    sig <- matrix(as.numeric(sig), nrow = nrow(sig))
    colnames(sig) <- unlist(data$signal_names)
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
                   confidence = conf, signals = sig, events = ev, space = space,
                   vertical = data$vertical %||% NA_character_, meta = data$meta %||% list(),
                   start_time = as.numeric(data$start_time %||% 0), source = "python")
  tr$events$frame <- .time_to_frame(tr, tr$events$time)
  tr
}
