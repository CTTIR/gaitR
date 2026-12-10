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
  if (!length(args)) cli::cli_abort("Supply at least one input curve table.")
  if (length(args) == 1L && "subject" %in% names(args[[1]])) {
    d <- as.data.frame(args[[1]])
  } else {
    ids <- names(args) %||% rep("", length(args))
    if (anyDuplicated(ids[nzchar(ids)])) cli::cli_abort("Input names must identify distinct subjects.")
    ids[!nzchar(ids)] <- paste0("S", seq_along(args))[!nzchar(ids)]
    ids <- make.unique(ids, sep = "_")
    d <- do.call(rbind, lapply(seq_along(args), function(i) {
      a <- as.data.frame(args[[i]])
      if (!all(c("variable", "component", "side", "percent", "value") %in% names(a))) {
        cli::cli_abort("Every input must be the output of {.fn gait_normalise}.")
      }
      a$subject <- ids[i]
      a[, c("subject", "variable", "component", "side", "percent", "value")]
    }))
  }
  if (!all(c("subject", "variable", "component", "side", "percent", "value") %in% names(d)) ||
      anyNA(d$subject) || any(!nzchar(as.character(d$subject)))) {
    cli::cli_abort("Each input needs subject, variable, component, side, percent and value columns.")
  }
  if (!is.numeric(d$percent) || any(!is.finite(d$percent)) || any(d$percent < 0 | d$percent > 100)) {
    cli::cli_abort("Curve percent must be finite and between 0 and 100.")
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
#' in the data or the reference cause an error by default. Set
#' `allow_partial = TRUE` to obtain explicitly labelled partial scores; the
#' ordinary columns `n_variables`, `n_expected`, `complete` and `missing`
#' describe their completeness. Entirely absent sides are not scored. A
#' unilateral standard profile still requires all nine variables. The overall score (`side = "both"`) counts the pelvis once, as
#' in Baker's GDI-GPS calculator: the 9 variables of the left side and the 6
#' hip, knee, ankle and foot variables of the right side. The values depend on the reference, so compare scores only
#' when they come from the same reference.
#'
#' @param data Output of [gait_normalise()] for one person.
#' @param reference A [gait_reference()] with pooled sides.
#' @param variables A data frame with columns `variable` (without side) and
#'   `component`; default the nine standard variables.
#' @param allow_partial Allow an incomplete set of variables. Partial aggregate
#'   rows are named `partial_GPS`, never `GPS`. Missing intervals or incomplete
#'   cycle coverage exclude the affected variable; they are not extrapolated.
#' @return A tibble with one row per side and variable (`gvs`), plus complete
#'   `variable = "GPS"` or explicitly partial aggregate rows. A bilateral
#'   profile also includes `side = "both"`. Custom variable sets are labelled
#'   `custom_score` and are not a standard GPS.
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
#' gait_profile_score(nd, ref, allow_partial = TRUE)
gait_profile_score <- function(data, reference, variables = NULL, allow_partial = FALSE) {
  standard <- is.null(variables)
  if (standard) {
    variables <- data.frame(
      variable = c("PelvisAngles", "PelvisAngles", "PelvisAngles", "HipAngles", "HipAngles",
                   "HipAngles", "KneeAngles", "AnkleAngles", "FootProgressAngles"),
      component = c("x", "y", "z", "x", "y", "z", "x", "x", "z"))
  }
  if (!is.data.frame(variables) || !all(c("variable", "component") %in% names(variables)) ||
      !nrow(variables) || anyNA(variables[, c("variable", "component")]) ||
      anyDuplicated(variables[, c("variable", "component")])) {
    cli::cli_abort("{.arg variables} must specify unique variable/component pairs.")
  }
  if (!is.logical(allow_partial) || length(allow_partial) != 1L || is.na(allow_partial)) {
    cli::cli_abort("{.arg allow_partial} must be TRUE or FALSE.")
  }
  if ("side" %in% names(reference)) {
    cli::cli_abort("Use a reference with pooled sides ({.code pool_sides = TRUE}).")
  }
  d <- as.data.frame(data)
  ref <- as.data.frame(reference)
  if (!all(c("variable", "component", "side", "percent", "value") %in% names(d)) ||
      !all(c("variable", "component", "percent", "mean") %in% names(ref))) {
    cli::cli_abort("Data and reference must contain labelled normalised curves.")
  }
  if (!is.numeric(d$percent) || !is.numeric(ref$percent) || !is.numeric(d$value) ||
      !is.numeric(ref$mean) || any(!is.finite(c(d$percent, ref$percent))) ||
      any(c(d$percent, ref$percent) < 0 | c(d$percent, ref$percent) > 100)) {
    cli::cli_abort("Curve percent must be finite and between 0 and 100; values must be numeric.")
  }
  d$key <- .panel_name(d$variable)
  sides <- intersect(c("left", "right"), unique(d$side))
  if (!length(sides)) cli::cli_abort("No anatomical left or right curves to score.")
  rows <- list()
  missing <- stats::setNames(vector("list", length(sides)), sides)
  for (i in seq_len(nrow(variables))) {
    v <- variables$variable[i]
    co <- variables$component[i]
    rv <- ref[ref$variable == v & ref$component == co, ]
    rv <- rv[order(rv$percent), ]
    reference_ok <- nrow(rv) >= 2L && !anyDuplicated(rv$percent) &&
      all(is.finite(rv$mean)) && min(rv$percent) <= 1e-8 && max(rv$percent) >= 100 - 1e-8 &&
      max(diff(rv$percent)) <= stats::median(diff(rv$percent)) * (1 + 1e-6)
    for (sd in sides) {
      pv <- d[d$key == v & d$component == co & d$side == sd, ]
      # NA at a phase in every available cycle must remain missing. Do not
      # silently bridge a missing phase or extend a truncated waveform.
      if (nrow(pv)) {
        pv <- stats::aggregate(pv$value, list(percent = pv$percent),
                                FUN = function(z) if (any(is.finite(z))) mean(z[is.finite(z)]) else NA_real_)
        names(pv)[2] <- "value"
      }
      gaps <- if (nrow(pv) > 1L) diff(sort(pv$percent)) else numeric(0)
      data_ok <- nrow(pv) >= 2L && all(is.finite(pv$value)) &&
        min(pv$percent) <= 1e-8 && max(pv$percent) >= 100 - 1e-8 &&
        max(gaps) <= stats::median(gaps) * (1 + 1e-6)
      if (!reference_ok || !data_ok) {
        missing[[sd]] <- c(missing[[sd]], paste0(v, " (", co, ")"))
        next
      }
      yi <- stats::approx(pv$percent, pv$value, xout = rv$percent, rule = 1)$y
      rows[[length(rows) + 1L]] <- data.frame(
        side = sd, variable = v, component = co, label = .panel_label(v, co),
        gvs = sqrt(mean((yi - rv$mean)^2)), n_variables = 1L, n_expected = 1L,
        complete = TRUE, missing = "")
    }
  }
  if (any(lengths(missing)) && !allow_partial) {
    detail <- vapply(sides[lengths(missing) > 0L], function(sd)
      paste0(sd, ": ", paste(missing[[sd]], collapse = ", ")), character(1))
    cli::cli_abort(c("The profile is incomplete (missing variables or full-cycle coverage).",
                     i = "{paste(detail, collapse = '; ')}",
                     i = "Use {.code allow_partial = TRUE} only for an explicitly labelled partial score."))
  }
  if (!length(rows)) cli::cli_abort("No complete variable in common between data and reference.")
  out <- do.call(rbind, rows)
  groups <- sides
  if (length(sides) == 2L) groups <- c(groups, "both")
  add <- lapply(groups, function(sd) {
    take <- if (sd == "both") rep(TRUE, nrow(out)) else out$side == sd
    expected <- nrow(variables)
    absent <- missing[[sd]]
    if (sd == "both") {
      # Both sides require their non-pelvic variables. Pelvis is one segment:
      # prefer left, otherwise use the available right representation.
      pelvis <- out$variable == "PelvisAngles"
      left <- out$component[pelvis & out$side == "left"]
      take <- !(pelvis & out$side == "right" & out$component %in% left)
      expected <- 2L * nrow(variables) - sum(variables$variable == "PelvisAngles")
      available_pelvis <- paste0(out$variable[pelvis], " (", out$component[pelvis], ")")
      absent <- c(paste0("left: ", setdiff(missing$left, available_pelvis)),
                  paste0("right: ", setdiff(missing$right, available_pelvis)))
      absent <- absent[!absent %in% c("left: ", "right: ")]
    }
    count <- sum(take)
    complete <- count == expected
    kind <- if (!standard) "custom_score" else if (complete) "GPS" else "partial_GPS"
    label <- if (!standard) "Custom profile score" else if (complete) "Gait Profile Score" else
      sprintf("Partial profile (%d/%d variables)", count, expected)
    data.frame(side = sd, variable = kind, component = NA_character_, label = label,
                gvs = if (count) sqrt(mean(out$gvs[take]^2)) else NA_real_,
                n_variables = count, n_expected = expected, complete = complete,
                missing = paste(absent, collapse = "; "))
  })
  result <- tibble::as_tibble(rbind(out, do.call(rbind, add)))
  attr(result, "missing") <- unique(unlist(missing, use.names = FALSE))
  result
}
