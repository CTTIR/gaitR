#' Read a C3D file
#'
#' Reads 3D point trajectories (markers and model outputs such as joint
#' angles), analog channels (force plates, EMG) and events from a C3D file. The
#' default engine is written in pure R and supports Intel, DEC and MIPS byte
#' orders, integer and floating point storage, files with more than 65535
#' frames, point residuals (invalid samples become `NA`) and more than 255
#' points or channels.
#'
#' Labels written with a subject prefix (for example `"Name:LASI"`) are
#' returned without the prefix. Person names in the `SUBJECTS` group and in
#' label prefixes are dropped unless `identifiers = "keep"`, because C3D files
#' from clinical labs often contain the participant's name.
#'
#' Point types are taken from the `POINT:ANGLES`, `FORCES`, `MOMENTS`,
#' `POWERS` and `SCALARS` parameters (written by 'Vicon Nexus' for model
#' outputs); all other points are markers.
#'
#' @param path Path to a `.c3d` file.
#' @param engine `"r"` (default, pure R), `"c3dr"` (the 'c3dr' package) or
#'   `"ezc3d"` (the 'ezc3d' Python package through 'reticulate').
#' @param identifiers `"drop"` (default) removes person names from labels and
#'   parameters; `"keep"` retains them.
#' @param zero_as_missing Treat points that are exactly `(0, 0, 0)` as missing.
#'   Some writers mark gaps this way instead of using a negative residual.
#' @param keep_parameters Keep the full parameter section in
#'   `x$provenance$c3d_parameters`.
#'
#' @return A `gait_trial` in `"lab"` space.
#' @references Motion Lab Systems (2008). The C3D File Format: User Guide.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
#' tr <- gait_read_c3d(f)
#' tr
gait_read_c3d <- function(path, engine = c("r", "c3dr", "ezc3d"),
                          identifiers = c("drop", "keep"),
                          zero_as_missing = TRUE, keep_parameters = TRUE) {
  engine <- match.arg(engine)
  identifiers <- match.arg(identifiers)
  if (!file.exists(path)) cli::cli_abort("File {.file {path}} does not exist.")
  raw_obj <- switch(engine,
    r = .c3d_read_raw(path),
    c3dr = .c3d_via_c3dr(path),
    ezc3d = .c3d_via_ezc3d(path)
  )
  .c3d_to_trial(raw_obj, path, engine, identifiers, zero_as_missing, keep_parameters)
}

# ---- binary helpers ------------------------------------------------------------

.rd_int <- function(raw, pos, n = 1L, size = 2L, signed = TRUE, endian = "little") {
  readBin(raw[pos:(pos + n * size - 1L)], "integer", n = n, size = size,
          signed = if (size == 2L) signed else TRUE, endian = endian)
}

.rd_float <- function(raw, pos, n = 1L, fmt = "intel") {
  b <- raw[pos:(pos + 4L * n - 1L)]
  .decode_floats(b, fmt)
}

.decode_floats <- function(b, fmt) {
  if (fmt == "mips") return(readBin(b, "double", n = length(b) %/% 4L, size = 4L, endian = "big"))
  if (fmt == "dec") {
    n <- length(b) %/% 4L
    base <- (seq_len(n) - 1L) * 4L
    idx <- as.vector(rbind(base + 3L, base + 4L, base + 1L, base + 2L))
    return(readBin(b[idx], "double", n = n, size = 4L, endian = "little") / 4)
  }
  readBin(b, "double", n = length(b) %/% 4L, size = 4L, endian = "little")
}

.encode_dec_floats <- function(x) {
  b <- writeBin(as.double(x) * 4, raw(), size = 4L, endian = "little")
  n <- length(x)
  base <- (seq_len(n) - 1L) * 4L
  b[as.vector(rbind(base + 3L, base + 4L, base + 1L, base + 2L))]
}

.u16 <- function(v) ifelse(v < 0, v + 65536L, v)

# ---- pure R reader -------------------------------------------------------------

