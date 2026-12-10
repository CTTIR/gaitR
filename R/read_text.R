#' Read a 'Vicon Nexus' CSV export
#'
#' Reads the sections of a 'Vicon Nexus' ASCII export ("Trajectories",
#' "Model Outputs", "Devices", "Joints", "Segments"). Trajectories and model
#' outputs with X/Y/Z columns become points; device channels become analogs.
#' Subject prefixes of labels (`"Name:LASI"`) are removed.
#'
#' @param path Path to the `.csv` file.
#' @return A `gait_trial` in `"lab"` space.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim_nexus.csv", package = "gaitR")
#' gait_read_vicon_csv(f)
gait_read_vicon_csv <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  lines <- sub("\r$", "", lines)
  lines <- sub("^\ufeff", "", lines)
  known <- c("Trajectories", "Model Outputs", "Devices", "Joints", "Segments", "Events")
  hd <- sub(",+$", "", trimws(lines))
  heads <- which(tolower(hd) %in% tolower(known))
  # Section names are matched regardless of case (some exports write them in
  # capitals) and used in their usual spelling below.
  lines[heads] <- known[match(tolower(hd[heads]), tolower(known))]
  if (!length(heads)) cli::cli_abort("No 'Vicon Nexus' sections found in {.file {path}}.")
  bounds <- c(heads, length(lines) + 1L)
  sections <- list()
  ev <- NULL
  for (k in seq_along(heads)) {
    name <- sub(",+$", "", trimws(lines[heads[k]]))
    block <- lines[(heads[k] + 1L):(bounds[k + 1L] - 1L)]
    block <- block[seq_len(max(c(0L, which(nzchar(trimws(block))))))]
    if (name == "Events") {
      ev <- .nexus_events(block)
      next
    }
    if (length(block) < 5L) next
    rate <- suppressWarnings(as.numeric(strsplit(block[1], ",")[[1]][1]))
    names_row <- strsplit(block[2], ",", fixed = TRUE)[[1]]
    comp_row <- strsplit(block[3], ",", fixed = TRUE)[[1]]
    unit_row <- strsplit(block[4], ",", fixed = TRUE)[[1]]
    ncol_all <- length(comp_row)
    names_row <- c(names_row, rep("", ncol_all - length(names_row)))[seq_len(ncol_all)]
    unit_row <- c(unit_row, rep("", ncol_all - length(unit_row)))[seq_len(ncol_all)]
    for (i in seq_len(ncol_all)[-1]) if (!nzchar(names_row[i])) names_row[i] <- names_row[i - 1L]
    data_lines <- block[-(1:4)]
    data_lines <- data_lines[nzchar(trimws(data_lines))]
    mat <- utils::read.csv(text = data_lines, header = FALSE, colClasses = "numeric",
                           col.names = paste0("V", seq_len(ncol_all)), fill = TRUE,
                           na.strings = c("", "NA"))
    sections[[name]] <- list(rate = rate, names = sub("^.*:", "", names_row), comp = comp_row,
                             unit = unit_row, data = as.matrix(mat))
  }
  pt_secs <- intersect(c("Trajectories", "Model Outputs"), names(sections))
  if (!length(pt_secs) && is.null(sections$Devices)) {
    cli::cli_abort("No trajectory, model output or device data in {.file {path}}.")
  }
  rate <- if (length(pt_secs)) sections[[pt_secs[1]]]$rate else sections$Devices$rate
  pts <- list()
  types <- character(0)
  units <- character(0)
  frames <- NULL
  for (s in pt_secs) {
    sec <- sections[[s]]
    xi <- which(toupper(sec$comp) %in% c("X", "TX", "RX"))
    for (i in xi) {
      if (i + 2L > ncol(sec$data)) next
      nm <- sec$names[i]
      if (!nzchar(nm) || nm %in% names(pts)) next
      pts[[nm]] <- sec$data[, i:(i + 2L), drop = FALSE]
      u <- tolower(sec$unit[i])
      types[nm] <- if (s == "Trajectories") "marker" else .nexus_type(u, nm)
      units[nm] <- if (nzchar(u)) u else "mm"
    }
    if (is.null(frames)) frames <- sec$data[, 1]
  }
  points <- NULL
  if (length(pts)) {
    n <- max(vapply(pts, nrow, 1L))
    points <- array(NA_real_, dim = c(n, length(pts), 3L),
                    dimnames = list(NULL, names(pts), c("x", "y", "z")))
    for (k in seq_along(pts)) points[seq_len(nrow(pts[[k]])), k, ] <- pts[[k]]
  }
  analogs <- NULL
  arate <- NA_real_
  if (!is.null(sections$Devices)) {
    dv <- sections$Devices
    keep <- -(1:2)
    analogs <- dv$data[, keep, drop = FALSE]
    colnames(analogs) <- make.unique(paste0(dv$names[keep],
                                            ifelse(nzchar(dv$comp[keep]),
                                                   paste0("_", dv$comp[keep]), "")), sep = "_")
    arate <- dv$rate
  }
  start_time <- if (!is.null(frames) && length(frames)) (frames[1] - 1) / rate else 0
  conv <- .positions_to_mm(points, unname(types), unname(units[names(types)]))
  points <- conv$points
  units[names(types)] <- conv$units
  tr <- gait_trial(points = points, rate = rate, point_type = unname(types),
                   point_unit = unname(units), analogs = analogs, analog_rate = arate,
                   events = ev, space = "lab", start_time = start_time,
                   meta = list(system = "Vicon Nexus (CSV export)"), source = .source_label(path))
  tr$events$frame <- .time_to_frame(tr, tr$events$time)
  .log_step(tr, "read_vicon_csv", sprintf("sections = %s", paste(names(sections),
                                                                   collapse = ", ")))
}

