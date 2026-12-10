#' Build a normative reference from gait curves
#'
#' Pools time-normalised curves of several people into a reference band: for
#' every variable, component and percent of the cycle, the mean and standard
#' deviation across people. Each person counts once, whatever the number of
#' cycles: their cycles are first averaged (the person's mean curve), so that
#' people with many recorded cycles do not dominate the band.
#'
#' @param ... Outputs of [gait_normalise()], one per person, or a single data
#'   frame with a `subject` column. A named list is also accepted.
#' @param pool_sides Average left and right (`TRUE`, the usual normative
#'   band), or keep the sides apart.
#' @param label Short description, for example `"healthy adults"`.
#' @param source Where the data come from (citation or DOI).
#' @return A tibble of class `gait_reference` with columns `variable` (without
#'   side prefix, for example `"KneeAngles"`), `component`, (`side`),
#'   `percent`, `mean`, `sd` and `n` (people), and attributes `label`,
#'   `source` and `n_subjects`.
#' @seealso [plot_gait_curves()] to draw the band, [gait_profile_score()] to
#'   compare a person with it.
#' @export
#' @examples
#' people <- lapply(1:4, function(i) {
#'   tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, seed = i,
#'                                                      speed = 1.2 + i / 20)))
#'   gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
#' })
#' ref <- gait_reference(people, label = "simulated")
#' ref
gait_reference <- function(..., pool_sides = TRUE, label = NULL, source = NULL) {
  args <- list(...)
  if (length(args) == 1L && is.list(args[[1]]) && !is.data.frame(args[[1]])) {
    args <- args[[1]]
  }
  if (length(args) == 1L && "subject" %in% names(args[[1]])) {
    d <- as.data.frame(args[[1]])
  } else {
    ids <- names(args) %||% rep("", length(args))
    ids[!nzchar(ids)] <- paste0("S", seq_along(args))[!nzchar(ids)]
    d <- do.call(rbind, lapply(seq_along(args), function(i) {
      a <- as.data.frame(args[[i]])
      if (!all(c("variable", "percent", "value") %in% names(a))) {
        cli::cli_abort("Every input must be the output of {.fn gait_normalise}.")
      }
      a$subject <- ids[i]
      a[, c("subject", "variable", "component", "side", "percent", "value")]
    }))
  }
  d <- d[is.finite(d$value), ]
  if (!nrow(d)) cli::cli_abort("No finite values to build a reference from.")
  d$variable <- .panel_name(d$variable)
  if (pool_sides) d$side <- "both"
  # each person once: mean over their cycles (and sides when pooled)
  per <- stats::aggregate(value ~ subject + variable + component + side + percent,
                          data = d, FUN = mean)
  m <- stats::aggregate(value ~ variable + component + side + percent, data = per, FUN = mean)
  s <- stats::aggregate(value ~ variable + component + side + percent, data = per,
                        FUN = function(v) if (length(v) > 1L) stats::sd(v) else NA_real_)
  n <- stats::aggregate(value ~ variable + component + side + percent, data = per,
                        FUN = length)
  out <- tibble::tibble(variable = m$variable, component = m$component, side = m$side,
                        percent = m$percent, mean = m$value, sd = s$value, n = n$value)
  if (pool_sides) out$side <- NULL
  out <- out[order(out$variable, out$component, out$percent), ]
  attr(out, "label") <- label
  attr(out, "source") <- source
  attr(out, "n_subjects") <- length(unique(per$subject))
  class(out) <- c("gait_reference", class(out))
  out
}

#' @export
print.gait_reference <- function(x, ...) {
  vars <- unique(x$variable)
  cat("<gait_reference>", if (!is.null(attr(x, "label"))) attr(x, "label"),
      "\n", sep = " ")
  cat("People:", attr(x, "n_subjects"), " Variables:", paste(vars, collapse = ", "), "\n")
  if (!is.null(attr(x, "source"))) cat("Source:", attr(x, "source"), "\n")
  invisible(x)
}