.c3d_read_raw <- function(path) {
  size <- file.info(path)$size
  raw <- readBin(path, "raw", n = size)
  if (length(raw) < 512L) cli::cli_abort("{.file {path}} is too short to be a C3D file.")
  if (as.integer(raw[2]) != 80L) cli::cli_abort("{.file {path}} is not a C3D file (no 0x50 key).")
  pblock <- as.integer(raw[1])
  pstart <- (pblock - 1L) * 512L
  proc <- as.integer(raw[pstart + 4L])
  fmt <- switch(as.character(proc), "84" = "intel", "85" = "dec", "86" = "mips",
                cli::cli_abort("Unknown C3D processor type {proc}."))
  en <- if (fmt == "mips") "big" else "little"
  w <- function(k, signed = FALSE) .rd_int(raw, 2L * k - 1L, signed = signed, endian = en)
  h <- list(
    n_points = w(2), analog_total = w(3), first_frame = w(4), last_frame = w(5),
    scale = .rd_float(raw, 13L, fmt = fmt), data_start = w(9),
    analog_per_frame = w(10), rate = .rd_float(raw, 21L, fmt = fmt)
  )
  params <- .c3d_read_params(raw, pstart, fmt, en)
  pg <- function(g, p) params[[g]][[p]]

  n_points <- h$n_points
  used <- pg("POINT", "USED")
  if (!is.null(used)) n_points <- .u16(used[1])
  rate <- h$rate
  if (!is.null(pg("POINT", "RATE"))) rate <- pg("POINT", "RATE")[1]
  scale <- h$scale
  if (!is.null(pg("POINT", "SCALE"))) scale <- pg("POINT", "SCALE")[1]
  is_float <- scale < 0
  data_start <- h$data_start
  if (!is.null(pg("POINT", "DATA_START"))) data_start <- .u16(pg("POINT", "DATA_START")[1])

  n_analog_ch <- if (!is.null(pg("ANALOG", "USED"))) .u16(pg("ANALOG", "USED")[1]) else 0L
  analog_rate <- if (!is.null(pg("ANALOG", "RATE"))) pg("ANALOG", "RATE")[1] else NA_real_
  per_frame_analog <- if (n_analog_ch > 0L) {
    if (h$analog_per_frame > 0L) h$analog_per_frame else
      as.integer(round(analog_rate / rate))
  } else 0L
  if (n_analog_ch > 0L && (is.na(analog_rate) || analog_rate <= 0)) {
    analog_rate <- rate * per_frame_analog
  }

  first <- h$first_frame
  last <- h$last_frame
  ts <- pg("TRIAL", "ACTUAL_START_FIELD")
  te <- pg("TRIAL", "ACTUAL_END_FIELD")
  if (!is.null(ts) && length(ts) >= 2L) first <- .u16(ts[1]) + .u16(ts[2]) * 65536
  if (!is.null(te) && length(te) >= 2L) last <- .u16(te[1]) + .u16(te[2]) * 65536
  # Without a TRIAL group the 16-bit header limits the frame count; POINT:FRAMES
  # (integer, possibly stored as unsigned 16 bit, or float) may hold more.
  pf <- pg("POINT", "FRAMES")
  if (is.null(te) && !is.null(pf) && length(pf) >= 1L && is.finite(pf[1])) {
    nf <- if (is.integer(pf) && pf[1] < 0) pf[1] + 65536 else pf[1]
    if (nf > last - first + 1) last <- first + nf - 1
  }
  n_frames <- as.integer(last - first + 1)
  bytes_val <- if (is_float) 4L else 2L
  per_frame <- n_points * 4L + per_frame_analog * n_analog_ch
  offset <- (data_start - 1L) * 512L
  avail <- if (per_frame > 0L) (length(raw) - offset) %/% (per_frame * bytes_val) else 0L
  if (n_frames <= 0L || n_frames > avail) n_frames <- as.integer(avail)

  nval <- n_frames * per_frame
  block <- raw[offset + seq_len(nval * bytes_val)]
  vals <- if (is_float) .decode_floats(block, fmt) else
    readBin(block, "integer", n = nval, size = 2L, signed = TRUE, endian = en)
  m <- matrix(vals, nrow = per_frame, ncol = n_frames)

  points <- NULL
  residual <- NULL
  if (n_points > 0L) {
    pidx <- seq_len(n_points * 4L)
    arr <- array(m[pidx, , drop = FALSE], dim = c(4L, n_points, n_frames))
    xyz <- arr[1:3, , , drop = FALSE]
    res <- arr[4, , , drop = FALSE]
    if (!is_float) xyz <- xyz * abs(scale)
    points <- aperm(xyz, c(3L, 2L, 1L))
    residual <- t(matrix(res, nrow = n_points, ncol = n_frames))
  }
  analogs <- NULL
  if (n_analog_ch > 0L && per_frame_analog > 0L) {
    aidx <- n_points * 4L + seq_len(per_frame_analog * n_analog_ch)
    a <- m[aidx, , drop = FALSE]
    fmt_a <- pg("ANALOG", "FORMAT")
    unsigned <- isTRUE(toupper(trimws(fmt_a[1])) == "UNSIGNED")
    if (!is_float && unsigned) a[a < 0] <- a[a < 0] + 65536
    a <- matrix(as.vector(a), nrow = n_analog_ch)
    analogs <- t(a)
    # More than 255 channels continue in OFFSET2, SCALE2, ...
    more <- function(name) {
      v <- pg("ANALOG", name)
      k <- 2L
      while (!is.null(nxt <- pg("ANALOG", paste0(name, k)))) {
        v <- c(v, nxt)
        k <- k + 1L
      }
      v
    }
    off <- more("OFFSET")
    sc <- more("SCALE")
    gs <- pg("ANALOG", "GEN_SCALE")
    off <- if (is.null(off)) rep(0, n_analog_ch) else rep_len(off, n_analog_ch)
    # offsets are stored as signed 16-bit integers; unsigned data need them
    # unsigned as well
    if (unsigned) off <- .u16(off)
    sc <- if (is.null(sc)) rep(1, n_analog_ch) else rep_len(sc, n_analog_ch)
    gs <- if (is.null(gs)) 1 else gs[1]
    analogs <- sweep(sweep(analogs, 2L, off, "-"), 2L, sc * gs, "*")
  }
  list(params = params, rate = rate, first_frame = first, points = points,
       residual = residual, residual_scale = abs(scale), is_float = is_float,
       analogs = analogs, analog_rate = analog_rate, format = fmt)
}

