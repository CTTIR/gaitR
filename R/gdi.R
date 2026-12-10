#' Ordered inputs for the original Gait Deviation Index
#'
#' The original 15-feature GDI uses nine degree-valued kinematic curves, each
#' sampled at 0, 2, ..., 100 percent of one gait cycle. This function returns
#' the required variable-major row order and explicit row keys. The anatomical
#' model, rotation signs and side conventions must match the supplied original
#' feature basis. Matching names alone does not establish that compatibility.
#'
#' @return A 459-row tibble with `variable`, `component`, `percent` and `key`.
#' @export
gait_gdi_layout <- function() {
  variable <- c(rep("PelvisAngles", 3L), rep("HipAngles", 3L),
                "KneeAngles", "AnkleAngles", "FootProgressAngles")
  component <- c("x", "y", "z", "x", "y", "z", "x", "x", "z")
  variable <- rep(variable, each = 51L)
  component <- rep(component, each = 51L)
  percent <- rep(seq(0, 100, by = 2), 9L)
  tibble::tibble(variable = variable, component = component, percent = percent,
                key = paste(variable, component, percent, sep = ":"))
}

#' Register an externally supplied, numerically verified GDI reference
#'
#' This conditional implementation requires the original Schwartz--Rozumalski
#' 15-feature basis and a compatible control reference supplied by the caller.
#' No basis or control data are bundled, downloaded or estimated. A generic PCA
#' basis is not a substitute for the original GDI basis.
#'
#' Two or more independently calculated verification cases are required before
#' the reference can be used. The constructor checks labelled ordering,
#' orthonormality and numerical agreement. These checks cannot authenticate the
#' source of a basis or establish its applicability to a clinical population.
#' Record the original basis source, control population, participant/side
#' weighting and independent calculator in `provenance`.
#'
#' The reference retains the supplied verification curves so that verification
#' can be repeated when scoring, including after accidental object modification.
#' It therefore may contain person-level data supplied by the caller.
#'
#' @param basis Real finite 459-by-15 matrix of the original feature vectors.
#'   Row names must equal `gait_gdi_layout()$key`, and column names `f1` to `f15`.
#'   Labelling the rows is an explicit declaration of their meaning; do not
#'   merely relabel coefficients from a different order or basis.
#' @param control_mean Named numeric vector `f1` to `f15`: mean control feature
#'   coefficients in this same basis.
#' @param control_log_mean,control_log_sd Mean and sample standard deviation of
#'   the controls' natural-log Euclidean distances from `control_mean`.
#'   Supply the statistics of the intended independent control units; duplicated
#'   sides or cycles must not silently change their weighting or SD denominator.
#' @param provenance List containing nonempty text fields `basis`, `controls`
#'   and `verification`. Include stable source/version identifiers and the
#'   reference construction and weighting in these descriptions.
#' @param verification List with `kinematics`, a finite 459-by-case matrix whose
#'   row names equal the layout keys and whose column names identify cases, and
#'   `gdi`, a named vector of independently computed scores with those same names.
#'   At least two cases with distinct scores are required. Values must be in
#'   degrees and use the exact original ordering and conventions.
#' @param tolerance Maximum absolute score discrepancy in verification, positive
#'   and no greater than `1e-6`. Defaults to `1e-8`; use full-precision oracles.
#' @return A `gait_gdi_reference` containing the supplied inputs, provenance and
#'   verification discrepancy. This object is required by [gait_deviation_index()].
#' @references Schwartz MH, Rozumalski A (2008). The gait deviation index:
#'   a new comprehensive index of gait pathology. Gait & Posture 28:351--357.
#'   \doi{10.1016/j.gaitpost.2008.05.001}.
#' @export
gait_gdi_reference <- function(basis, control_mean, control_log_mean,
                               control_log_sd, provenance, verification,
                               tolerance = 1e-8) {
  if (missing(verification))
    cli::cli_abort("Supply independent verification kinematics and GDI scores.")
  x <- list(basis = basis, control_mean = control_mean,
            control_log_mean = control_log_mean, control_log_sd = control_log_sd,
            provenance = provenance, verification = verification, tolerance = tolerance)
  x$verification_error <- .gdi_check_reference(x)
  structure(x, class = "gait_gdi_reference")
}

