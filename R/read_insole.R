#' Read a clip from the published Insole-GAITRite release
#'
#' Imports one foot's numeric signals from version 1 of the public
#' Insole-GAITRite dataset (Zenodo record 19662017). This reader is specific to
#' that release's 41-column `L.csv`/`R.csv` layout; it is not a general vendor
#' reader. It preserves 32 pressure-channel values, six inertial-channel values,
#' two centre-of-pressure channels and the supplied total. No calibration or
#' physical-unit conversion is applied: their unit is `"raw"` because the CSV
#' files do not declare sensor scaling. COP values are not laboratory positions
#' and the result contains no 3D points or force plates.
#'
#' The CSV files contain no timestamps. The default 64 Hz comes from the
#' release's nominal sampling frequency. Sample zero is placed at time zero;
#' lost samples or clock drift cannot be established from these tables. Left
#' and right recordings are imported separately, without assuming that their
#' first rows are synchronized.
#'
#' If present, `gaitrite_test.csv` is read into
#' `meta$insole_gaitrite$reference_contacts`, retaining original contact-time
#' fields and the source clock. This table includes both feet (`Foot` code 0
#' is left, 1 is right in the accompanying GaitScope software). Optional
#' `sync_auto.json` is retained as auxiliary metadata. Its offsets are not
#' applied: the release does not provide a complete transformation contract.
#' Reference contacts are deliberately absent from `x$events` until a common
#' clock has been established explicitly, for example with [gait_synchronise()].
#'
#' This verifies a file format, not agreement between wearable and walkway
#' measurements. No subject names, acquisition dates or absolute directories
#' are extracted from the reference export. Input-file provenance retains only
#' basenames. Auxiliary synchronization metadata is retained verbatim and may
#' contain free text or paths; review it before sharing and use [gait_deidentify()]
#' where appropriate.
#'
#' @param path A clip directory containing `L.csv` and/or `R.csv`, with optional
#'   `gaitrite_test.csv` and `sync_auto.json` from the same published clip.
#' @param side Foot to import. Each call returns one recording.
#' @param rate Positive sample frequency. Defaults to the published nominal
#'   64 Hz; supply another value only with an independently established clock.
#' @return A signals-only `gait_trial`. The `signal_info` table identifies each
#'   channel's group and side. Raw reference contacts and synchronization
#'   metadata remain separate under `meta$insole_gaitrite`.
#' @references
#' Dobrescu CC et al. (2026). An Open Insole-Based Plantar Pressure Dataset at
#' Varying Cadences Compared Against GAITRite, version 1.
#' \doi{10.5281/zenodo.19662017}. CC BY 4.0.
#' @export
#' @examples
#' clip <- system.file("extdata", "insole-gaitrite", package = "gaitR")
#' tr <- gait_read_insole_gaitrite(clip, side = "left")
#' range(gait_time(tr))  # nominal sample clock, not the GAITRite clock
#' head(tr$signals[, c("PressureSensor 0", "PressureSensor 1", "sumP")])
#' tr$meta$insole_gaitrite$reference_contacts
gait_read_insole_gaitrite <- function(path, side = c("left", "right"), rate = 64) {
  rate_basis <- if (missing(rate)) "published nominal frequency" else "caller-supplied frequency"
  side <- match.arg(side)
  if (!is.character(path) || length(path) != 1L || is.na(path) || !dir.exists(path))
    cli::cli_abort("{.arg path} must be a clip directory from Insole-GAITRite release 1.")
  if (!.finite_scalar(rate) || rate <= 0)
    cli::cli_abort("{.arg rate} must be a finite positive frequency.")
  file <- file.path(path, if (side == "left") "L.csv" else "R.csv")
  if (!file.exists(file)) cli::cli_abort("The selected foot file {.file {basename(file)}} is missing.")
  expected <- c(paste("PressureSensor", 0:31), paste0("Accelerometer", c("X", "Y", "Z")),
                paste0("Gyroscope", c("X", "Y", "Z")), "copX", "copY", "sumP")
  d <- tryCatch(utils::read.csv(file, check.names = FALSE, colClasses = "numeric",
       na.strings = c("", "NA", "NaN", "nan")),
       error = function(e) cli::cli_abort("Insole samples must be numeric: {conditionMessage(e)}"))
  if (!nrow(d) || anyDuplicated(names(d)) || !setequal(names(d), expected) || ncol(d) != 41L)
    cli::cli_abort("Expected the release-1 41-column insole schema, with PressureSensor 0 through 31 and the nine auxiliary channels.")
  signals <- as.matrix(d[, expected, drop = FALSE])
  if (any(is.infinite(signals))) cli::cli_abort("Infinite insole samples are not allowed.")
  reference_file <- file.path(path, "gaitrite_test.csv")
  contacts <- NULL
  if (file.exists(reference_file)) {
    # Quoted pressure payloads contain control bytes, including Ctrl-Z, which
    # is an end-of-file marker in Windows text-mode connections.
    reference_text <- rawToChar(readBin(reference_file, "raw",
                                        n = file.info(reference_file)$size))
    ref <- utils::read.delim(text = reference_text, sep = ";", check.names = FALSE,
      stringsAsFactors = FALSE, colClasses = "character", quote = "\"", comment.char = "",
      na.strings = c("", "NA", "NaN", "nan"))
    fields <- c("Event", "Foot", "FirstContact", "FootFlat", "LastContact")
    if (!all(fields %in% names(ref)) || anyDuplicated(names(ref)))
      cli::cli_abort("Reference contacts require Event, Foot, FirstContact, FootFlat and LastContact columns from this release.")
    value <- lapply(ref[, fields, drop = FALSE], function(z) {
      y <- suppressWarnings(as.numeric(z))
      if (any(!is.na(z) & !is.finite(y))) cli::cli_abort("Reference contact fields must be numeric or missing.")
      y
    })
    if (anyNA(value$Foot) || any(!value$Foot %in% c(0, 1)))
      cli::cli_abort("The release defines Foot = 0 for left and Foot = 1 for right.")
    if (any(value$FirstContact > value$LastContact, na.rm = TRUE))
      cli::cli_abort("Reference FirstContact must not follow LastContact.")
    contacts <- tibble::tibble(event = value$Event,
      side = ifelse(value$Foot == 0, "left", "right"),
      FirstContact = value$FirstContact, FootFlat = value$FootFlat, LastContact = value$LastContact)
  }
  sync_file <- file.path(path, "sync_auto.json")
  sync <- NULL
  if (file.exists(sync_file)) {
    sync_text <- paste(readLines(sync_file, warn = FALSE), collapse = "\n")
    if (!startsWith(trimws(sync_text), "{"))
      cli::cli_abort("Synchronization metadata must be a JSON object.")
    sync <- jsonlite::fromJSON(sync_text, simplifyVector = FALSE)
  }
  info <- list(release = "Zenodo 19662017, version 1", doi = "10.5281/zenodo.19662017",
    side = side, nominal_rate = 64, rate_basis = rate_basis,
    clock = "sample index / rate; not synchronized with the other foot or reference",
    units = "raw source values; calibration and physical scaling are not supplied in the CSV",
    reference_contacts = contacts, reference_clock = "original GAITRite clock; unaligned",
    sync_metadata = sync, sync_applied = FALSE,
    files = list(insole = basename(file),
      reference = if (file.exists(reference_file)) basename(reference_file) else NULL,
      synchronization = if (file.exists(sync_file)) basename(sync_file) else NULL))
  x <- gait_trial(rate = rate, signals = signals, signal_unit = "raw", source = basename(file),
    meta = list(system = "Insole-GAITRite release 1", insole_gaitrite = info))
  x$signal_info$group <- c(rep("pressure", 32), rep("accelerometer", 3),
                           rep("gyroscope", 3), rep("cop", 2), "total")
  x$signal_info$side <- side
  x
}