.c3d_read_params <- function(raw, pstart, fmt, en) {
  ptr <- pstart + 5L
  n <- length(raw)
  gid2name <- character(0)
  groups <- list()
  pending <- list()
  repeat {
    if (ptr + 1L > n) break
    nlen <- readBin(raw[ptr], "integer", size = 1L, signed = TRUE)
    gid <- readBin(raw[ptr + 1L], "integer", size = 1L, signed = TRUE)
    if (nlen == 0L || gid == 0L) break
    ptr <- ptr + 2L
    nm <- toupper(trimws(rawToChar(raw[ptr:(ptr + abs(nlen) - 1L)])))
    ptr <- ptr + abs(nlen)
    here <- ptr
    nextoff <- .rd_int(raw, ptr, endian = en)
    ptr <- ptr + 2L
    if (gid < 0L) {
      gid2name[as.character(-gid)] <- nm
      if (is.null(groups[[nm]])) groups[[nm]] <- list()
    } else {
      eltype <- readBin(raw[ptr], "integer", size = 1L, signed = TRUE)
      ndim <- as.integer(raw[ptr + 1L])
      ptr <- ptr + 2L
      dims <- if (ndim > 0L) as.integer(raw[ptr:(ptr + ndim - 1L)]) else integer(0)
      ptr <- ptr + ndim
      nelem <- if (length(dims)) prod(dims) else 1L
      nbytes <- nelem * abs(eltype)
      val <- if (nbytes > 0L) {
        .c3d_decode_param(raw[ptr:(ptr + nbytes - 1L)], eltype, dims, fmt, en)
      } else if (eltype == -1L) character(0) else numeric(0)
      pending[[length(pending) + 1L]] <- list(gid = gid, name = nm, value = val)
    }
    if (nextoff == 0L) break
    ptr <- here + nextoff
    if (ptr > n) break
  }
  for (p in pending) {
    g <- gid2name[as.character(p$gid)]
    if (is.na(g)) g <- paste0("GROUP", p$gid)
    if (is.null(groups[[g]])) groups[[g]] <- list()
    groups[[g]][[p$name]] <- p$value
  }
  groups
}

.c3d_decode_param <- function(b, eltype, dims, fmt, en) {
  if (eltype == -1L) {
    chr <- function(bb) {
      bb[bb == as.raw(0)] <- as.raw(32)
      trimws(rawToChar(bb))
    }
    if (length(dims) >= 2L) {
      wdt <- dims[1]
      cnt <- prod(dims[-1])
      if (wdt == 0L || cnt == 0L) return(character(0))
      return(vapply(seq_len(cnt), function(i) chr(b[((i - 1L) * wdt + 1L):(i * wdt)]),
                    character(1)))
    }
    return(chr(b))
  }
  if (eltype == 1L) return(as.integer(b))
  if (eltype == 2L) return(readBin(b, "integer", n = length(b) %/% 2L, size = 2L,
                                    signed = TRUE, endian = en))
  if (eltype == 4L) {
    v <- .decode_floats(b, fmt)
    if (length(dims) >= 2L) v <- array(v, dim = dims)
    return(v)
  }
  b
}

# ---- conversion to gait_trial -------------------------------------------------

.c3d_labels <- function(params, group, base, n) {
  g <- params[[group]]
  if (is.null(g)) return(character(0))
  lab <- character(0)
  for (s in c("", as.character(2:20))) {
    v <- g[[paste0(base, s)]]
    if (is.null(v)) {
      if (s != "") break
      next
    }
    lab <- c(lab, v)
  }
  # n = 0: all labels of the parameter (and its continuations)
  if (n <= 0L) return(trimws(lab))
  if (length(lab) < n) lab <- c(lab, paste0(substr(group, 1, 1), seq(length(lab) + 1L, n)))
  lab[seq_len(n)]
}