.gdi_check_reference <- function(x) {
  layout <- gait_gdi_layout()
  features <- paste0("f", seq_len(15L))
  b <- x$basis
  if (!is.matrix(b) || !is.numeric(b) || is.complex(b) ||
      !identical(dim(b), c(459L, 15L)) || any(!is.finite(b)) ||
      !identical(rownames(b), layout$key) || !identical(colnames(b), features)) {
    cli::cli_abort("Supply a finite 459-by-15 basis with the exact GDI layout row keys and columns f1 to f15.")
  }
  gram <- crossprod(b)
  if (any(!is.finite(gram)) || max(abs(gram - diag(15L))) > 1e-6)
    cli::cli_abort("GDI feature columns must be orthonormal; no basis is estimated or repaired.")
  if (!is.numeric(x$control_mean) || is.complex(x$control_mean) ||
      !is.null(dim(x$control_mean)) || length(x$control_mean) != 15L ||
      any(!is.finite(x$control_mean)) || !identical(names(x$control_mean), features))
    cli::cli_abort("control_mean must contain finite coefficients named f1 to f15 in order.")
  if (!.gdi_scalar(x$control_log_mean) || !.gdi_scalar(x$control_log_sd) ||
      x$control_log_sd <= 0)
    cli::cli_abort("Control log-distance mean must be finite and its sample SD strictly positive.")
  fields <- c("basis", "controls", "verification")
  if (!is.list(x$provenance) || !all(fields %in% names(x$provenance)) ||
      anyDuplicated(names(x$provenance)) ||
      !all(vapply(x$provenance[fields], function(z) is.character(z) &&
        length(z) == 1L && !is.na(z) && nzchar(trimws(z)), logical(1))))
    cli::cli_abort("provenance must describe the basis, controls and independent verification sources.")
  if (!.gdi_scalar(x$tolerance) || x$tolerance <= 0 || x$tolerance > 1e-6)
    cli::cli_abort("Verification tolerance must be positive and no greater than 1e-6.")
  v <- x$verification
  if (!is.list(v) || !all(c("kinematics", "gdi") %in% names(v)))
    cli::cli_abort("Supply independent verification kinematics and GDI scores.")
  k <- v$kinematics
  if (!is.matrix(k) || !is.numeric(k) || is.complex(k) || nrow(k) != 459L ||
      ncol(k) < 2L || any(!is.finite(k)) || !identical(rownames(k), layout$key) ||
      is.null(colnames(k)) || anyNA(colnames(k)) || any(!nzchar(trimws(colnames(k)))) ||
      anyDuplicated(colnames(k)))
    cli::cli_abort("Verification needs at least two finite, named cases with exact GDI layout row keys.")
  if (!is.numeric(v$gdi) || is.complex(v$gdi) || !is.null(dim(v$gdi)) ||
      length(v$gdi) != ncol(k) || any(!is.finite(v$gdi)) ||
      length(unique(v$gdi)) < 2L || !identical(names(v$gdi), colnames(k)))
    cli::cli_abort("Verification GDI scores must be finite, named by case and include distinct values.")
  actual <- vapply(seq_len(ncol(k)), function(j) .gdi_score_vector(k[, j], x)$gdi, numeric(1))
  error <- max(abs(actual - v$gdi))
  if (!is.finite(error) || error > x$tolerance)
    cli::cli_abort("The supplied reference does not reproduce its independent verification scores within tolerance.")
  error
}

.gdi_scalar <- function(x) is.numeric(x) && !is.complex(x) &&
  is.null(dim(x)) && length(x) == 1L && is.finite(x)

.gdi_score_vector <- function(value, reference) {
  coefficients <- as.vector(crossprod(reference$basis, value))
  delta <- coefficients - reference$control_mean
  if (any(!is.finite(delta))) cli::cli_abort("GDI feature coefficients exceed the finite numeric range.")
  scale <- max(abs(delta))
  if (scale == 0) return(list(gdi = NA_real_, distance = 0, log_distance = -Inf,
                             status = "undefined: zero feature distance"))
  log_distance <- log(scale) + log(sum((delta / scale)^2)) / 2
  distance <- exp(log_distance)
  score <- 100 - 10 * (log_distance - reference$control_log_mean) / reference$control_log_sd
  if (!is.finite(distance) || !is.finite(score))
    cli::cli_abort("GDI distance or score exceeds the finite numeric range.")
  list(gdi = score, distance = distance, log_distance = log_distance, status = "complete")
}

