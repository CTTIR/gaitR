#' Agreement between paired measurements
#'
#' Estimates bias and limits of agreement for `x - y`. Without repeated
#' participant IDs, rows are independent pairs. With repeated IDs, the
#' Bland--Altman (2007, section 3) model separates within-participant and
#' between-participant variation in paired differences. Unequal repeat counts
#' use the one-way ANOVA effective replication factor. Limits describe a
#' future single paired difference, not a participant's averaged measurements.
#'
#' Repeated pairs must measure the same occasion by both methods. This model
#' allows the true quantity to vary between occasions, assumes independent
#' participants and conditionally independent differences with homogeneous
#' within-participant variance, and does not model serial correlation or
#' unmatched repeats. A negative between-participant variance estimate is
#' truncated to zero and flagged in the result. Bias is the observation-weighted
#' mean difference; `participant_mean_bias` also reports the equally weighted
#' mean of participant means. Informative repeat counts need a different design.
#'
#' For independent pairs, the bias interval uses Student's t distribution and
#' limit intervals use the normal-theory delta approximation. For repeated
#' pairs, uncertainty uses a percentile bootstrap resampling whole participants
#' with all their paired observations. Bootstrap copies receive distinct
#' participant IDs. `loa_level` specifies the population coverage of the limits;
#' `conf_level` specifies uncertainty about their estimated endpoints. These are
#' different quantities. Distributional assumptions and proportional bias should
#' be assessed from plots; the function does not decide clinical interchangeability.
#'
#' @param x,y Numeric vectors of matched measurements in the same units.
#' @param subject Participant identifiers, one per pair. Omit only when every
#'   row is an independent participant. Matching occasions is the caller's task.
#' @param loa_level Population coverage of limits, default 0.95.
#' @param conf_level Confidence level for bias and limit endpoints.
#' @param bootstrap Number of participant bootstrap resamples for repeated data:
#'   at least 200, or 0 to omit confidence intervals. Default 2000.
#' @param seed Reproducible bootstrap seed. The caller's RNG state is restored.
#' @param na_action Fail on missing pairs or use `"complete"` to remove them
#'   explicitly. Infinite measurements are always rejected.
#' @return A `gait_agreement` list with `summary` (bias, limits, confidence
#'   intervals, counts, variance components and assumptions), paired `data` and
#'   optional `bootstrap` estimates. Units are the units supplied by the caller.
#' @references
#' Bland JM, Altman DG (1986). Statistical methods for assessing agreement
#' between two methods of clinical measurement. Lancet 327:307--310.
#' \doi{10.1016/S0140-6736(86)90837-8}.
#' Bland JM, Altman DG (2007). Agreement between methods of measurement with
#' multiple observations per individual. Journal of Biopharmaceutical Statistics
#' 17:571--582. \doi{10.1080/10543400701329422}.
#' @export
#' @examples
#' measured <- c(1.0, 1.2, 1.4, 1.5, 1.7)
#' reference <- c(1.1, 1.2, 1.3, 1.6, 1.6)
#' agreement <- gait_agreement(measured, reference)
#' agreement$summary
#' plot_gait_agreement(agreement)
gait_agreement <- function(x, y, subject = NULL, loa_level = 0.95,
                            conf_level = 0.95, bootstrap = 2000L, seed = 1L,
                            na_action = c("fail", "complete")) {
  na_action <- match.arg(na_action)
  .probability_level(loa_level, "loa_level")
  .probability_level(conf_level, "conf_level")
  if (!is.numeric(x) || !is.numeric(y) || is.complex(x) || is.complex(y) ||
      !is.null(dim(x)) || !is.null(dim(y)) || length(x) != length(y) || length(x) < 2L) {
    cli::cli_abort("Supply equally sized numeric vectors with at least two matched pairs.")
  }
  if (any(is.infinite(c(x, y)))) cli::cli_abort("Infinite measurements are not allowed.")
  if (is.null(subject)) subject <- as.character(seq_along(x))
  if (length(subject) != length(x) || anyNA(subject) || any(!nzchar(as.character(subject)))) {
    cli::cli_abort("Every pair needs a nonempty participant identifier when {.arg subject} is supplied.")
  }
  if (!is.numeric(bootstrap) || length(bootstrap) != 1L || !is.finite(bootstrap) ||
      bootstrap != floor(bootstrap) || (bootstrap != 0 && bootstrap < 200)) {
    cli::cli_abort("{.arg bootstrap} must be 0 or an integer of at least 200 resamples.")
  }
  if (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed) || seed != floor(seed) || seed < 0 || seed > .Machine$integer.max) {
    cli::cli_abort("{.arg seed} must be a nonnegative integer seed.")
  }
  good <- stats::complete.cases(x, y)
  omitted <- sum(!good)
  if (omitted && na_action == "fail") cli::cli_abort("Missing pairs; use {.code na_action = 'complete'} to exclude them explicitly.")
  n_subjects_input <- length(unique(subject))
  d <- data.frame(subject = as.character(subject[good]), x = x[good], y = y[good])
  d$mean <- (d$x + d$y) / 2
  d$difference <- d$x - d$y
  if (nrow(d) < 2L || length(unique(d$subject)) < 2L) {
    cli::cli_abort("Agreement requires at least two independent participants with complete pairs.")
  }
  groups <- split(d$difference, d$subject)
  repeated <- any(lengths(groups) > 1L)
  z <- stats::qnorm((1 + loa_level) / 2)
  estimates <- .agreement_components(groups, repeated, z)
  alpha <- (1 - conf_level) / 2
  intervals <- matrix(NA_real_, 3L, 2L,
                        dimnames = list(c("bias", "lower", "upper"), c("low", "high")))
  boot <- NULL
  n_bootstrap_valid <- 0L
  if (!repeated) {
    n <- nrow(d)
    t <- stats::qt(1 - alpha, n - 1L)
    sd <- estimates[["sd_difference"]]
    se <- c(sd / sqrt(n), rep(sd * sqrt(1 / n + z^2 / (2 * (n - 1L))), 2L))
    intervals[, 1] <- estimates[c("bias", "lower", "upper")] - t * se
    intervals[, 2] <- estimates[c("bias", "lower", "upper")] + t * se
    ci_method <- "t bias; approximate normal-theory limit intervals"
  } else if (bootstrap > 0) {
    had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
    if (had_seed) saved_seed <- get(".Random.seed", envir = .GlobalEnv)
    on.exit(if (had_seed) assign(".Random.seed", saved_seed, envir = .GlobalEnv) else
      if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) rm(".Random.seed", envir = .GlobalEnv), add = TRUE)
    set.seed(as.integer(seed))
    boot <- t(vapply(seq_len(bootstrap), function(i) {
      sampled <- groups[sample.int(length(groups), length(groups), replace = TRUE)]
      .agreement_components(sampled, TRUE, z)[c("bias", "lower", "upper")]
    }, numeric(3)))
    valid <- stats::complete.cases(boot)
    n_bootstrap_valid <- sum(valid)
    if (all(valid)) {
      intervals <- t(apply(boot, 2, stats::quantile, probs = c(alpha, 1 - alpha), names = FALSE))
      ci_method <- "participant-cluster percentile bootstrap"
    } else {
      ci_method <- "not estimable: some participant resamples have no within-participant replication"
    }
  } else ci_method <- "none requested"
  summary <- tibble::tibble(
    design = if (repeated) "paired repeats; varying true value" else "independent pairs",
    difference = "x - y", n_pairs = nrow(d), n_participants = length(groups),
    min_repeats = min(lengths(groups)), max_repeats = max(lengths(groups)),
    n_omitted_pairs = omitted, n_omitted_participants = n_subjects_input - length(groups),
    bias = estimates[["bias"]], participant_mean_bias = mean(vapply(groups, mean, numeric(1))),
    sd_difference = estimates[["sd_difference"]],
    lower = estimates[["lower"]], upper = estimates[["upper"]],
    bias_low = intervals[1, 1], bias_high = intervals[1, 2],
    lower_low = intervals[2, 1], lower_high = intervals[2, 2],
    upper_low = intervals[3, 1], upper_high = intervals[3, 2],
    within_variance = estimates[["within_variance"]],
    between_variance = estimates[["between_variance"]],
    between_variance_untruncated = estimates[["between_variance_untruncated"]],
    variance_truncated = estimates[["between_variance_untruncated"]] < 0,
    loa_level = loa_level, conf_level = conf_level, ci_method = ci_method,
    bootstrap = if (repeated) bootstrap else 0L,
    n_bootstrap_valid = n_bootstrap_valid,
    seed = if (repeated && bootstrap > 0) as.integer(seed) else NA_integer_)
  structure(list(summary = summary, data = tibble::as_tibble(d), bootstrap = boot),
              class = "gait_agreement")
}

