#' Read one Motion-BIDS tracking system
#'
#' Reads the headerless numeric motion table and its explicit sidecars following
#' Motion-BIDS (BIDS 1.11.2). Each channel remains available in `signals`, with
#' its original name and unit. Complete metric `POS` triplets may additionally
#' become marker points in millimetres. Axes and reference-frame origins are
#' preserved, not reoriented. Quaternion and Euler channels remain scalar
#' signals; no joint angles, anatomical landmarks or camera calibration are
#' inferred. A full marker set is still needed for gait processing.
#'
#' A single `LATENCY` channel, in seconds, takes precedence over metadata rates.
#' Its finite, increasing timestamps must lie on a uniform grid. Missing grid
#' rows become `NA` without interpolation. The grid interval is the median
#' timestamp difference unless `rate` is supplied; this assumes most adjacent
#' rows are consecutive samples. The original first timestamp is retained as
#' `start_time`, including a nonzero device-clock offset. Without a latency
#' channel, effective sampling frequency takes precedence over nominal frequency
#' and the first sample is at zero. A common channel-specific rate that differs
#' from both metadata rates takes precedence when every channel declares it;
#' a partial conflicting declaration is rejected. Use [gait_synchronise()] for an explicit clock
#' change. Irregular timestamps require a separate, documented preprocessing
#' decision and are rejected here.
#'
#' This is a recording reader, not a BIDS validator. Resolve BIDS inheritance
#' before calling it: the default paths refer only to adjacent matching files.
#' It does not merge tracking systems, interpret `scans.tsv`, import task events,
#' or decode physiological sidecars. Missing-value codes are applied literally
#' when declared; bad channels are masked by default. Raw channel descriptions,
#' clock decisions and sidecar basenames are retained in `meta$bids_motion`.
#' Absolute source directories are not stored. Sidecar text may still contain
#' identifiers; review it and use [gait_deidentify()] before sharing.
#'
#' @param path Path to one `*_motion.tsv` (no header).
#' @param channels Path to its `*_channels.tsv` table.
#' @param metadata Path to its resolved `*_motion.json` metadata.
#' @param frames Path to its resolved `*_channels.json` frame definitions, or
#'   `NULL`. An absent adjacent file is allowed for signals-only import.
#' @param positions Explicitly include complete `POS` x/y/z triplets as points. Requires
#'   metric units and one named reference frame shared by those channels.
#' @param vertical Positive-up axis (`"x"`, `"y"`, `"z"`), or `NULL` to use the
#'   single `S` axis in the frame's declared `SpatialAxes`. Required explicitly
#'   when the declaration is missing or does not define a positive-up axis.
#' @param rate Optional positive grid rate in Hz. With latency data, timestamps
#'   must agree with this grid; without it, overrides the metadata rate.
#' @param mask_bad Replace channels marked `status = "bad"` with missing values.
#' @param max_frames Maximum output grid size; guards against accidental clock
#'   discontinuities and unexpectedly large allocations.
#' @return A `gait_trial`. Signal units and coordinates retain their source
#'   conventions; point positions alone are converted to millimetres.
#' @references
#' Jeung S et al. (2024). Motion-BIDS: an extension to the brain imaging data
#' structure to organize motion data for reproducible research.
#' \doi{10.1038/s41597-024-03559-8}.
#' @export
#' @examples
#' f <- system.file("extdata", "bids-motion", "sample_motion.tsv", package = "gaitR")
#' tr <- gait_read_bids_motion(f)
#' head(gait_time(tr))  # original nonzero device clock
#' tr$meta$bids_motion$inserted_missing_frames
#' # This excerpt has four tracked rigid bodies, not an anatomical skeleton.
#' xyz <- gait_read_bids_motion(f, positions = TRUE)
#' gait_point_names(xyz)
gait_read_bids_motion <- function(path,
  channels = sub("_motion\\.tsv$", "_channels.tsv", path),
  metadata = sub("\\.tsv$", ".json", path),
  frames = sub("_motion\\.tsv$", "_channels.json", path),
  positions = FALSE, vertical = NULL, rate = NULL, mask_bad = TRUE,
  max_frames = 1000000L) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !grepl("_motion\\.tsv$", path)) cli::cli_abort("Use one {.code *_motion.tsv} recording path.")
  for (p in list(path, channels, metadata)) {
    if (!is.character(p) || length(p) != 1L || is.na(p) || !file.exists(p))
      cli::cli_abort("The recording and explicit channel/metadata sidecars must exist.")
  }
  for (v in c("positions", "mask_bad")) {
    if (!is.logical(get(v)) || length(get(v)) != 1L || is.na(get(v)))
      cli::cli_abort("{.arg {v}} must be TRUE or FALSE.")
  }
  if (!.finite_scalar(max_frames) || max_frames < 1 || max_frames != floor(max_frames))
    cli::cli_abort("{.arg max_frames} must be a positive whole number.")
  if (!is.null(rate) && (!.finite_scalar(rate) || rate <= 0))
    cli::cli_abort("{.arg rate} must be a finite positive frequency.")
  meta <- jsonlite::fromJSON(metadata, simplifyVector = FALSE)
  ch <- utils::read.delim(channels, check.names = FALSE, stringsAsFactors = FALSE,
                        colClasses = "character", na.strings = c("n/a", "NA"), quote = "", comment.char = "")
  required <- c("name", "component", "type", "tracked_point", "units")
  if (!all(required %in% names(ch)) || !nrow(ch) || anyNA(ch$name) ||
      any(!nzchar(ch$name)) || anyDuplicated(ch$name) || anyNA(ch$type))
    cli::cli_abort("Channel descriptions require unique names and name/component/type/tracked_point/units columns.")
  nominal <- meta$SamplingFrequency
  if (!.finite_scalar(nominal) || nominal <= 0)
    cli::cli_abort("Motion metadata requires a finite positive SamplingFrequency.")
  channel_rate <- NULL
  all_channel_rates <- FALSE
  if ("sampling_frequency" %in% names(ch)) {
    cf <- suppressWarnings(as.numeric(ch$sampling_frequency))
    supplied <- !is.na(ch$sampling_frequency)
    if (any(supplied & (!is.finite(cf) | cf <= 0)) ||
        (sum(supplied) > 1L && diff(range(cf[supplied])) > max(cf[supplied]) * 1e-6))
      cli::cli_abort("Channels with different sampling frequencies must be imported separately.")
    if (any(supplied)) channel_rate <- cf[which(supplied)[1]]
    all_channel_rates <- all(supplied)
  }
  missing <- c("n/a", "NA", "NaN", "nan")
  if (!is.null(meta$MissingValues)) {
    if (!is.character(meta$MissingValues) || length(meta$MissingValues) != 1L)
      cli::cli_abort("MissingValues must declare one literal missing-value code.")
    missing <- unique(c(missing, meta$MissingValues))
  }
  raw <- tryCatch(utils::read.delim(path, header = FALSE, sep = "\t", quote = "",
       comment.char = "", colClasses = "numeric", na.strings = missing,
       check.names = FALSE, fill = FALSE, blank.lines.skip = FALSE),
       error = function(e) cli::cli_abort("Motion table must contain only numeric samples, without a header: {conditionMessage(e)}"))
  if (!nrow(raw) || ncol(raw) != nrow(ch))
    cli::cli_abort("Motion columns must match the rows of the channel table.")
  raw <- as.matrix(raw)
  colnames(raw) <- ch$name
  if (any(is.infinite(raw))) cli::cli_abort("Infinite motion samples are not allowed.")
  li <- which(ch$type == "LATENCY")
  if (length(li) > 1L) cli::cli_abort("Use one LATENCY channel for one tracking system.")
  bad <- if ("status" %in% names(ch)) which(ch$status == "bad") else integer()
  if (mask_bad && any(li %in% bad))
    cli::cli_abort("LATENCY is marked bad and cannot define the clock; review it before explicitly setting mask_bad = FALSE.")
  clock_source <- "explicit rate"
  first <- 0
  if (length(li)) {
    if (is.na(ch$units[li]) || !ch$units[li] %in% c("s", "sec", "second", "seconds"))
      cli::cli_abort("LATENCY must be expressed in seconds.")
    time <- raw[, li]
    if (any(!is.finite(time)) || any(diff(time) <= 0))
      cli::cli_abort("LATENCY samples must be finite and strictly increasing.")
    first <- time[1]
    if (is.null(rate)) {
      if (length(time) < 2L) cli::cli_abort("A one-row latency recording requires an explicit rate.")
      rate <- 1 / stats::median(diff(time))
    }
    frame <- round((time - first) * rate)
    tol <- max(1e-5 / rate, .Machine$double.eps * max(1, abs(time)) * 16)
    if (any(abs(time - first - frame / rate) > tol) || anyDuplicated(frame))
      cli::cli_abort("Irregular LATENCY timestamps do not lie on one uniform grid; resample explicitly before import.")
    frame <- frame + 1
    clock_source <- "LATENCY"
  } else {
    if (is.null(rate)) {
      effective <- .finite_scalar(meta$SamplingFrequencyEffective) && meta$SamplingFrequencyEffective > 0
      rate <- if (effective) meta$SamplingFrequencyEffective else nominal
      clock_source <- if (effective) "SamplingFrequencyEffective" else "SamplingFrequency"
      if (!is.null(channel_rate) && min(abs(channel_rate - c(rate, nominal))) > channel_rate * 1e-6) {
        if (!all_channel_rates)
          cli::cli_abort("Partially supplied channel sampling frequencies conflict with the recording rate; declare a common rate explicitly.")
        rate <- channel_rate
        clock_source <- "channel sampling_frequency"
      }
    }
    frame <- seq_len(nrow(raw))
  }
  n <- max(frame)
  if (!is.finite(n) || n > max_frames)
    cli::cli_abort("Output grid exceeds {.arg max_frames}; check the clock or raise the explicit limit.")
  if (mask_bad && length(bad)) raw[, bad] <- NA_real_
  signal <- matrix(NA_real_, n, ncol(raw), dimnames = list(NULL, ch$name))
  signal[frame, ] <- raw
  frame_meta <- list()
  if (!is.null(frames)) {
    if (!is.character(frames) || length(frames) != 1L || is.na(frames))
      cli::cli_abort("{.arg frames} must be a sidecar path or NULL.")
    if (file.exists(frames)) frame_meta <- jsonlite::fromJSON(frames, simplifyVector = FALSE)
  }
  points <- NULL
  ref <- NULL
  axes <- NULL
  pi <- which(ch$type == "POS")
  up <- NA_character_
  if (positions && length(pi)) {
    if (!"reference_frame" %in% names(ch) || anyNA(ch$reference_frame[pi]) ||
        any(!nzchar(trimws(ch$reference_frame[pi]))) || length(unique(ch$reference_frame[pi])) != 1L)
      cli::cli_abort("Position channels must share one named reference frame; use positions = FALSE to retain scalar channels.")
    ref <- ch$reference_frame[pi[1]]
    if (anyNA(ch$tracked_point[pi]) || any(!nzchar(ch$tracked_point[pi])))
      cli::cli_abort("Position channels need tracked_point labels.")
    labels <- unique(ch$tracked_point[pi])
    points <- array(NA_real_, c(n, length(labels), 3L),
                    dimnames = list(NULL, labels, c("x", "y", "z")))
    for (j in seq_along(labels)) {
      ix <- pi[ch$tracked_point[pi] == labels[j]]
      if (length(ix) != 3L || !setequal(ch$component[ix], c("x", "y", "z")))
        cli::cli_abort("Each position needs exactly one x, y and z channel; use positions = FALSE for incomplete positions.")
      ix <- ix[match(c("x", "y", "z"), ch$component[ix])]
      mult <- c(mm = 1, cm = 10, m = 1000)[ch$units[ix]]
      if (anyNA(mult)) cli::cli_abort("Position units must be mm, cm or m; virtual or unknown lengths cannot be treated as laboratory positions.")
      points[, j, ] <- sweep(signal[, ix, drop = FALSE], 2L, mult, "*")
    }
    axes <- frame_meta$reference_frame$Levels[[ref]]$SpatialAxes
    if (!is.null(vertical)) {
      if (!is.character(vertical) || length(vertical) != 1L || is.na(vertical) ||
          !vertical %in% c("x", "y", "z")) cli::cli_abort("{.arg vertical} must identify the positive-up x, y or z axis.")
      up <- vertical
    } else if (is.character(axes) && length(axes) == 1L && nchar(axes) == 3L &&
               sum(strsplit(axes, "", fixed = TRUE)[[1]] == "S") == 1L) {
      up <- c("x", "y", "z")[which(strsplit(axes, "", fixed = TRUE)[[1]] == "S")]
    } else cli::cli_abort("Declare the positive-up vertical axis explicitly, or supply SpatialAxes with one S axis; use positions = FALSE for signals only.")
  }
  info <- list(channels = ch, metadata = meta, frames = frame_meta,
    clock_source = clock_source, original_start_time = first,
    source_rows = nrow(raw), inserted_missing_frames = n - nrow(raw),
    masked_channels = if (mask_bad) ch$name[bad] else character(),
    reference_frame = ref, spatial_axes = axes,
    coordinate_transform = "source axes retained; metric positions converted to mm",
    files = list(motion = .source_label(path), channels = .source_label(channels),
                 metadata = .source_label(metadata),
                 frames = if (is.null(frames)) NULL else .source_label(frames)))
  gait_trial(points = points, rate = rate, point_type = "marker", point_unit = "mm",
    signals = signal, signal_unit = ifelse(is.na(ch$units), "", ch$units),
    vertical = up, start_time = first, source = .source_label(path),
    meta = list(system = "Motion-BIDS", bids_motion = info))
}
