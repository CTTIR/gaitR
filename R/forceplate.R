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
#' load another plate at the same time. On Vicon data of 138 adults (Van
#' Criekinge et al. 2023) 97 % of these events agreed within 20 ms with the
#' labelled events of the dataset. Event times are interpolated between analog samples.
#'
#' @param x A `gait_trial` read from a C3D file with
#'   `keep_parameters = TRUE` (the default) and analog channels.
#' For plates of type 2 (six channels: forces and moments about the
#' transducer origin) `gait_forceplates()` also returns the ground reaction
#' force acting on the person and the centre of pressure, both in laboratory
#' coordinates (corners define the plate axes as in the C3D standard; the
#' centre of pressure follows from the moments and `FORCE_PLATFORM:ORIGIN`).
#'
#' @return `gait_forceplates()`: a list with one element per plate (`corners`,
#'   a 4 x 3 matrix in mm; `fz`, the vertical force magnitude in N at the
#'   analog rate; `type`; for type 2 plates `force`, an n x 3 matrix in N, and
#'   `cop`, an n x 3 matrix in mm, missing while the plate is unloaded). `gait_events_forceplate()`: the `gait_trial` with
#'   events of source `"forceplate"`.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
#' length(gait_forceplates(gait_read_c3d(f)))
gait_forceplates <- function(x) {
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
    fz <- if (type[p] == 3L && length(ch) >= 8L) {
      rowSums(x$analogs[, ch[5:8], drop = FALSE])
    } else {
      x$analogs[, ch[3]]
    }
    unit <- x$analog_info$unit[ch[3]]
    if (!is.na(unit) && tolower(unit) == "kn") fz <- fz * 1000
    # The unloaded level is the extreme of the signal (low or high, depending
    # on the sign convention of the plate) at which it spends more time.
    q <- stats::quantile(fz, c(0.02, 0.98), na.rm = TRUE)
    near <- vapply(q, function(b) mean(abs(fz - b) < 10, na.rm = TRUE), numeric(1))
    fz <- abs(fz - q[[which.max(near)]])
    cn <- t(corners[, , p])
    colnames(cn) <- c("x", "y", "z")
    pl <- list(plate = p, type = type[p], corners = cn, fz = fz)
    if (type[p] == 2L && length(ch) >= 6L) {
      og <- if (is.null(fp$ORIGIN)) c(0, 0, 0) else
        matrix(as.numeric(fp$ORIGIN), nrow = 3L)[, min(p, length(fp$ORIGIN) %/% 3L)]
      pl <- c(pl, .plate_vectors(x$analogs[, ch[1:6], drop = FALSE],
                                 x$analog_info$unit[ch[1:6]], cn, og, loaded = fz > 20))
    }
    out[[length(out) + 1L]] <- pl
  }
  out
}

#' @rdname gait_forceplates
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
    # over the plate is fast).
    low[[side]] <- lapply(nm, function(p) {
      m <- gait_point(x, p)
      v <- m[, ax$vertical] * ax$vertical_sign
      sp <- sqrt(.deriv(m[, h_ax[1]], 1 / x$rate)^2 + .deriv(m[, h_ax[2]], 1 / x$rate)^2)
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

# Force and centre of pressure of a type 2 plate in laboratory coordinates.
# Plate axes from the corners (C3D: corner 1 in the +x+y quadrant, 2 in -x+y,
# 3 in -x-y, 4 in +x-y); ORIGIN is the transducer origin relative to the
# centre of the plate surface, in plate axes. With moments about the origin,
# the point of force application on the surface is
# x = (-oz Fx - My) / Fz, y = (Mx - oz Fy) / Fz.
.plate_vectors <- function(a, units, corners, origin, loaded) {
  a <- as.matrix(a)
  scale <- ifelse(tolower(units) %in% c("kn"), 1000, 1)
  scale[4:6] <- ifelse(tolower(units[4:6]) == "nm", 1000, ifelse(tolower(units[4:6]) == "knm", 1e6, 1))
  a <- sweep(a, 2L, scale, "*")
  # remove the offset of the unloaded plate
  if (any(!loaded)) a <- sweep(a, 2L, apply(a[!loaded, , drop = FALSE], 2L, stats::median), "-")
  xh <- corners[1, ] - corners[2, ]
  yh <- corners[1, ] - corners[4, ]
  xh <- xh / sqrt(sum(xh^2))
  yh <- yh / sqrt(sum(yh^2))
  zh <- c(xh[2] * yh[3] - xh[3] * yh[2], xh[3] * yh[1] - xh[1] * yh[3],
          xh[1] * yh[2] - xh[2] * yh[1])
  R <- cbind(xh, yh, zh)
  centre <- colMeans(corners)
  Fx <- a[, 1]; Fy <- a[, 2]; Fz <- a[, 3]; Mx <- a[, 4]; My <- a[, 5]
  oz <- origin[3]
  px <- (-oz * Fx - My) / Fz + origin[1]
  py <- (Mx - oz * Fy) / Fz + origin[2]
  cop <- cbind(px, py, 0) %*% t(R)
  cop <- sweep(cop, 2L, centre, "+")
  force <- -(a[, 1:3] %*% t(R))
  # The reaction force on the person points up: fix the sign if the plate
  # axes were defined the other way round.
  if (any(loaded)) {
    up <- which.max(abs(colMeans(force[loaded, , drop = FALSE])))
    if (mean(force[loaded, up]) < 0) force <- -force
  }
  cop[!loaded, ] <- NA_real_
  dimnames(cop) <- dimnames(force) <- list(NULL, c("x", "y", "z"))
  list(force = force, cop = cop)
}