.agreement_components <- function(groups, repeated, z) {
  counts <- lengths(groups)
  n <- sum(counts)
  means <- vapply(groups, mean, numeric(1))
  bias <- sum(counts * means) / n
  if (repeated) {
    subjects <- length(groups)
    if (n == subjects) return(c(bias = bias, lower = NA_real_, upper = NA_real_,
      sd_difference = NA_real_, within_variance = NA_real_, between_variance = NA_real_,
      between_variance_untruncated = NA_real_))
    within <- sum(vapply(seq_along(groups), function(i)
      sum((groups[[i]] - means[i])^2), numeric(1))) / (n - subjects)
    ms_between <- sum(counts * (means - bias)^2) / (subjects - 1L)
    n_effective <- (n - sum(counts^2) / n) / (subjects - 1L)
    raw_between <- (ms_between - within) / n_effective
    between <- max(0, raw_between)
    total <- within + between
  } else {
    total <- stats::var(unlist(groups, use.names = FALSE))
    within <- total
    raw_between <- between <- 0
  }
  spread <- sqrt(total)
  c(bias = bias, lower = bias - z * spread, upper = bias + z * spread,
    sd_difference = spread, within_variance = within, between_variance = between,
    between_variance_untruncated = raw_between)
}

#' Plot agreement and its estimated uncertainty
#' @param x Output of [gait_agreement()].
#' @param unit Unit label for both methods, for example `"m/s"` or `"ms"`.
#' @param show_ci Draw bands showing uncertainty in the bias and limit estimates.
#' @return A ggplot object. Points represent individual pairs, including repeated
#'   pairs; the caption gives the number of independent participants.
#' @export
plot_gait_agreement <- function(x, unit = "", show_ci = TRUE) {
  if (!inherits(x, "gait_agreement")) cli::cli_abort("Use the output of {.fn gait_agreement}.")
  s <- x$summary
  bands <- data.frame(estimate = c(s$bias, s$lower, s$upper),
                       low = c(s$bias_low, s$lower_low, s$upper_low),
                       high = c(s$bias_high, s$lower_high, s$upper_high),
                       statistic = factor(c("Bias", "Lower limit", "Upper limit"),
                                           levels = c("Bias", "Lower limit", "Upper limit")))
  suffix <- if (nzchar(unit)) paste0(" (", unit, ")") else ""
  p <- ggplot2::ggplot(x$data, ggplot2::aes(x = .data$mean, y = .data$difference))
  if (show_ci) {
    b <- bands[is.finite(bands$low) & is.finite(bands$high), ]
    p <- p + ggplot2::geom_rect(data = b, ggplot2::aes(ymin = .data$low, ymax = .data$high),
                                xmin = -Inf, xmax = Inf, inherit.aes = FALSE,
                                fill = "#d8c9bc", alpha = 0.30)
  }
  p + ggplot2::geom_hline(yintercept = 0, colour = "#aaa297", linewidth = 0.3) +
    ggplot2::geom_point(shape = 21, size = 2.4, colour = "#414a50", fill = "white", alpha = 0.75) +
    ggplot2::geom_hline(data = bands,
      ggplot2::aes(yintercept = .data$estimate, linetype = .data$statistic),
      colour = gait_colours()[["accent"]], linewidth = 0.7) +
    ggplot2::scale_linetype_manual(values = c("Bias" = "solid", "Lower limit" = "dashed", "Upper limit" = "dashed"), name = NULL) +
    ggplot2::labs(x = paste0("Mean of paired measurements", suffix),
                   y = paste0("Difference: x - y", suffix),
                   subtitle = sprintf("%g%% limits of agreement", 100 * s$loa_level),
                   caption = sprintf("%d pairs; %d participants. %g%% confidence bands: %s.",
                                       s$n_pairs, s$n_participants, 100 * s$conf_level, s$ci_method)) +
    theme_gait()
}
