#' Compare two explicitly aligned gait waveforms
#'
#' Descriptive comparison of one pair of waveforms sampled on the same regular
#' 0--100 percent gait-cycle grid. The caller must establish the same variable,
#' units, sign convention and anatomical interpretation. No shifting, warping,
#' interpolation or missing-interval bridging is performed.
#'
#' Differences are `data - reference`. Bias, MAE and RMSE are the arithmetic
#' mean difference, mean absolute difference and root mean squared difference
#' across paired grid points, with equal weight per point (including both
#' endpoints). Peak error is the largest absolute difference; ties report the
#' first grid point. Pearson correlation describes shape association, not
#' agreement, and is undefined for a constant waveform. No p-values or confidence
#' intervals treat autocorrelated phase samples as independent observations.
#'
#' Missing values fail by default. `allow_partial = TRUE` reports metrics only
#' over finite pairs, labels the result incomplete, and retains missing samples
#' in the returned curves. Coverage is the percentage of paired grid points,
#' not the percentage of a continuously observed time interval. Partial and
#' complete summaries must not be interpreted interchangeably.
#'
#' @param data,reference Real numeric vectors of equal length, at least three
#'   regularly spaced phase samples. Supply NA for unavailable measurements.
#' @param percent Common phase grid. Defaults to equally spaced 0--100 percent.
#' @param unit Measurement unit, for example `"degrees"` or `"N/kg"`.
#' @param allow_partial Explicitly permit incomplete paired samples.
#' @return A `gait_waveform_comparison` list with a one-row `summary` and `curves`
#'   containing all input samples, their differences and paired availability.
#' @export
#' @examples
#' phase <- seq(0, 100, length.out = 101)
#' reference <- 20 + 15 * sin(2 * pi * phase / 100)
#' z <- gait_compare_waveforms(reference + 5, reference, unit = "degrees")
#' z$summary # correlation is one despite a five-degree offset
#' plot_gait_waveforms(z)
gait_compare_waveforms <- function(data, reference,
                                   percent = seq(0, 100, length.out = length(data)),
                                   unit = "", allow_partial = FALSE) {
  .paired_real_vectors(data, reference, minimum = 3L)
  if (!is.numeric(percent) || is.complex(percent) || !is.null(dim(percent)) ||
      length(percent) != length(data) || any(!is.finite(percent)) ||
      abs(percent[1]) > 1e-8 || abs(utils::tail(percent, 1) - 100) > 1e-8 ||
      any(diff(percent) <= 0) ||
      max(abs(diff(percent) - 100 / (length(percent) - 1L))) > 1e-7) {
    cli::cli_abort("Supply a common, strictly increasing regular phase grid from 0 to 100 percent.")
  }
  if (!is.character(unit) || length(unit) != 1L || is.na(unit)) cli::cli_abort("unit must be one text label.")
  if (!is.logical(allow_partial) || length(allow_partial) != 1L || is.na(allow_partial)) {
    cli::cli_abort("allow_partial must be TRUE or FALSE.")
  }
  good <- is.finite(data) & is.finite(reference)
  if (!all(good) && !allow_partial) {
    cli::cli_abort("Incomplete paired waveform; use allow_partial = TRUE only for an explicitly partial comparison.")
  }
  if (sum(good) < 2L) cli::cli_abort("At least two finite paired samples are required.")
  difference <- data - reference
  if (any(is.infinite(difference))) cli::cli_abort("Waveform differences exceed the finite numeric range.")
  e <- difference[good]
  peak <- max(abs(e))
  rms <- if (peak == 0) 0 else peak * sqrt(mean((e / peak)^2))
  constant <- length(unique(data[good])) == 1L || length(unique(reference[good])) == 1L
  correlation <- if (constant) NA_real_ else stats::cor(
    data[good] / max(abs(data[good])), reference[good] / max(abs(reference[good])))
  summary <- tibble::tibble(n_points = length(data), n_paired = sum(good),
    coverage_pct = 100 * mean(good), complete = all(good), unit = unit,
    difference = "data - reference", bias = mean(e), mae = mean(abs(e)), rmse = rms,
    max_absolute_error = peak, max_error_percent = percent[good][which.max(abs(e))],
    correlation = correlation,
    correlation_status = if (constant) "undefined: constant waveform" else
      if (!is.finite(correlation)) "undefined: numerical degeneracy" else "Pearson association; not agreement")
  curves <- tibble::tibble(percent = percent, data = data, reference = reference,
    difference = difference, paired = good)
  structure(list(summary = summary, curves = curves), class = "gait_waveform_comparison")
}

