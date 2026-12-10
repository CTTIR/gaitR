#' Force plates and force-plate gait events
#'
#' `gait_forceplates()` extracts the force plates described in a C3D file
#' (`FORCE_PLATFORM` group): corners in laboratory coordinates and the vertical
#' force over time. `gait_events_forceplate()` derives foot strike and foot off
#' from the vertical force, the usual reference for kinematic event detection.
#'
#' A contact is a period in which the vertical force exceeds `threshold`
#' newtons for at least `min_contact` seconds. It is assigned to the foot whose
#' heel and toe are over the plate at mid-contact. A contact is used only if it
#' is clean: it starts and ends within the recording, and the heel or toe of
#' the other foot is not near the floor over the plate during the contact
#' (otherwise both feet may have loaded it), the heel lies within the plate
#' outline at contact onset and the toe at the end, and the same foot does not
#' load another plate at the same time. Force contacts and labelled kinematic
#' events can follow different definitions; their timing agreement is dataset
#' specific. Event times are interpolated between analog samples.
#'
#' @param x A `gait_trial` read from a C3D file with
#'   `keep_parameters = TRUE` (the default) and analog channels.
#' For plates of C3D types 1 to 4 `gait_forceplates()` also returns the
#' ground reaction force acting on the person, the centre of pressure and the
#' free moment, in laboratory coordinates: type 1 (forces and the centre of
#' pressure stored directly), type 2 (forces and moments about the transducer
#' origin, for example AMTI and Bertec), type 3 (Kistler, eight channels) and
#' type 4 (six channels in volts with `FORCE_PLATFORM:CAL_MATRIX`). The plate
#' axes follow from the corners as in the C3D standard. `FORCE_PLATFORM:ORIGIN`
#' is read in either sign convention: the standard stores the vector from the
#' plate origin to the centre of the surface (z negative), older files the
#' opposite vector (z positive). By default (`zero = "unloaded"`) the offset of
#' the unloaded plate, the median of the samples below 20 N, is removed;
#' `"parameter"` uses the frames given in `FORCE_PLATFORM:ZERO` instead and
#' `"none"` keeps the signals as stored. On a treadmill the plates are rarely
#' free of load, so the offset is less certain there. Force units N or kN and moment units N mm, N m or
#' kN m are converted, in any spelling (`"N.m"`, `"Nm"`).
#' Missing or unknown units trigger a warning and retain the numerical values
#' without conversion. Such outputs have unverified dimensional scaling: confirm
#' the acquisition calibration before interpreting forces, moments, COP or
#' newton-based contact thresholds. A successful read alone does not establish
#' that calibration. Legacy voltage-labelled channels outside type 4 retain
#' their supplied scaling, assuming that analog scale factors already express
#' physical forces and moments; verify this convention for the acquisition.
#'
#' @return `gait_forceplates()`: a list with one element per plate (`corners`,
#'   a 4 x 3 matrix in mm; `fz`, the vertical force magnitude in N at the
#'   analog rate; `type`; for plates of types 1 to 4 `force`, an n x 3 matrix
#'   in N, `cop`, an n x 3 matrix in mm, and `free_moment`, the moment about
#'   the vertical axis through the centre of pressure in N mm, both missing
#'   while the plate is unloaded). `gait_events_forceplate()`: the
#'   `gait_trial` with events of source `"forceplate"`.
#' @references Motion Lab Systems (2008). The C3D File Format User Guide,
#'   chapter on the FORCE_PLATFORM group. <https://www.c3d.org/>
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
#' length(gait_forceplates(gait_read_c3d(f)))
gait_forceplates <- function(x, zero = c("unloaded", "parameter", "none")) {
  zero <- match.arg(zero)
  fp <- x$provenance$c3d_parameters$FORCE_PLATFORM
  used <- if (is.null(fp$USED)) 0L else as.integer(fp$USED[1])
  if (!used || is.null(x$analogs)) return(list())
  type <- rep_len(as.integer(fp$TYPE %||% 2L), used)
  nch <- length(fp$CHANNEL) %/% used
  chan <- matrix(as.integer(fp$CHANNEL), nrow = nch)[, seq_len(used), drop = FALSE]
  corners <- array(as.numeric(fp$CORNERS), dim = c(3L, 4L, used))
  out <- list()
  for (p in seq_len(used)) {
    ch <- chan[, p]
    if (any(ch < 1L | ch > ncol(x$analogs))) next
    og <- if (is.null(fp$ORIGIN)) c(0, 0, 0) else
      matrix(as.numeric(fp$ORIGIN), nrow = 3L)[, min(p, length(fp$ORIGIN) %/% 3L)]
    cal <- if (type[p] == 4L && length(fp$CAL_MATRIX) >= 36L * p) {
      matrix(as.numeric(fp$CAL_MATRIX)[(p - 1L) * 36L + 1:36], 6L, 6L)
    } else NULL
    wr <- .plate_wrench(x$analogs[, ch, drop = FALSE], x$analog_info$unit[ch], type[p], og, cal)
    fz <- if (is.null(wr)) x$analogs[, ch[3]] * .unit_factor(x$analog_info$unit[ch[3]], "force")
          else wr$w[, 3]
    # The unloaded level is the extreme of the signal (low or high, depending
    # on the sign convention of the plate) at which it spends more time.
    q <- stats::quantile(fz, c(0.02, 0.98), na.rm = TRUE)
    near <- vapply(q, function(b) mean(abs(fz - b) < 10, na.rm = TRUE), numeric(1))
    fz <- abs(fz - q[[which.max(near)]])
    cn <- t(corners[, , p])
    colnames(cn) <- c("x", "y", "z")
    pl <- list(plate = p, type = type[p], corners = cn, fz = fz)
    if (!is.null(wr)) {
      base <- switch(zero,
        unloaded = !(fz > 20),
        none = NULL,
        parameter = .zero_samples(fp$ZERO, x, nrow(wr$w)))
      pl <- c(pl, .plate_vectors(wr$w, cn, wr$origin, loaded = fz > 20, base = base))
    }
    out[[length(out) + 1L]] <- pl
  }
  out
}

