#' Reliability of repeated measurements
#'
#' Two-way intraclass correlations for a complete participants-by-measurements
#' design. Each column must represent the same rater, session or measurement
#' occasion for every participant. `type = "agreement"` estimates ICC(A,1) or
#' ICC(A,k) for random raters/occasions; `type = "consistency"` estimates ICC(C,1)
#' or ICC(C,k) for the specified fixed raters, removing their mean offsets.
#' `unit = "average"` describes the average of all k columns, not a single visit.
#'
#' Estimates use two-way ANOVA mean squares. Negative ICC estimates are retained.
#' Confidence intervals use F distributions (Satterthwaite denominator degrees
#' of freedom for absolute agreement); average-measure intervals are transformed
#' from the corresponding single-measure interval. This incorporates the
#' McGraw--Wong correction for average-measure agreement intervals.
#' An interval crossing a transformation pole, numerically unstable interval,
#' or interval incompatible with its point estimate is returned as `NA` with
#' an explicit `ci_method` explanation; it is not reversed or clipped.
#'
#' SEM is the square root of the estimated measurement-error variance: MSE for
#' consistency and MSE + (MS_measurement - MSE)/n for absolute agreement, divided
#' by k for an average score. MDC is `qnorm((1 + conf_level)/2) * sqrt(2) * SEM`.
#' It assumes two independent measurements with the specified error variance,
#' no systematic change, and approximately normal measurement errors. MDC is
#' a measurement-error threshold, not a minimal clinically important difference.
#'
#' Subject-by-rater interaction and residual error cannot be separated without
#' replicate cells. The model assumes independent participants, homogeneous
#' errors and an appropriate normal random-effects model. Incomplete designs
#' require another model; optional complete-case deletion removes whole rows
#' and reports how many participants were excluded. Replicate strides are not
#' independent participant rows.
#'
#' @param data Numeric matrix or data frame, participants in rows and repeated
#'   measurements in columns. At least two of each are required.
#' @param type `"agreement"` or `"consistency"`.
#' @param unit `"single"` or `"average"`.
#' @param conf_level Confidence level in (0, 1), also used for MDC.
#' @param na_action Fail on missing measurements, or use `"complete"` to remove
#'   every participant with any missing measurement. Infinite values fail.
#' @return A one-row tibble containing the ICC, confidence limits, SEM, MDC,
#'   design counts and definitions. Attribute `anova` contains the mean squares;
#'   `variance_components` contains the untruncated method-of-moments estimates.
#' @references
#' Shrout PE, Fleiss JL (1979). Intraclass correlations: uses in assessing rater
#' reliability. Psychological Bulletin 86:420--428. \doi{10.1037/0033-2909.86.2.420}.
#' McGraw KO, Wong SP (1996). Forming inferences about some intraclass correlation
#' coefficients. Psychological Methods 1:30--46. \doi{10.1037/1082-989X.1.1.30}.
#' Correction: \doi{10.1037/1082-989X.1.4.390}.
#' @export
#' @examples
#' # Published numerical example, not a gait reference population.
#' ratings <- matrix(c(9,2,5,8, 6,1,3,2, 8,4,6,8,
#'                     7,1,2,6, 10,5,6,9, 6,2,4,7), ncol = 4, byrow = TRUE)
#' gait_reliability(ratings, type = "agreement")
#' gait_reliability(ratings, type = "consistency", unit = "average")
gait_reliability <- function(data, type = c("agreement", "consistency"),
                              unit = c("single", "average"), conf_level = 0.95,
                              na_action = c("fail", "complete")) {
  type <- match.arg(type)
  unit <- match.arg(unit)
  na_action <- match.arg(na_action)
  .probability_level(conf_level, "conf_level")
  y <- as.matrix(data)
  if (!is.numeric(y) || is.complex(y) || length(dim(y)) != 2L || nrow(y) < 2L || ncol(y) < 2L) {
    cli::cli_abort("Data must be a numeric matrix with at least two participants and two measurements.")
  }
  if (any(is.infinite(y))) cli::cli_abort("Infinite measurements are not allowed.")
  omitted <- sum(!stats::complete.cases(y))
  if (omitted && na_action == "fail") {
    cli::cli_abort("Incomplete participant rows; use {.code na_action = 'complete'} for explicit complete-case analysis.")
  }
  y <- y[stats::complete.cases(y), , drop = FALSE]
  n <- nrow(y)
  k <- ncol(y)
  if (n < 2L) cli::cli_abort("At least two complete participants are required.")
  centred <- y - mean(y)
  if (!any(centred != 0)) cli::cli_abort("ICC is undefined when all measurements have zero variance.")
  participant <- rowMeans(centred)
  measurement <- colMeans(centred)
  residual <- sweep(sweep(centred, 1, participant, "-"), 2, measurement, "-")
  ms_p <- k * sum(participant^2) / (n - 1L)
  ms_m <- n * sum(measurement^2) / (k - 1L)
  ms_e <- sum(residual^2) / ((n - 1L) * (k - 1L))
  # Remove only floating-point round-off at an exactly additive design.
  if (ms_e <= .Machine$double.eps^2 * max(sum(centred^2), 1)) ms_e <- 0
  error <- ms_e + if (type == "agreement") (ms_m - ms_e) / n else 0
  numerator <- ms_p - ms_e
  denominator <- ms_p + (k - 1) * ms_e + if (type == "agreement") k * (ms_m - ms_e) / n else 0
  if (denominator <= 0) cli::cli_abort("This design has no estimable total variance for the requested ICC.")
  single <- numerator / denominator
  tail <- (1 + conf_level) / 2
  df_p <- n - 1L
  df_e <- (n - 1L) * (k - 1L)
  ci_status <- "F approximation"
  if (ms_e == 0 && (type == "consistency" || ms_m == 0)) {
    limits <- c(1, 1)
    ci_status <- "degenerate zero-error design"
  } else if (type == "consistency") {
    f_low <- ms_p / (ms_e * stats::qf(tail, df_p, df_e))
    f_high <- ms_p / ms_e * stats::qf(tail, df_e, df_p)
    limits <- (c(f_low, f_high) - 1) / (c(f_low, f_high) + k - 1)
  } else {
    w_m <- k * single * ms_m
    w_e <- (n * (1 - single) + k * single * (n - 1)) * ms_e
    df <- (w_m + w_e)^2 / (w_m^2 / (k - 1) + w_e^2 / df_e)
    if (!is.finite(df) || df <= 0) {
      limits <- c(NA_real_, NA_real_)
      ci_status <- "not estimable for this variance configuration"
    } else {
      f_low <- suppressWarnings(stats::qf(tail, df_p, df))
      f_high <- suppressWarnings(stats::qf(tail, df, df_p))
      other <- k * ms_m + (n * k - n - k) * ms_e
      limits <- c(n * (ms_p - f_low * ms_e) / (n * ms_p + f_low * other),
                   n * (f_high * ms_p - ms_e) / (n * f_high * ms_p + other))
    }
  }
  estimate <- single
  if (unit == "average") {
    average_denominator <- ms_p + if (type == "agreement") (ms_m - ms_e) / n else 0
    if (average_denominator <= 0) {
      cli::cli_abort("Average-score ICC is undefined because its between-participant variance denominator is not positive.")
    }
    estimate <- numerator / average_denominator
    transform_denominator <- 1 + (k - 1) * limits
    if (any(is.finite(transform_denominator) & transform_denominator <= 0)) {
      limits <- c(NA_real_, NA_real_)
      ci_status <- "not estimable: average-score interval crosses a transformation boundary"
    } else limits <- k * limits / transform_denominator
    error <- error / k
  }
  if (any(!is.finite(limits)) || limits[1] > estimate + 1e-10 ||
      limits[2] < estimate - 1e-10 || limits[1] > limits[2]) {
    limits <- c(NA_real_, NA_real_)
    if (!grepl("not estimable", ci_status, fixed = TRUE)) {
      ci_status <- "not estimable: unstable interval for this variance configuration"
    }
  }
  vc <- c(participant = (ms_p - ms_e) / k, measurement = (ms_m - ms_e) / n,
           residual = ms_e)
  sem <- sqrt(max(0, error))
  out <- tibble::tibble(
    model = sprintf("ICC(%s,%s)", if (type == "agreement") "A" else "C",
                      if (unit == "single") "1" else as.character(k)),
    type = type, unit = unit, n_participants = n, n_measurements = k,
    n_omitted = omitted, estimate = estimate, lower = limits[1], upper = limits[2],
    conf_level = conf_level, sem = sem,
    mdc = stats::qnorm(tail) * sqrt(2) * sem,
    sem_definition = if (type == "agreement") "rater/occasion plus residual error" else "residual error after rater/occasion offsets",
    negative_variance_component = any(vc < 0), ci_method = ci_status)
  attr(out, "anova") <- data.frame(term = c("participant", "measurement", "residual"),
                                    df = c(df_p, k - 1L, df_e), mean_square = c(ms_p, ms_m, ms_e))
  attr(out, "variance_components") <- vc
  out
}