.c3d_to_trial <- function(obj, path, engine, identifiers, zero_as_missing, keep_parameters) {
  params <- obj$params
  n_points <- if (is.null(obj$points)) 0L else dim(obj$points)[2]
  labels <- .c3d_labels(params, "POINT", "LABELS", n_points)
  person_terms <- character(0)
  subj <- params$SUBJECTS
  if (!is.null(subj)) person_terms <- unique(c(subj$NAMES, subj$LABEL_PREFIXES))
  person_terms <- c(person_terms, params$EVENT$SUBJECTS, params$ANALYSIS$SUBJECTS)
  person_terms <- sub(":$", "", trimws(person_terms[nzchar(trimws(person_terms))]))
  prefixes <- ifelse(grepl(":", labels), sub(":.*$", "", labels), "")
  person_terms <- unique(c(person_terms, prefixes[nzchar(prefixes)]))
  stripped <- sub("^.*:", "", labels)
  # The most frequent prefix is the measured subject and is removed; labels
  # of further subjects or props keep a neutral prefix (S2:, S3:, ...).
  pt <- table(prefixes[nzchar(prefixes)])
  if (length(pt) > 1L) {
    up <- names(sort(pt, decreasing = TRUE))
    num <- match(prefixes, up)
    stripped <- ifelse(nzchar(prefixes) & num > 1L, paste0("S", num, ":", stripped), stripped)
  }
  stripped <- make.unique(trimws(stripped), sep = "_")

  types <- rep("marker", n_points)
  units <- rep("mm", n_points)
  pu <- params$POINT
  if (!is.null(pu$UNITS) && length(pu$UNITS)) units[] <- tolower(pu$UNITS[1])
  for (tp in list(c("ANGLES", "angle", "deg"), c("FORCES", "force", "N/kg"),
                  c("MOMENTS", "moment", "Nmm/kg"), c("POWERS", "power", "W/kg"),
                  c("SCALARS", "scalar", ""))) {
    labs <- .c3d_labels(params, "POINT", tp[1], 0L)
    if (!length(labs)) next
    hit <- sub("^.*:", "", labels) %in% sub("^.*:", "", trimws(labs))
    types[hit] <- tp[2]
    unit_par <- pu[[paste0(sub("S$", "", tp[1]), "_UNITS")]]
    units[hit] <- if (!is.null(unit_par) && nzchar(unit_par[1])) unit_par[1] else tp[3]
  }

  points <- obj$points
  if (n_points > 0L) {
    dimnames(points) <- list(NULL, stripped, c("x", "y", "z"))
    if (!is.null(obj$residual)) {
      bad <- obj$residual < 0
      for (k in 1:3) points[, , k][bad] <- NA_real_
    }
    if (zero_as_missing) {
      zero <- points[, , 1] == 0 & points[, , 2] == 0 & points[, , 3] == 0
      zero[is.na(zero)] <- FALSE
      for (k in 1:3) points[, , k][zero] <- NA_real_
    }
  } else {
    points <- NULL
  }

  analogs <- obj$analogs
  a_units <- ""
  if (!is.null(analogs)) {
    alab <- .c3d_labels(params, "ANALOG", "LABELS", ncol(analogs))
    colnames(analogs) <- make.unique(trimws(alab), sep = "_")
    au <- params$ANALOG$UNITS
    if (!is.null(au)) a_units <- rep_len(c(au, rep("", ncol(analogs))), ncol(analogs))
  }

  start_time <- (obj$first_frame - 1) / obj$rate
  events <- .c3d_events(params)
  meta <- list(system = .c3d_system(params))
  anthro <- .c3d_anthropometry(params)
  if (length(anthro)) meta$anthropometry <- anthro
  if (identifiers == "keep" && length(person_terms)) meta$subject_name <- person_terms

  conv <- .positions_to_mm(points, types, units)
  points <- conv$points
  units <- conv$units
  tr <- gait_trial(points = points, rate = obj$rate, point_type = types,
                   point_unit = units, analogs = analogs,
                   analog_rate = obj$analog_rate, analog_unit = a_units,
                   events = events, space = "lab", vertical = NA_character_,
                   start_time = start_time, meta = meta, source = .source_label(path))
  tr$events$frame <- .time_to_frame(tr, tr$events$time)
  if (keep_parameters) {
    if (identifiers == "drop") params <- .c3d_strip_identifiers(params, person_terms)
    tr$provenance$c3d_parameters <- params
  }
  tr$provenance$md5 <- unname(tools::md5sum(path))
  tr$provenance$file_name <- if (identifiers == "drop" && .contains_terms(basename(path), person_terms))
    "<removed>" else basename(path)
  if (identifiers == "drop" && length(person_terms)) {
    tr$provenance$source <- "<c3d file, identifiers removed>"
    lg <- tr$provenance$log
    lg$details[lg$step == "create"] <- "source = <c3d file, identifiers removed>"
    tr$provenance$log <- lg
    cli::cli_inform(c(i = "Removed person identifiers from {.file {basename(path)}}.",
                      " " = "Use {.code identifiers = \"keep\"} to retain them."),
                    .frequency = "once", .frequency_id = "gaitR_c3d_identifiers")
  }
  .log_step(tr, "read_c3d", sprintf("engine = %s, format = %s, frames = %d, points = %d",
                                    engine, obj$format %||% "?", gait_n_frames(tr), n_points))
}

.contains_terms <- function(s, terms) {
  terms <- terms[nchar(terms) >= 3L]
  any(vapply(terms, function(t) grepl(t, s, fixed = TRUE, ignore.case = FALSE), logical(1)))
}

# Removes person identifiers from C3D parameters: the subject name groups,
# "Name:" prefixes of labels and model outputs, and every occurrence of a
# known person term in any text parameter.
.c3d_strip_identifiers <- function(params, terms = character(0)) {
  terms <- unique(c(terms, params$SUBJECTS$NAMES, params$SUBJECTS$LABEL_PREFIXES,
                    params$EVENT$SUBJECTS, params$ANALYSIS$SUBJECTS))
  terms <- sub(":$", "", trimws(terms))
  terms <- terms[nchar(terms) >= 3L]
  terms <- terms[order(-nchar(terms))]
  if (!is.null(params$SUBJECTS)) {
    params$SUBJECTS$NAMES <- NULL
    params$SUBJECTS$LABEL_PREFIXES <- NULL
  }
  params$EVENT$SUBJECTS <- NULL
  params$ANALYSIS$SUBJECTS <- NULL
  point_lists <- c("ANGLES", "FORCES", "MOMENTS", "POWERS", "SCALARS", "MODELED_MARKERS",
                   "REACTIONS")
  for (g in names(params)) {
    for (p in names(params[[g]])) {
      v <- params[[g]][[p]]
      if (!is.character(v)) next
      if (grepl("LABELS|DESCRIPTIONS", p) || (g == "POINT" && sub("[0-9]+$", "", p) %in% point_lists)) {
        v <- sub("^[^:]*:", "", v)
      }
      for (t in terms) v <- gsub(t, "<removed>", v, fixed = TRUE)
      params[[g]][[p]] <- v
    }
  }
  params
}