#' Compute the original GDI with a supplied verified reference
#'
#' Projects each complete side/cycle onto the supplied original 15-feature
#' basis. If `c = t(basis) %*% kinematics`, the distance is
#' `d = sqrt(sum((c - control_mean)^2))`, and the score is
#' `100 - 10 * (log(d) - control_log_mean) / control_log_sd`.
#' No control statistics, feature basis, missing values or phase samples are
#' inferred. A score is returned for each side/cycle without averaging cycles or
#' combining sides. The averaging rule for a study must be specified separately.
#'
#' Data must use the original compatible kinematic model, degree units, angle
#' signs and side conventions. The fixed variable order is given by
#' [gait_gdi_layout()]. Generate the exact phase grid with
#' `gait_normalise(x, n = 51)`. Arbitrary video angles or other anatomical models
#' do not become compatible merely by renaming columns. Numerical verification
#' of the algorithm does not establish clinical validity for a new population.
#'
#' Scores are not clipped at 0 or 100. A ten-point decrease is one reference
#' log-distance SD farther from the control centre. A zero feature distance has
#' no finite logarithm and returns `gdi = NA` with an explicit status.
#'
#' @param data Long curve table for one person, with `variable`, `component`,
#'   `side`, `cycle`, `percent` and `value`, as returned by [gait_normalise()].
#'   The nine required curves must be finite at every exact 2-percent phase for
#'   each supplied side/cycle. Other variables/components are ignored. Duplicate
#'   or missing required rows are errors. Phase comparisons allow `1e-8` percent
#'   floating-point tolerance. No interpolation or partial GDI is used.
#'   Every side/cycle present in the input is checked, including groups containing
#'   only unrelated variables; filter to the intended side/cycles first.
#' @param reference A verified [gait_gdi_reference()]. There is no default.
#' @param unit Explicit declaration `"deg"` or `"degrees"`. Other units fail.
#' @return A tibble with `side`, `cycle`, `gdi`, `distance`, `log_distance`,
#'   `complete` and `status`. Reference provenance and verification discrepancy
#'   are retained as attributes; the coefficient matrix and input curves are not.
#' @export
gait_deviation_index <- function(data, reference, unit) {
  if (missing(reference) || !inherits(reference, "gait_gdi_reference"))
    cli::cli_abort("Supply an externally sourced, verified gait_gdi_reference; no default GDI basis is bundled.")
  verification_error <- .gdi_check_reference(reference)
  if (missing(unit) || !is.character(unit) || length(unit) != 1L ||
      is.na(unit) || !unit %in% c("deg", "degrees"))
    cli::cli_abort("Explicitly declare unit = 'deg' for compatible degree-valued kinematics.")
  required <- c("variable", "component", "side", "cycle", "percent", "value")
  if (!is.data.frame(data) || !all(required %in% names(data)) || !nrow(data))
    cli::cli_abort("Supply a nonempty labelled curve table with side and cycle identifiers.")
  if ("subject" %in% names(data) && (anyNA(data$subject) || length(unique(data$subject)) != 1L))
    cli::cli_abort("Score one person at a time; subject identifiers must not be mixed.")
  d <- as.data.frame(data)
  if (anyNA(d[, c("variable", "component", "side", "cycle")]) ||
      any(!d$side %in% c("left", "right")) || any(!nzchar(trimws(as.character(d$cycle)))))
    cli::cli_abort("Variable, component, anatomical side and cycle identifiers must be complete.")
  if (!is.numeric(d$percent) || is.complex(d$percent) || !is.numeric(d$value) || is.complex(d$value))
    cli::cli_abort("Curve phases and values must be real numeric values.")
  stated_side <- vapply(as.character(d$variable), .variable_side, character(1))
  if (any(!is.na(stated_side) & stated_side != d$side))
    cli::cli_abort("Variable side labels conflict with the side column.")
  d$variable <- vapply(as.character(d$variable), .strip_side, character(1))
  layout <- gait_gdi_layout()
  wanted <- unique(paste(layout$variable, layout$component, sep = ":"))
  if ("unit" %in% names(d)) {
    relevant <- paste(d$variable, d$component, sep = ":") %in% wanted
    if (anyNA(d$unit[relevant]) || any(!d$unit[relevant] %in% c("deg", "degrees")))
      cli::cli_abort("The required curves' unit column conflicts with the degree declaration.")
  }
  groups <- unique(d[, c("side", "cycle"), drop = FALSE])
  out <- lapply(seq_len(nrow(groups)), function(i) {
    z <- d[d$side == groups$side[i] & d$cycle == groups$cycle[i] &
             paste(d$variable, d$component, sep = ":") %in% wanted, ]
    grid <- round(z$percent / 2) * 2
    if (nrow(z) != 459L || any(!is.finite(z$value)) || any(!is.finite(z$percent)) ||
        any(!grid %in% seq(0, 100, by = 2)) || any(abs(z$percent - grid) > 1e-8))
      cli::cli_abort("Every side/cycle needs nine complete degree curves at exactly 0, 2, ..., 100 percent; no partial GDI is defined.")
    key <- paste(z$variable, z$component, grid, sep = ":")
    if (anyDuplicated(key) || !setequal(key, layout$key))
      cli::cli_abort("Required GDI variable/phase rows are duplicated or missing.")
    score <- .gdi_score_vector(z$value[match(layout$key, key)], reference)
    tibble::tibble(side = as.character(groups$side[i]), cycle = groups$cycle[i],
      gdi = score$gdi, distance = score$distance, log_distance = score$log_distance,
      complete = TRUE, status = score$status)
  })
  out <- do.call(rbind, out)
  attr(out, "reference_provenance") <- reference$provenance
  attr(out, "reference_verification_error") <- verification_error
  out
}

#' @export
print.gait_gdi_reference <- function(x, ...) {
  cat("<gait_gdi_reference> externally supplied basis, 459 inputs and 15 features\n")
  cat("Verification cases:", ncol(x$verification$kinematics),
      " Maximum score discrepancy:", format(x$verification_error, digits = 3), "\n")
  cat("Basis:", x$provenance$basis, "\nControls:", x$provenance$controls, "\n")
  invisible(x)
}