.probability_level <- function(x, name) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0 || x >= 1) {
    cli::cli_abort("{.arg {name}} must be one finite probability between 0 and 1.")
  }
}

#' Plot intraclass correlation estimates and uncertainty
#' @param x One or more rows from [gait_reliability()], combined with `rbind()`.
#' @return A ggplot object. No qualitative reliability cut-offs are imposed.
#' @export
#' @examples
#' m <- cbind(c(1, 2, 4, 5), c(1.2, 2.1, 3.8, 5.3))
#' plot_gait_reliability(gait_reliability(m))
plot_gait_reliability <- function(x) {
  if (!all(c("model", "estimate", "lower", "upper", "conf_level") %in% names(x))) {
    cli::cli_abort("Use the output of {.fn gait_reliability}.")
  }
  x <- as.data.frame(x)
  x$label <- factor(make.unique(paste(x$model, sprintf("(%g%% CI)", x$conf_level * 100))),
                     levels = rev(make.unique(paste(x$model, sprintf("(%g%% CI)", x$conf_level * 100)))))
  intervals <- x[is.finite(x$lower) & is.finite(x$upper), ]
  ggplot2::ggplot(x, ggplot2::aes(x = .data$estimate, y = .data$label)) +
    ggplot2::geom_vline(xintercept = 0, linewidth = 0.35, colour = "#aaa297") +
    ggplot2::geom_segment(data = intervals,
      ggplot2::aes(x = .data$lower, xend = .data$upper, yend = .data$label),
      linewidth = 1.2, colour = gait_colours()[["accent"]]) +
    ggplot2::geom_point(size = 3, colour = "#30373b") +
    ggplot2::labs(x = "Intraclass correlation", y = NULL,
                   caption = if (nrow(intervals) < nrow(x)) "Non-finite interval endpoints are not drawn." else NULL) +
    theme_gait()
}