.c3d_system <- function(params) {
  m <- params$MANUFACTURER
  if (is.null(m)) return(NA_character_)
  parts <- trimws(unlist(c(m$COMPANY, m$SOFTWARE, m$VERSION_LABEL)))
  parts <- parts[nzchar(parts)]
  # Drop parts already contained in a later one ("gaitR", "gaitR 0.1.0").
  keep <- vapply(seq_along(parts), function(i) {
    !any(vapply(parts[-i], function(o) startsWith(o, parts[i]) && o != parts[i], logical(1)))
  }, logical(1))
  paste(unique(parts[keep]), collapse = " ")
}

.c3d_anthropometry <- function(params) {
  pr <- params$PROCESSING
  if (is.null(pr)) return(list())
  keep <- intersect(names(pr), c("HEIGHT", "BODYMASS", "LEFTLEGLENGTH", "RIGHTLEGLENGTH",
                                 "LEFTKNEEWIDTH", "RIGHTKNEEWIDTH", "LEFTANKLEWIDTH",
                                 "RIGHTANKLEWIDTH"))
  # Values are stored as 32-bit floats: round away the conversion noise
  # (79.3000030517578 -> 79.3).
  out <- lapply(pr[keep], function(v) signif(as.numeric(v[1]), 6))
  names(out) <- tolower(names(out))
  out
}

.c3d_events <- function(params) {
  E <- params$EVENT
  if (is.null(E) || is.null(E$USED) || .u16(E$USED[1]) == 0L) return(NULL)
  n <- .u16(E$USED[1])
  gather <- function(base) {
    out <- NULL
    for (s in c("", as.character(2:20))) {
      v <- E[[paste0(base, s)]]
      if (is.null(v)) {
        if (s != "") break
        next
      }
      out <- c(out, as.vector(v))
    }
    out
  }
  ctx <- gather("CONTEXTS")
  lab <- gather("LABELS")
  tm <- gather("TIMES")
  if (is.null(lab) || is.null(tm)) return(NULL)
  tm <- matrix(tm, nrow = 2L)
  time <- tm[1, ] * 60 + tm[2, ]
  n <- min(n, length(lab), length(time))
  if (is.null(ctx)) ctx <- rep("General", n)
  lab <- trimws(lab[seq_len(n)])
  side <- .norm_side(ctx[seq_len(n)])
  # Without a context the side can be part of the label: LHS, RTO, Left Foot
  # Strike, R_FS
  m <- side == "none" & grepl("^([LR]|left|right)[ _.-]?[A-Za-z]", lab, ignore.case = TRUE)
  if (any(m)) {
    pre <- tolower(sub("^(left|right|[LR]).*$", "\\1", lab[m], ignore.case = TRUE))
    rest <- sub("^(left|right|[LR])[ _.-]?", "", lab[m], ignore.case = TRUE)
    known <- .norm_event_type(rest) %in% c("foot_strike", "foot_off") |
      tolower(rest) %in% c("on", "off")
    idx <- which(m)[known]
    side[idx] <- .norm_side(pre[known])
    lab[idx] <- rest[known]
  }
  type <- .norm_event_type(lab)
  out <- data.frame(side = side, type = type, time = time[seq_len(n)],
                    source = "file", method = "c3d", stringsAsFactors = FALSE)
  # Some exports keep events without a time (NaN); they carry no information.
  out[is.finite(out$time), , drop = FALSE]
}

# ---- alternative engines -----------------------------------------------------------

.c3d_via_c3dr <- function(path) {
  rlang::check_installed("c3dr", reason = "to read C3D files with engine = \"c3dr\".")
  d <- c3dr::c3d_read(path)
  p <- d$parameters
  params <- lapply(p, function(g) {
    stats::setNames(lapply(g, function(v) v), toupper(names(g)))
  })
  names(params) <- toupper(names(params))
  hdr <- d$header
  n_frames <- length(d$data)
  n_points <- if (n_frames) length(d$data[[1]]) else 0L
  pts <- array(NA_real_, dim = c(n_frames, n_points, 3L))
  for (f in seq_len(n_frames)) {
    for (i in seq_len(n_points)) pts[f, i, ] <- d$data[[f]][[i]][1:3]
  }
  res <- if (is.matrix(d$residuals)) unname(d$residuals) else matrix(0, n_frames, n_points)
  analogs <- NULL
  if (length(d$analog) && length(d$analog[[1]])) {
    analogs <- do.call(rbind, lapply(d$analog, function(a) as.matrix(a)))
  }
  first <- params$TRIAL$ACTUAL_START_FIELD
  first <- if (length(first)) first[1] + 65536 * (if (length(first) > 1L) first[2] else 0) else 1
  rate <- hdr$framerate %||% hdr$frate %||% params$POINT$RATE
  list(params = params, rate = as.numeric(rate), first_frame = first,
       points = pts, residual = res, residual_scale = 1, is_float = TRUE,
       analogs = analogs, analog_rate = as.numeric(rate) * (hdr$analogperframe %||% 0),
       format = "c3dr")
}