#' @rdname gait_forceplates
#' @param zero How the offset of the unloaded plate is removed: `"unloaded"`
#'   (median of the samples below 20 N), `"parameter"` (the frames in
#'   `FORCE_PLATFORM:ZERO`) or `"none"`.
#' @param threshold Vertical force in newtons that defines contact.
#' @param min_contact Shortest contact in seconds.
#' @param margin Distance in mm by which a foot may lie outside the plate
#'   outline and still count as over the plate.
#' @export
gait_events_forceplate <- function(x, threshold = 20, min_contact = 0.15, margin = 30) {
  plates <- gait_forceplates(x)
  ax <- gait_axes(x)
  h_ax <- c(ax$progression, ax$mediolateral)
  ar <- x$analog_rate
  feet <- list()
  low <- list()
  for (side in c("left", "right")) {
    nm <- c(gait_find_marker(x, "heel", side), gait_find_marker(x, "toe", side))
    if (anyNA(nm)) next
    feet[[side]] <- lapply(nm, function(p) gait_point(x, p)[, h_ax, drop = FALSE])
    # A marker is in contact when it is within 40 mm of its lowest level and
    # moves slower than 200 mm/s horizontally (a swinging foot that passes
    # over the plate is fast). On a treadmill the stance foot moves with the
    # belt, so only the height counts there.
    low[[side]] <- lapply(nm, function(p) {
      m <- gait_point(x, p)
      v <- m[, ax$vertical] * ax$vertical_sign
      sp <- sqrt(.deriv(m[, h_ax[1]], 1 / x$rate)^2 + .deriv(m[, h_ax[2]], 1 / x$rate)^2)
      if (isTRUE(ax$treadmill)) sp[] <- 0
      v <= stats::quantile(v, 0.05, na.rm = TRUE) + 40 & sp < 200
    })
  }
  rows <- list()
  for (pl in plates) {
    lo <- apply(pl$corners[, h_ax, drop = FALSE], 2, min) - margin
    hi <- apply(pl$corners[, h_ax, drop = FALSE], 2, max) + margin
    over <- function(m) m[, 1] >= lo[1] & m[, 1] <= hi[1] & m[, 2] >= lo[2] & m[, 2] <= hi[2]
    on <- pl$fz > threshold
    on[is.na(on)] <- FALSE
    r <- rle(on)
    ends <- cumsum(r$lengths)
    starts <- ends - r$lengths + 1L
    for (k in which(r$values)) {
      s <- starts[k]
      e <- ends[k]
      if (s == 1L || e == length(on) || (e - s + 1L) / ar < min_contact) next
      t0 <- s - 1 + (threshold - pl$fz[s - 1L]) / (pl$fz[s] - pl$fz[s - 1L])
      t1 <- e + (pl$fz[e] - threshold) / (pl$fz[e] - pl$fz[e + 1L])
      f0 <- max(1L, ceiling((s - 1) / ar * x$rate) + 1L)
      f1 <- min(gait_n_frames(x), floor((e - 1) / ar * x$rate) + 1L)
      fm <- (f0 + f1) %/% 2L
      on_plate <- vapply(names(feet), function(sd) {
        any(vapply(seq_along(feet[[sd]]), function(i) {
          isTRUE(over(feet[[sd]][[i]][fm, , drop = FALSE]) & low[[sd]][[i]][fm])
        }, logical(1)))
      }, logical(1))
      if (sum(on_plate) != 1L) next
      side <- names(feet)[on_plate]
      other <- setdiff(names(feet), side)
      if (length(other)) {
        touch <- any(vapply(seq_along(feet[[other]]), function(i) {
          m <- feet[[other]][[i]][f0:f1, , drop = FALSE]
          any(over(m) & low[[other]][[i]][f0:f1], na.rm = TRUE)
        }, logical(1)))
        if (touch) next
      }
      # The whole foot must be on this plate: heel at contact onset and toe at
      # the end, without the inward margin.
      inside <- function(m) m[, 1] >= lo[1] + margin & m[, 1] <= hi[1] - margin &
        m[, 2] >= lo[2] + margin & m[, 2] <= hi[2] - margin
      if (!isTRUE(inside(feet[[side]][[1]][f0, , drop = FALSE])) ||
          !isTRUE(inside(feet[[side]][[2]][f1, , drop = FALSE]))) next
      rows[[length(rows) + 1L]] <- data.frame(
        side = side, type = c("foot_strike", "foot_off"),
        time = x$start_time + (c(t0, t1) - 1) / ar, plate = pl$plate, a0 = s, a1 = e)
    }
  }
  x$events <- x$events[x$events$source != "forceplate", ]
  if (length(rows)) {
    ev <- do.call(rbind, rows)
    # Drop contacts of a foot that overlap in time with a contact of the same
    # foot on another plate (the foot spanned two plates).
    st <- ev[ev$type == "foot_strike", ]
    bad <- vapply(seq_len(nrow(st)), function(i) {
      any(st$side == st$side[i] & st$plate != st$plate[i] &
            st$a0 <= st$a1[i] & st$a1 >= st$a0[i])
    }, logical(1))
    ev <- ev[!(paste(ev$plate, ev$a0) %in% paste(st$plate, st$a0)[bad]), ]
  }
  if (length(rows) && nrow(ev)) {
    new <- tibble::tibble(side = ev$side, type = ev$type, time = ev$time,
                          frame = .time_to_frame(x, ev$time), source = "forceplate",
                          method = paste0("plate ", ev$plate))
    x$events <- rbind(x$events, new)
    x$events <- x$events[order(x$events$time), ]
  }
  n_ok <- if (length(rows)) nrow(ev) %/% 2L else 0L
  .log_step(x, "events_forceplate", sprintf("threshold = %g N, clean contacts = %d",
                                            threshold, n_ok))
}