#' Gait Profile Score and Gait Variable Scores
#'
#' Summarises how far a person's kinematics are from a normative reference.
#' The Gait Variable Score (GVS) of a variable is the root mean square
#' difference, over the gait cycle, between the person's mean curve and the
#' reference mean; the Gait Profile Score (GPS) is the root mean square of the
#' GVS over the kinematic variables (Baker et al. 2009,
#' \doi{10.1016/j.gaitpost.2009.05.020}). Both are in degrees.
#'
#' The standard set has nine variables per side: pelvic tilt, obliquity and
#' rotation, hip flexion, abduction and rotation, knee flexion, ankle
#' dorsiflexion and foot progression ('Plug-in Gait' names). Variables missing
#' in the data or the reference are left out and reported in the attribute
#' `missing`. The overall score (`side = "both"`) counts the pelvis once, as
#' in Baker's GDI-GPS calculator: the 9 variables of the left side and the 6
#' hip, knee, ankle and foot variables of the right side. The values depend on the reference, so compare scores only
#' when they come from the same reference.
#'
#' @param data Output of [gait_normalise()] for one person.
#' @param reference A [gait_reference()] with pooled sides.
#' @param variables A data frame with columns `variable` (without side) and
#'   `component`; default the nine standard variables.
#' @return A tibble with one row per side and variable (`gvs`), plus rows
#'   `variable = "GPS"` per side and for both sides together.
#' @export
#' @examples
#' people <- lapply(1:4, function(i) {
#'   tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, seed = i)))
#'   gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
#'                                    "LHipAngles", "RHipAngles"))
#' })
#' ref <- gait_reference(people)
#' tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, asymmetry = 0.2)))
#' nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
#'                                        "LHipAngles", "RHipAngles"))
#' gait_profile_score(nd, ref)
gait_profile_score <- function(data, reference, variables = NULL) {
  if (is.null(variables)) {
    variables <- data.frame(
      variable = c("PelvisAngles", "PelvisAngles", "PelvisAngles", "HipAngles", "HipAngles",
                   "HipAngles", "KneeAngles", "AnkleAngles", "FootProgressAngles"),
      component = c("x", "y", "z", "x", "y", "z", "x", "x", "z"))
  }
  if ("side" %in% names(reference)) {
    cli::cli_abort("Use a reference with pooled sides ({.code pool_sides = TRUE}).")
  }
  d <- as.data.frame(data)
  d <- d[is.finite(d$value), ]
  d$key <- .panel_name(d$variable)
  pm <- stats::aggregate(value ~ key + component + side + percent, data = d, FUN = mean)
  ref <- as.data.frame(reference)
  rows <- list()
  missing <- character(0)
  for (i in seq_len(nrow(variables))) {
    v <- variables$variable[i]
    co <- variables$component[i]
    rv <- ref[ref$variable == v & ref$component == co, ]
    for (sd in c("left", "right")) {
      pv <- pm[pm$key == v & pm$component == co & pm$side == sd, ]
      if (!nrow(pv) || !nrow(rv)) {
        missing <- union(missing, paste0(v, " (", co, ")"))
        next
      }
      # compare on the reference's grid
      yi <- stats::approx(pv$percent, pv$value, xout = rv$percent, rule = 2)$y
      rows[[length(rows) + 1L]] <- data.frame(
        side = sd, variable = v, component = co,
        label = .panel_label(v, co), gvs = sqrt(mean((yi - rv$mean)^2)))
    }
  }
  if (!length(rows)) cli::cli_abort("No variable in common between data and reference.")
  out <- do.call(rbind, rows)
  gps <- function(g) sqrt(mean(g^2))
  # Overall GPS (Baker et al. 2009): the pelvis is one segment, so its
  # variables count once (left side), giving 15 rather than 18 variables.
  pelvis <- out$variable == "PelvisAngles"
  has_left <- unique(out$component[pelvis & out$side == "left"])
  overall <- !(pelvis & out$side == "right" & out$component %in% has_left)
  add <- data.frame(
    side = c("left", "right", "both"), variable = "GPS", component = NA_character_,
    label = "Gait Profile Score",
    gvs = c(gps(out$gvs[out$side == "left"]), gps(out$gvs[out$side == "right"]),
            gps(out$gvs[overall])))
  add <- add[is.finite(add$gvs), ]
  out <- tibble::as_tibble(rbind(out, add))
  attr(out, "missing") <- missing
  out
}