.c3d_via_ezc3d <- function(path) {
  rlang::check_installed("reticulate", reason = "to use the Python engine \"ezc3d\".")
  if (!reticulate::py_module_available("ezc3d")) {
    cli::cli_abort(c("The Python module {.pkg ezc3d} is not available.",
                     i = "Install it with {.code reticulate::py_install(\"ezc3d\")}."))
  }
  ez <- reticulate::import("ezc3d", convert = FALSE)
  c <- ez$c3d(path)
  pr <- reticulate::py_to_r(c[["parameters"]])
  params <- lapply(pr[setdiff(names(pr), "header")], function(g) {
    out <- lapply(g[!names(g) %in% "__METADATA__"], function(v) {
      if (is.list(v) && !is.null(v$value)) unlist(v$value) else NULL
    })
    names(out) <- toupper(names(out))
    out
  })
  names(params) <- toupper(names(params))
  pts <- reticulate::py_to_r(c[["data"]][["points"]])
  first <- params$TRIAL$ACTUAL_START_FIELD
  first <- if (is.null(first)) 1 else first[1]
  points <- aperm(pts[1:3, , , drop = FALSE], c(3L, 2L, 1L))
  an <- reticulate::py_to_r(c[["data"]][["analogs"]])
  analogs <- if (length(an) && dim(an)[2] > 0L) t(an[1, , ]) else NULL
  list(params = params, rate = params$POINT$RATE[1], first_frame = first,
       points = points, residual = NULL, residual_scale = 1, is_float = TRUE,
       analogs = analogs, analog_rate = params$ANALOG$RATE[1] %||% NA_real_,
       format = "ezc3d")
}

# ---- writer --------------------------------------------------------------------