# Conversion factor of a force ("force") or moment ("moment") unit to N or
# N mm. Missing/unknown units warn and retain numerical values, so their
# dimensional interpretation remains unverified.
.unit_factor <- function(unit, kind = c("force", "moment")) {
  kind <- match.arg(kind)
  u <- gsub("[^a-z]", "", tolower(unit %||% ""))
  u[is.na(u)] <- ""
  # "V": signals already scaled to N and N mm through ANALOG:SCALE, but labelled
  # with the unit of the amplifier ('Vicon Nexus' does this)
  tab <- if (kind == "force") stats::setNames(c(1, 1000, 1, 1), c("n", "kn", "", "v")) else
    stats::setNames(c(1, 1000, 1e6, 1000, 1, 1), c("nmm", "nm", "knm", "knmm", "", "v"))
  f <- unname(tab[u])
  if (anyNA(f)) {
    cli::cli_warn("Unknown {kind} unit{?s} {.val {unique(unit[is.na(f)])}}; values used as they are.")
    f[is.na(f)] <- 1
  }
  f
}

# Six-component load (Fx, Fy, Fz in N; Mx, My, Mz in N mm) in plate axes,
# about the point `origin` (C3D convention: from the plate origin to the
# centre of the surface, plate z down, so origin z is negative), for C3D
# force plate types 1 to 4. NULL when the type is not supported.
.plate_wrench <- function(a, units, type, origin, cal = NULL) {
  a <- as.matrix(a)
  origin <- as.numeric(origin)
  if (type == 1L && ncol(a) >= 6L) {
    # Fx, Fy, Fz, CoPx, CoPy, Tz: centre of pressure given directly
    f <- a[, 1:3] * .unit_factor(units[1:3], "force")
    px <- a[, 4]
    py <- a[, 5]
    tz <- a[, 6] * .unit_factor(units[6], "moment")
    w <- cbind(f, py * f[, 3], -px * f[, 3], tz + px * f[, 2] - py * f[, 1])
    return(list(w = w, origin = c(0, 0, 0)))
  }
  if (type == 2L && ncol(a) >= 6L) {
    w <- cbind(a[, 1:3] * rep(.unit_factor(units[1:3], "force"), each = nrow(a)),
               a[, 4:6] * rep(.unit_factor(units[4:6], "moment"), each = nrow(a)))
    # older files (AMTI convention) store the origin with positive z
    if (origin[3] > 0) origin <- -origin
    return(list(w = w, origin = origin))
  }
  if (type == 4L && ncol(a) >= 6L && !is.null(cal)) {
    # six channels in volts, calibration matrix stored column by column
    w <- a[, 1:6] %*% t(cal)
    if (origin[3] > 0) origin <- -origin
    return(list(w = w, origin = origin))
  }
  if (type == 3L && ncol(a) >= 8L) {
    # Kistler: fx12, fx34, fy14, fy23, fz1, fz2, fz3, fz4; ORIGIN holds the
    # sensor offsets a, b and the depth of the sensor plane
    f <- a[, 1:8] * rep(.unit_factor(units[1:8], "force"), each = nrow(a))
    sa <- abs(origin[1])
    sb <- abs(origin[2])
    w <- cbind(f[, 1] + f[, 2], f[, 3] + f[, 4], rowSums(f[, 5:8, drop = FALSE]),
               sb * (f[, 5] + f[, 6] - f[, 7] - f[, 8]),
               sa * (-f[, 5] + f[, 6] + f[, 7] - f[, 8]),
               sb * (f[, 2] - f[, 1]) + sa * (f[, 3] - f[, 4]))
    return(list(w = w, origin = c(0, 0, -abs(origin[3]))))
  }
  NULL
}