#' Plot aligned waveforms and their difference
#' @param x Output of [gait_compare_waveforms()].
#' @return A ggplot object with the input curves and a separate difference panel.
#'   Missing intervals remain interrupted. No normative or inferential bands
#'   are inferred from the two input curves.
#' @export
plot_gait_waveforms <- function(x) {
  if (!inherits(x, "gait_waveform_comparison")) cli::cli_abort("Use the output of gait_compare_waveforms().")
  d <- x$curves
  curves <- rbind(
    data.frame(percent = d$percent, value = d$data, series = "Data", panel = "Aligned waveforms"),
    data.frame(percent = d$percent, value = d$reference, series = "Reference", panel = "Aligned waveforms"),
    data.frame(percent = d$percent, value = d$difference, series = "Difference", panel = "Data minus reference"))
  s <- x$summary
  ggplot2::ggplot(curves, ggplot2::aes(x = .data$percent, y = .data$value, colour = .data$series)) +
    ggplot2::geom_line(linewidth = 0.8, na.rm = TRUE) +
    ggplot2::facet_grid(panel ~ ., scales = "free_y") +
    ggplot2::scale_colour_manual(values = c(Data = gait_colours()[["accent"]],
      Reference = "#616d76", Difference = "#24699b"), name = NULL) +
    ggplot2::labs(x = "Gait cycle (%)", y = if (nzchar(s$unit)) s$unit else "Value",
      caption = sprintf("%s comparison: %d/%d paired grid points. Bias %.3g; RMSE %.3g. Correlation is association, not agreement.",
        if (s$complete) "Complete" else "Partial", s$n_paired, s$n_points, s$bias, s$rmse)) +
    theme_gait()
}

.paired_real_vectors <- function(x, y, minimum = 1L) {
  valid <- function(v) is.numeric(v) && !is.complex(v) && is.null(dim(v))
  if (!valid(x) || !valid(y) || length(x) != length(y) || length(x) < minimum) {
    cli::cli_abort("Supply equally sized real numeric vectors with at least {minimum} paired values.")
  }
  if (any(is.infinite(c(x, y)))) cli::cli_abort("Infinite values are not allowed; use NA for missing measurements.")
}

#' Describe bilateral symmetry with explicit direction and domains
#'
#' Computes one row per explicitly paired left/right scalar outcome. No pairing,
#' cycle averaging, or selection of a preferred limb is inferred. Values must
#' measure the same nonnegative ratio-scale quantity in the same units, such as
#' stride time or length. Signed joint angles and arbitrary-zero scales are
#' outside this API's domain; adding a constant can change these ratios.
#'
#' The signed symmetry index is `200 * (left - right) / (left + right)`, with
#' its absolute value reported separately. Zero indicates equality; the signed
#' range for nonnegative inputs is -200 to 200 percent. The ratio is `left/right`,
#' where one indicates equality. The signed log ratio is
#' `100 * (log(left) - log(right))`; zero indicates equality and the measure is
#' unbounded. Positive signed indices/log ratios mean larger left values.
#' Definitions and direction are explicit because symmetry conventions vary.
#'
#' Missing pairs remain missing. An all-zero pair has undefined relative
#' symmetry; a zero right denominator makes the ratio undefined, and either
#' zero makes the log ratio undefined. These cases are flagged rather than
#' silently labelled symmetric. No clinical cutoffs or uncertainty estimates
#' are implied. These are descriptive transformations, not an instrument score.
#'
#' @param left,right Matched real numeric vectors of nonnegative measurements.
#' @param unit Unit label for the original values and the raw difference.
#' @return A tibble with inputs, raw left-minus-right difference, signed and
#'   absolute symmetry index, ratio, log ratio, and a per-pair status.
#' @references
#' Robinson RO, Herzog W, Nigg BM (1987). Use of force platform variables to
#' quantify the effects of chiropractic manipulation on gait symmetry.
#' Journal of Manipulative and Physiological Therapeutics 10:172--176.
#' @export
#' @examples
#' gait_symmetry(c(1, 1.2, 0), c(1, 1, 0), unit = "s")
gait_symmetry <- function(left, right, unit = "") {
  .paired_real_vectors(left, right)
  if (any(c(left, right) < 0, na.rm = TRUE)) {
    cli::cli_abort("Symmetry ratios require nonnegative ratio-scale values; signed angles are not supported.")
  }
  if (!is.character(unit) || length(unit) != 1L || is.na(unit)) cli::cli_abort("unit must be one text label.")
  complete <- is.finite(left) & is.finite(right)
  positive_sum <- complete & (left > 0 | right > 0)
  index <- ratio <- log_ratio <- rep(NA_real_, length(left))
  # Scaling both limbs avoids overflow in the sum for large finite values.
  scale <- pmax(left[positive_sum], right[positive_sum])
  l <- left[positive_sum] / scale
  r <- right[positive_sum] / scale
  index[positive_sum] <- 200 * (l - r) / (l + r)
  valid_ratio <- complete & right > 0
  ratio[valid_ratio] <- left[valid_ratio] / right[valid_ratio]
  positive <- complete & left > 0 & right > 0
  log_ratio[positive] <- 100 * (log(left[positive]) - log(right[positive]))
  status <- ifelse(!complete, "missing pair", ifelse(!positive_sum,
    "undefined relative symmetry: both zero", ifelse(right == 0,
    "zero right: ratio and log ratio undefined", ifelse(left == 0,
    "zero left: log ratio undefined", "complete"))))
  overflow <- is.infinite(ratio)
  ratio[overflow] <- NA_real_
  status[overflow] <- "ratio exceeds finite numeric range"
  tibble::tibble(left = left, right = right, unit = unit, difference = left - right,
    symmetry_index = index, absolute_symmetry_index = abs(index), ratio = ratio,
    log_ratio = log_ratio, status = status)
}