#' Write a gait trial to a C3D file
#'
#' Writes points, analog channels and events to an Intel floating point C3D
#' file that common software (for example 'Vicon Nexus', 'Mokka', 'ezc3d',
#' 'c3dr') can open. Person metadata is omitted; marker and analog channel
#' labels are retained and should be reviewed before sharing. Marker coordinates in
#' metres or centimetres are converted to millimetres; lists of more than 255
#' labels, channels or events continue in `LABELS2`, `LABELS3`, ... as usual
#' in C3D. With analog channels, `analog_rate` must be a positive integer
#' multiple of the point rate (allowing floating-point roundoff). Unsupported
#' rate ratios are rejected; the writer does not resample either stream.
#'
#' @param x A `gait_trial` in `"lab"` space.
#' @param path Output file path.
#' @return `path`, invisibly.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 3)
#' f <- tempfile(fileext = ".c3d")
#' gait_write_c3d(tr, f)
#' gait_read_c3d(f)
gait_write_c3d <- function(x, path) {
  x <- .normalise_spatial_units(x)
  validate_gait_trial(x)
  if (x$space != "lab") cli::cli_abort("Only {.val lab} space trials can be written to C3D.")
  pts <- x$points
  if (!is.null(pts)) {
    to_mm <- c(m = 1000, cm = 10, mm = 1)[tolower(x$point_info$unit)]
    conv <- x$point_info$type %in% c("marker", "keypoint") & !is.na(to_mm) & to_mm != 1
    for (j in which(conv)) pts[, j, ] <- pts[, j, ] * to_mm[j]
  }
  n_frames <- gait_n_frames(x)
  n_points <- dim(pts)[2]
  labels <- dimnames(pts)[[2]]
  an <- x$analogs
  n_ch <- if (is.null(an)) 0L else ncol(an)
  per_frame_analog <- 0L
  if (n_ch) {
    ratio <- x$analog_rate / x$rate
    nearest <- round(ratio)
    # C3D rate parameters use single-precision floats, so imported rates may
    # differ slightly from their exact integer ratio.
    if (!is.finite(ratio) || nearest < 1 || nearest > .Machine$integer.max ||
        abs(ratio - nearest) > 1e-7 * max(1, abs(ratio))) {
      cli::cli_abort("C3D requires {.field analog_rate} to be a positive integer multiple of the point rate; resample explicitly before writing.")
    }
    per_frame_analog <- as.integer(nearest)
  }
  if (n_ch && nrow(an) < n_frames * per_frame_analog) {
    an <- rbind(an, matrix(0, n_frames * per_frame_analog - nrow(an), n_ch))
  }
  first <- as.integer(round(x$start_time * x$rate)) + 1L
  last <- first + n_frames - 1L
  pi <- x$point_info
  by_type <- function(t) labels[pi$type == t]

  P <- list()
  add <- function(group, name, type, value, dims = NULL) {
    P[[length(P) + 1L]] <<- list(group = group, name = name, type = type, value = value,
                                 dims = dims)
  }
  # C3D dimensions are single bytes: longer lists continue in NAME2, NAME3, ...
  add_chunked <- function(group, name, type, value) {
    idx <- split(seq_along(value), ceiling(seq_along(value) / 255))
    for (k in seq_along(idx)) {
      add(group, if (k == 1L) name else paste0(name, k), type, value[idx[[k]]],
          dims = if (type != -1L) length(idx[[k]]) else NULL)
    }
  }
  add("POINT", "USED", 2L, n_points)
  # Up to 65535 frames as unsigned 16-bit integer (stored signed), beyond as
  # float, as 'ezc3d' and 'Vicon Nexus' do.
  if (n_frames <= 65535L) {
    add("POINT", "FRAMES", 2L, if (n_frames > 32767L) n_frames - 65536L else n_frames)
  } else {
    add("POINT", "FRAMES", 4L, n_frames)
  }
  add("POINT", "DATA_START", 2L, 0L)
  add("POINT", "SCALE", 4L, -1)
  add("POINT", "RATE", 4L, x$rate)
  add("POINT", "UNITS", -1L, "mm")
  if (n_points) add_chunked("POINT", "LABELS", -1L, labels)
  for (tp in list(c("angle", "ANGLES"), c("force", "FORCES"), c("moment", "MOMENTS"),
                  c("power", "POWERS"), c("scalar", "SCALARS"))) {
    if (length(by_type(tp[1]))) {
      add_chunked("POINT", tp[2], -1L, by_type(tp[1]))
      u <- pi$unit[pi$type == tp[1]][1]
      if (!is.na(u) && nzchar(u)) add("POINT", paste0(sub("S$", "", tp[2]), "_UNITS"), -1L, u)
    }
  }
  add("ANALOG", "USED", 2L, n_ch)
  add("ANALOG", "RATE", 4L, if (n_ch) x$analog_rate else x$rate)
  add("ANALOG", "GEN_SCALE", 4L, 1)
  if (n_ch) {
    add_chunked("ANALOG", "LABELS", -1L, colnames(an))
    add_chunked("ANALOG", "SCALE", 4L, rep(1, n_ch))
    add_chunked("ANALOG", "OFFSET", 2L, rep(0L, n_ch))
    au <- x$analog_info$unit
    au[!nzchar(au)] <- " "
    add_chunked("ANALOG", "UNITS", -1L, au)
    # force plates of the source file, when their channels still exist
    fp <- x$provenance$c3d_parameters$FORCE_PLATFORM
    used <- if (is.null(fp$USED)) 0L else as.integer(fp$USED[1])
    if (used > 0L && length(fp$CHANNEL) && length(fp$CORNERS) >= 12L * used &&
        all(as.integer(fp$CHANNEL) >= 1L & as.integer(fp$CHANNEL) <= n_ch)) {
      nch <- length(fp$CHANNEL) %/% used
      add("FORCE_PLATFORM", "USED", 2L, used)
      add("FORCE_PLATFORM", "TYPE", 2L, rep_len(as.integer(fp$TYPE %||% 2L), used))
      add("FORCE_PLATFORM", "ZERO", 2L, as.integer(fp$ZERO %||% c(1L, 0L))[1:2])
      add("FORCE_PLATFORM", "CHANNEL", 2L, as.integer(fp$CHANNEL)[seq_len(nch * used)],
          dims = c(nch, used))
      add("FORCE_PLATFORM", "CORNERS", 4L, as.numeric(fp$CORNERS)[seq_len(12L * used)],
          dims = c(3L, 4L, used))
      og <- as.numeric(fp$ORIGIN %||% rep(0, 3L * used))
      add("FORCE_PLATFORM", "ORIGIN", 4L, rep_len(og, 3L * used), dims = c(3L, used))
      if (length(fp$CAL_MATRIX)) {
        cm <- as.numeric(fp$CAL_MATRIX)
        add("FORCE_PLATFORM", "CAL_MATRIX", 4L, cm, dims = c(6L, 6L, length(cm) %/% 36L))
      }
    }
  }
  add("TRIAL", "ACTUAL_START_FIELD", 2L, .split_u32(first))
  add("TRIAL", "ACTUAL_END_FIELD", 2L, .split_u32(last))
  ev <- x$events
  if (nrow(ev)) {
    ctx <- c(left = "Left", right = "Right", none = "General")[ev$side]
    lab <- vapply(ev$type, .event_label, character(1))
    add("EVENT", "USED", 2L, nrow(ev))
    add_chunked("EVENT", "CONTEXTS", -1L, unname(ctx))
    add_chunked("EVENT", "LABELS", -1L, unname(lab))
    tm <- rbind(floor(ev$time / 60), ev$time - floor(ev$time / 60) * 60)
    idx <- split(seq_len(nrow(ev)), ceiling(seq_len(nrow(ev)) / 255))
    for (k in seq_along(idx)) {
      add("EVENT", if (k == 1L) "TIMES" else paste0("TIMES", k), 4L,
          as.vector(tm[, idx[[k]], drop = FALSE]), dims = c(2L, length(idx[[k]])))
    }
  }
  add("MANUFACTURER", "COMPANY", -1L, "gaitR")
  add("MANUFACTURER", "SOFTWARE", -1L, paste("gaitR", utils::packageVersion("gaitR")))

  groups <- unique(vapply(P, `[[`, "", "group"))
  build <- function(data_start) {
    for (k in seq_along(P)) if (P[[k]]$group == "POINT" && P[[k]]$name == "DATA_START") {
      P[[k]]$value <- data_start
    }
    recs <- list()
    for (gi in seq_along(groups)) recs[[length(recs) + 1L]] <- .c3d_group_record(groups[gi], gi)
    for (p in P) recs[[length(recs) + 1L]] <- .c3d_param_record(p, match(p$group, groups))
    recs[[length(recs)]] <- .c3d_last_record(recs[[length(recs)]])
    body <- do.call(c, recs)
    nblocks <- ceiling((length(body) + 4L) / 512)
    sec <- c(as.raw(c(1, 80, nblocks, 84)), body)
    c(sec, raw(nblocks * 512L - length(sec)))
  }
  psec <- build(0L)
  data_start <- 2L + length(psec) %/% 512L
  psec <- build(data_start)

  hdr <- raw(512)
  put16 <- function(b, k, v) {
    b[(2L * k - 1L):(2L * k)] <- writeBin(as.integer(v), raw(), size = 2L, endian = "little")
    b
  }
  hdr[1] <- as.raw(2)
  hdr[2] <- as.raw(80)
  hdr <- put16(hdr, 2, n_points)
  hdr <- put16(hdr, 3, n_ch * per_frame_analog)
  hdr <- put16(hdr, 4, min(first, 65535L))
  hdr <- put16(hdr, 5, min(last, 65535L))
  hdr <- put16(hdr, 6, 10L)
  hdr[13:16] <- writeBin(-1, raw(), size = 4L, endian = "little")
  hdr <- put16(hdr, 9, data_start)
  hdr <- put16(hdr, 10, per_frame_analog)
  hdr[21:24] <- writeBin(x$rate, raw(), size = 4L, endian = "little")
  hdr <- put16(hdr, 150, 12345L)

  vals <- matrix(0, nrow = n_points * 4L + n_ch * per_frame_analog, ncol = n_frames)
  if (n_points) {
    p <- pts
    bad <- !is.finite(p[, , 1]) | !is.finite(p[, , 2]) | !is.finite(p[, , 3])
    for (k in 1:3) p[, , k][bad] <- 0
    res <- ifelse(bad, -1, 0)
    arr <- array(0, dim = c(4L, n_points, n_frames))
    arr[1:3, , ] <- aperm(p, c(3L, 2L, 1L))
    arr[4, , ] <- t(res)
    vals[seq_len(n_points * 4L), ] <- arr
  }
  if (n_ch) {
    a <- an[seq_len(n_frames * per_frame_analog), , drop = FALSE]
    a[!is.finite(a)] <- 0
    vals[n_points * 4L + seq_len(n_ch * per_frame_analog), ] <-
      matrix(t(a), nrow = n_ch * per_frame_analog)
  }
  data <- writeBin(as.vector(vals), raw(), size = 4L, endian = "little")
  pad <- (512L - length(data) %% 512L) %% 512L
  con <- file(path, "wb")
  on.exit(close(con))
  writeBin(c(hdr, psec, data, raw(pad)), con)
  invisible(path)
}