.nexus_type <- function(unit, name) {
  if (grepl("deg", unit) || grepl("Angle", name)) return("angle")
  if (grepl("Power", name)) return("power")
  if (grepl("Moment", name)) return("moment")
  if (grepl("Force", name)) return("force")
  "virtual"
}

.nexus_events <- function(block) {
  if (length(block) < 2L) return(NULL)
  df <- utils::read.csv(text = block[-1], header = FALSE, stringsAsFactors = FALSE)
  hdr <- tolower(trimws(strsplit(block[1], ",")[[1]]))
  names(df) <- hdr[seq_len(ncol(df))]
  if (!all(c("context", "name", "time (s)") %in% names(df))) return(NULL)
  data.frame(side = df$context, type = .norm_event_type(df$name),
             time = as.numeric(df[["time (s)"]]), source = "file", method = "nexus")
}

#' Read 'OpenSim' and 'OpenCap' files
#'
#' `gait_read_trc()` reads marker trajectories from a TRC file (units are
#' converted to millimetres). `gait_read_mot()` reads an 'OpenSim' motion or
#' storage file (`.mot`, `.sto`), for example inverse kinematics results, as
#' scalar signals; rotational coordinates are returned in degrees.
#'
#' Rotational coordinates are recognised by the usual 'OpenSim' coordinate
#' names (`hip_flexion_r`, `knee_angle_l`, `pelvis_tilt`, ...) or given with
#' `angles`. Only they are converted from radians when the header says
#' `inDegrees=no`; without an `inDegrees` line they are taken as radians only
#' if no value exceeds 2 pi. Translations and centre of pressure are in metres,
#' forces in newtons and moments in newton metres; other columns (muscle
#' forces, activations) are kept unchanged without a unit.
#'
#' 'OpenCap' sessions contain both file types (`MarkerData/*.trc` and
#' `OpenSimData/Kinematics/*.mot`); read them separately and combine with
#' [gait_add_signals()].
#'
#' @param path File path.
#' @param angles For `gait_read_mot()`: optional names of the rotational
#'   columns, replacing the recognition by name.
#' @return A `gait_trial`.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim.trc", package = "gaitR")
#' gait_read_trc(f)
gait_read_trc <- function(path) {
  lines <- sub("\r$", "", readLines(path, warn = FALSE))
  # The header line with DataRate is followed by its values, the marker names
  # and the X/Y/Z line; some exports omit the PathFileType line.
  hk <- grep("^DataRate", lines)[1]
  if (is.na(hk) || length(lines) < hk + 3L) {
    cli::cli_abort("{.file {path}} is not a TRC file (no DataRate header).")
  }
  keys <- strsplit(lines[hk], "\t")[[1]]
  vals <- strsplit(lines[hk + 1L], "\t")[[1]]
  info <- stats::setNames(as.list(vals[seq_along(keys)]), trimws(keys))
  rate <- as.numeric(info$DataRate %||% info$CameraRate)
  units <- tolower(trimws(info$Units %||% "mm"))
  f_units <- switch(units, mm = 1, m = 1000, cm = 10, NA_real_)
  if (!is.finite(f_units)) {
    cli::cli_abort("Unsupported TRC coordinate unit {.val {units}}; expected mm, cm or m.")
  }
  hdr <- strsplit(lines[hk + 2L], "\t")[[1]]
  marker_names <- trimws(hdr[-(1:2)])
  marker_names <- marker_names[nzchar(marker_names)]
  dat <- lines[(hk + 4L):length(lines)]
  dat <- dat[grepl("^\\s*[0-9.-]", dat)]
  m <- do.call(rbind, lapply(strsplit(dat, "\t"), function(v) {
    v <- suppressWarnings(as.numeric(v))
    length(v) <- 2L + 3L * length(marker_names)
    v
  }))
  nm <- length(marker_names)
  arr <- array(NA_real_, dim = c(nrow(m), nm, 3L),
               dimnames = list(NULL, marker_names, c("x", "y", "z")))
  for (k in seq_len(nm)) arr[, k, ] <- m[, 2L + 3L * (k - 1L) + 1:3] * f_units
  tr <- gait_trial(points = arr, rate = rate, point_type = "marker", point_unit = "mm",
                   space = "lab", start_time = m[1, 2],
                   meta = list(system = "OpenSim TRC"), source = .source_label(path))
  .log_step(tr, "read_trc", sprintf("markers = %d, units = %s", nm, units))
}