# Ground reaction force, centre of pressure and free moment in laboratory
# coordinates. Plate axes from the corners (C3D: corner 1 in the +x+y
# quadrant, 2 in -x+y, 3 in -x-y, 4 in +x-y; z = x cross y points down). The
# moment about the centre of the surface is M + F x origin, and the centre of
# pressure on the surface is (-My, Mx) / Fz.
.plate_vectors <- function(w, corners, origin, loaded, base = !loaded) {
  w <- as.matrix(w)
  # remove the offset of the unloaded plate (median of the baseline samples)
  if (!is.null(base) && any(base)) w <- sweep(w, 2L, apply(w[base, , drop = FALSE], 2L, stats::median), "-")
  cross <- function(u, v) c(u[2] * v[3] - u[3] * v[2], u[3] * v[1] - u[1] * v[3],
                            u[1] * v[2] - u[2] * v[1])
  unit <- function(v) v / sqrt(sum(v^2))
  xh <- unit(corners[1, ] - corners[2, ])
  yh <- unit(corners[1, ] - corners[4, ])
  zh <- unit(cross(xh, yh))
  yh <- cross(zh, xh)
  R <- cbind(xh, yh, zh)
  centre <- colMeans(corners)
  Fx <- w[, 1]; Fy <- w[, 2]; Fz <- w[, 3]
  ox <- origin[1]; oy <- origin[2]; oz <- origin[3]
  msx <- w[, 4] + Fy * oz - Fz * oy
  msy <- w[, 5] + Fz * ox - Fx * oz
  msz <- w[, 6] + Fx * oy - Fy * ox
  px <- -msy / Fz
  py <- msx / Fz
  tz <- msz - Fy * px + Fx * py
  cop <- cbind(px, py, 0) %*% t(R)
  cop <- sweep(cop, 2L, centre, "+")
  force <- -(w[, 1:3] %*% t(R))
  # The reaction force on the person points up: fix the sign if the plate
  # axes were defined the other way round.
  if (any(loaded)) {
    up <- which.max(abs(colMeans(force[loaded, , drop = FALSE])))
    if (mean(force[loaded, up]) < 0) force <- -force
  }
  cop[!loaded, ] <- NA_real_
  tz[!loaded] <- NA_real_
  dimnames(cop) <- dimnames(force) <- list(NULL, c("x", "y", "z"))
  list(force = force, cop = cop, free_moment = unname(tz))
}

# Analog samples of the frame range in FORCE_PLATFORM:ZERO (1-based frames;
# 0 0 means none).
.zero_samples <- function(z, x, n) {
  z <- as.integer(z %||% c(0L, 0L))
  if (length(z) < 2L || z[1] < 1L || z[2] < z[1]) return(NULL)
  k <- round(x$analog_rate / x$rate)
  i <- seq((z[1] - 1L) * k + 1L, z[2] * k)
  out <- logical(n)
  out[i[i <= n]] <- TRUE
  out
}
