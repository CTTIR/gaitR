#' Read gait data from any supported format
#'
#' `gait_read()` chooses a reader from the file extension (or `format`) and
#' returns a `gait_trial`. Additional formats can be added by other packages
#' with [gait_register_reader()], so vendor-specific readers can live outside
#' gaitR.
#'
#' @param path File (or folder, for 'OpenPose' output).
#' @param format Optional reader name; see [gait_readers()].
#' @param ... Passed to the reader.
#' @return A `gait_trial`.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
#' gait_read(f)
#' gait_readers()
gait_read <- function(path, format = NULL, ...) {
  reg <- .gaitR_env$readers
  if (is.null(format)) {
    ext <- if (dir.exists(path)) "<dir>" else tolower(tools::file_ext(path))
    hit <- names(reg)[vapply(reg, function(r) ext %in% r$extensions, logical(1))]
    if (ext == "csv" && length(hit) > 1L) {
      first <- trimws(sub("^\ufeff", "", readLines(path, n = 40L, warn = FALSE)))
      first <- sub(",+$", "", first)
      nexus <- c("Trajectories", "Model Outputs", "Devices", "Events", "Joints", "Segments")
      hit <- if (any(tolower(first) %in% tolower(nexus))) "vicon_csv" else "keypoints"
    }
    if (!length(hit)) {
      cli::cli_abort(c("No reader for {.file {basename(path)}}.",
                       i = "Known readers: {.val {names(reg)}}; set {.arg format}."))
    }
    format <- hit[1]
  }
  if (!format %in% names(reg)) cli::cli_abort("Unknown format {.val {format}}.")
  reg[[format]]$fun(path, ...)
}

#' Register a reader for an additional format
#'
#' @param name Reader name.
#' @param fun Function taking a path (and further arguments) and returning a
#'   `gait_trial`.
#' @param extensions File extensions (lower case, without dot) that select the
#'   reader in [gait_read()]; use `"<dir>"` for folders.
#' @param description Short description.
#' @return The registry (invisibly).
#' @export
#' @examples
#' gait_register_reader("my_csv", function(path, ...) gait_simulate(n_strides = 2),
#'                      extensions = "mycsv", description = "Example")
#' gait_readers()
gait_register_reader <- function(name, fun, extensions, description = "") {
  stopifnot(is.character(name), length(name) == 1L, is.function(fun))
  .gaitR_env$readers[[name]] <- list(fun = fun, extensions = tolower(extensions),
                                     description = description)
  invisible(.gaitR_env$readers)
}

#' @rdname gait_register_reader
#' @export
gait_readers <- function() {
  reg <- .gaitR_env$readers
  tibble::tibble(name = names(reg),
                 extensions = vapply(reg, function(r) paste(r$extensions, collapse = ", "), ""),
                 description = vapply(reg, `[[`, "", "description"))
}

.gaitR_env <- new.env(parent = emptyenv())

.register_builtin_readers <- function() {
  .gaitR_env$readers <- list()
  gait_register_reader("c3d", gait_read_c3d, "c3d", "C3D motion capture file (pure R reader)")
  gait_register_reader("vicon_csv", gait_read_vicon_csv, "csv", "Vicon Nexus CSV export")
  gait_register_reader("trc", gait_read_trc, "trc", "OpenSim/OpenCap marker file")
  gait_register_reader("mot", gait_read_mot, c("mot", "sto"), "OpenSim motion/storage file")
  gait_register_reader("bids_motion", gait_read_bids_motion, character(),
                       "One Motion-BIDS tracking system with explicit sidecars")
  gait_register_reader("insole_gaitrite", gait_read_insole_gaitrite, character(),
                       "One raw-signal foot recording from Insole-GAITRite release 1")
  gait_register_reader("keypoints", gait_read_keypoints, c("json", "csv", "<dir>"),
                       "Pose estimation keypoints (MediaPipe, OpenPose, tables)")
}

.onLoad <- function(libname, pkgname) {
  .register_builtin_readers()
  invisible()
}

`%||%` <- function(a, b) if (is.null(a)) b else a