.split_u32 <- function(v) {
  lo <- v %% 65536
  hi <- v %/% 65536
  as.integer(ifelse(c(lo, hi) > 32767, c(lo, hi) - 65536, c(lo, hi)))
}

.event_label <- function(type) {
  switch(type, foot_strike = "Foot Strike", foot_off = "Foot Off",
         gsub("_", " ", tools::toTitleCase(type)))
}

.c3d_group_record <- function(name, id) {
  nm <- charToRaw(name)
  c(as.raw(length(nm)), writeBin(-as.integer(id), raw(), size = 1L), nm,
    writeBin(3L, raw(), size = 2L, endian = "little"), as.raw(0))
}

.c3d_param_record <- function(p, gid) {
  nm <- charToRaw(p$name)
  if (p$type == -1L) {
    s <- as.character(p$value)
    s <- vapply(s, function(z) rawToChar(utils::head(charToRaw(z), 255L)), "", USE.NAMES = FALSE)
    w <- max(1L, nchar(s, type = "bytes"))
    data <- do.call(c, lapply(s, function(z) {
      b <- charToRaw(z)
      c(b, rep(charToRaw(" "), w - length(b)))
    }))
    dims <- c(w, length(s))
  } else if (p$type == 2L) {
    data <- writeBin(as.integer(p$value), raw(), size = 2L, endian = "little")
    dims <- if (!is.null(p$dims)) p$dims else if (length(p$value) > 1L) length(p$value) else
      integer(0)
  } else {
    data <- writeBin(as.double(p$value), raw(), size = 4L, endian = "little")
    dims <- if (!is.null(p$dims)) p$dims else if (length(p$value) > 1L) length(p$value) else
      integer(0)
  }
  if (any(dims > 255L)) {
    cli::cli_abort("C3D parameter {.field {p$name}} is too long ({max(dims)} entries).")
  }
  rest <- c(writeBin(as.integer(p$type), raw(), size = 1L), as.raw(length(dims)),
            as.raw(dims), data, as.raw(0))
  c(as.raw(length(nm)), as.raw(gid), nm,
    writeBin(2L + length(rest), raw(), size = 2L, endian = "little"), rest)
}

.c3d_last_record <- function(rec) {
  nlen <- as.integer(rec[1])
  pos <- 2L + nlen + 1L
  rec[pos:(pos + 1L)] <- as.raw(c(0, 0))
  rec
}

# Positions (markers) in millimetres: all algorithms work in mm. Converts
# points whose unit is m or cm and returns the new units.
.positions_to_mm <- function(points, types, units) {
  if (is.null(points) || !length(types)) return(list(points = points, units = units))
  u <- gsub("[^a-z]", "", tolower(units))
  f <- c(m = 1000, cm = 10, mm = 1, meter = 1000, meters = 1000, metre = 1000, metres = 1000)[u]
  conv <- types %in% c("marker", "keypoint") & !is.na(f) & f != 1
  if (any(conv)) {
    for (k in which(conv)) points[, k, ] <- points[, k, ] * f[[k]]
    units[conv] <- "mm"
  }
  list(points = points, units = units)
}