#' @rdname gait_read_trc
#' @export
gait_read_mot <- function(path, angles = NULL) {
  lines <- sub("\r$", "", readLines(path, warn = FALSE))
  eh <- which(tolower(trimws(lines)) == "endheader")
  if (!length(eh)) cli::cli_abort("No {.code endheader} line in {.file {path}}.")
  header <- lines[seq_len(eh[1] - 1L)]
  deg_line <- grep("^inDegrees\\s*=", header, ignore.case = TRUE, value = TRUE)
  in_deg <- if (length(deg_line)) grepl("yes", deg_line[1], ignore.case = TRUE) else NA
  cols <- strsplit(trimws(lines[eh[1] + 1L]), "\t")[[1]]
  cols <- trimws(cols)
  body <- lines[(eh[1] + 2L):length(lines)]
  body <- body[nzchar(trimws(body))]
  m <- do.call(rbind, lapply(strsplit(trimws(body), "[\t ]+"), as.numeric))
  colnames(m) <- cols[seq_len(ncol(m))]
  time <- m[, 1]
  sig <- m[, -1, drop = FALSE]
  cn <- colnames(sig)
  trans <- grepl("_t[xyz]$|_p[xyz]$", cn)
  force <- grepl("force|_v[xyz]$", cn, ignore.case = TRUE) & !trans
  moment <- grepl("moment|torque", cn, ignore.case = TRUE)
  rot <- if (!is.null(angles)) cn %in% angles else
    grepl(paste0("tilt|list|rotation|flexion|extension|adduction|abduction|_angle|",
                 "bending|pro_sup|deviation|elevation|inversion|subtalar|",
                 "^(hip|knee|ankle|lumbar|arm|elbow|wrist)_"), cn, ignore.case = TRUE) &
    !trans & !force & !moment
  if (is.na(in_deg)) in_deg <- !any(rot) || any(abs(sig[, rot]) > 2 * pi, na.rm = TRUE)
  if (!in_deg) sig[, rot] <- sig[, rot] * 180 / pi
  units <- ifelse(rot, "deg", ifelse(trans, "m", ifelse(force, "N", ifelse(moment, "Nm", ""))))
  rate <- 1 / stats::median(diff(time))
  tr <- gait_trial(points = NULL, rate = rate, signals = sig, signal_unit = units,
                   space = "lab", vertical = "y", start_time = time[1],
                   meta = list(system = "OpenSim motion"), source = .source_label(path))
  .log_step(tr, "read_mot", sprintf("channels = %d, degrees = %s", ncol(sig), in_deg))
}

#' Add scalar signals to a trial
#'
#' Adds scalar time series (for example joint angles from 'OpenSim' inverse
#' kinematics) to a trial with the same frame rate, aligned by time.
#'
#' @param x A `gait_trial`.
#' @param signals A `gait_trial` holding signals (for example from
#'   [gait_read_mot()]), or a numeric matrix with one row per frame of `x`.
#' @param unit Units when `signals` is a matrix.
#' @return The modified `gait_trial`.
#' @export
gait_add_signals <- function(x, signals, unit = "") {
  if (inherits(signals, "gait_trial")) {
    s <- signals$signals
    ts <- gait_time(signals)
    tx <- gait_time(x)
    m <- vapply(seq_len(ncol(s)), function(j)
      stats::approx(ts, s[, j], xout = tx, rule = 1)$y, numeric(length(tx)))
    m <- matrix(m, nrow = length(tx), dimnames = list(NULL, colnames(s)))
    unit <- signals$signal_info$unit
    s <- m
  } else {
    s <- as.matrix(signals)
    if (nrow(s) != gait_n_frames(x)) cli::cli_abort("{.arg signals} needs one row per frame.")
  }
  x$signals <- cbind(x$signals, s)
  x$signal_info <- rbind(x$signal_info, tibble::tibble(name = colnames(s),
                                                       unit = rep_len(unit, ncol(s))))
  .log_step(x, "add_signals", sprintf("channels = %d", ncol(s)))
}
