#' Organise trials by participant and visit
#'
#' Keeps the recordings and their study identifiers together without changing
#' their processing. Trial identifiers are unique; participant and visit labels
#' may repeat across trials. Use coded identifiers when sharing a study.
#'
#' @param trials A uniquely named list of validated `gait_trial` objects.
#' @param metadata A data frame with one row per trial and columns `trial_id`,
#'   `subject`, and `visit`. Additional columns can describe condition or strata.
#' @return A `gait_study` list containing `trials` and metadata in trial order.
#' @seealso [gait_study_parameters()], [gait_longitudinal()]
#' @export
gait_study <- function(trials, metadata) {
  ids <- names(trials)
  if (!is.list(trials) || !length(trials) || is.null(ids) || anyNA(ids) ||
      any(!nzchar(ids)) || anyDuplicated(ids)) {
    cli::cli_abort("Trials must be a non-empty list with unique, non-empty names.")
  }
  m <- as.data.frame(metadata, stringsAsFactors = FALSE)
  .study_labels(m, c("trial_id", "subject", "visit"))
  if (anyDuplicated(m$trial_id) || nrow(m) != length(trials) ||
      !setequal(as.character(m$trial_id), ids)) {
    cli::cli_abort("Metadata must identify each named trial exactly once.")
  }
  for (i in seq_along(trials)) {
    tryCatch(validate_gait_trial(trials[[i]]), error = function(e)
      cli::cli_abort("Trial {.val {ids[i]}}: {conditionMessage(e)}"))
  }
  m <- m[match(ids, as.character(m$trial_id)), , drop = FALSE]
  rownames(m) <- NULL
  structure(list(trials = trials, metadata = tibble::as_tibble(m)), class = "gait_study")
}

#' Extract study outcomes while retaining trial identity
#'
#' Calls [gait_spatiotemporal()] on each processed trial. Events and cycles must
#' already exist; the function does not choose a detection method or silently
#' discard a failing recording. Each finite or missing cycle-level value retains
#' its participant, visit, trial, side, cycle and unit.
#'
#' @param x A [gait_study()].
#' @param ... Additional arguments passed to [gait_spatiotemporal()].
#' @return A long tibble with columns from the study metadata and `side`,
#'   `cycle`, `parameter`, `unit`, `value` and `start_time`.
#' @export
gait_study_parameters <- function(x, ...) {
  if (!inherits(x, "gait_study")) cli::cli_abort("Use {.fn gait_study} to construct a study.")
  x <- gait_study(x$trials, x$metadata)
  reserved <- c("side", "cycle", "parameter", "unit", "value", "start_time")
  if (any(reserved %in% names(x$metadata))) {
    cli::cli_abort("Study metadata must not contain outcome columns: {paste(intersect(reserved, names(x$metadata)), collapse = ', ')}.")
  }
  units <- c(stride_time = "s", step_time = "s", cadence = "steps/min",
             stance_pct = "%", swing_pct = "%", double_support_pct = "%",
             stride_length = "m", step_length = "m", step_width = "m", speed = "m/s")
  rows <- lapply(seq_along(x$trials), function(i) {
    st <- tryCatch(gait_spatiotemporal(x$trials[[i]], ...), error = function(e)
      cli::cli_abort("Trial {.val {names(x$trials)[i]}}: {conditionMessage(e)}"))
    do.call(rbind, lapply(names(units), function(p) {
      cbind(as.data.frame(x$metadata[rep(i, nrow(st)), , drop = FALSE]),
            as.data.frame(st[, c("side", "cycle", "start_time")]),
            parameter = p, unit = unname(units[p]), value = st[[p]],
            stringsAsFactors = FALSE)
    }))
  })
  tibble::as_tibble(do.call(rbind, rows))
}

#' Describe within-participant change between visits
#'
#' Finite cycle values are averaged within each trial, then trial means are
#' averaged with equal weight within participant, visit, side and parameter.
#' Thus a longer recording cannot dominate another recording. Conditions can
#' be kept separate with `by`; they are otherwise pooled. Missing values and
#' unpaired visits remain visible through counts and `status`.
#'
#' This is a descriptive paired change (`followup - baseline`) in the original
#' unit, not an estimate of treatment effect, clinical importance or statistical
#' significance. There are no cycle-level confidence intervals. Feed one row
#' per independent participant to a suitable inferential model if needed.
#'
#' @param data Long cycle-level outcomes, for example [gait_study_parameters()].
#'   Required columns are `subject`, `visit`, `trial_id`, `side`, `parameter`,
#'   `unit`, and numeric `value`.
#' @param baseline,followup Distinct visit labels to compare.
#' @param by Additional columns such as `"condition"` to keep separate.
#' @return One row per participant, side, parameter and optional grouping,
#'   with visit means, change, trial/value counts and pairing status. Attribute
#'   `weighting` states the aggregation rule; `n_other_visit_rows` records rows
#'   outside the requested visits.
#' @export
#' @examples
#' d <- data.frame(subject = rep(c("P1", "P2"), each = 2),
#'   visit = rep(c("before", "after"), 2), trial_id = paste0("T", 1:4),
#'   side = "left", parameter = "speed", unit = "m/s", value = c(1, 1.2, .8, .9))
#' gait_longitudinal(d, "before", "after")
gait_longitudinal <- function(data, baseline, followup, by = character()) {
  d <- as.data.frame(data, stringsAsFactors = FALSE)
  output_names <- c("change", "status", "baseline_visit", "followup_visit",
    paste0(rep(c("baseline_", "followup_"), each = 5),
      rep(c("mean", "n_trials", "n_trials_total", "n_values", "n_missing"), 2)))
  if (!is.character(by) || anyNA(by) || anyDuplicated(by) ||
      any(by %in% c("subject", "visit", "trial_id", "side", "parameter", "unit", "value", output_names))) {
    cli::cli_abort("{.arg by} must name distinct additional grouping columns.")
  }
  required <- c("subject", "visit", "trial_id", "side", "parameter", "unit", by)
  .study_labels(d, required)
  if (!"value" %in% names(d) || !is.numeric(d$value) || any(is.infinite(d$value))) {
    cli::cli_abort("Outcome values must be numeric, with NA for unavailable measurements.")
  }
  if (!is.character(baseline) || length(baseline) != 1L || is.na(baseline) ||
      !is.character(followup) || length(followup) != 1L || is.na(followup) ||
      !nzchar(baseline) || !nzchar(followup) || baseline == followup) {
    cli::cli_abort("Baseline and followup must be distinct, non-empty visit labels.")
  }
  # A trial cannot migrate between people, visits or conditions.
  identity <- unique(d[, c("trial_id", "subject", "visit", by), drop = FALSE])
  if (anyDuplicated(identity$trial_id)) cli::cli_abort("Each trial_id must belong to one participant, visit and grouping.")
  if ("cycle" %in% names(d)) {
    .study_labels(d, "cycle")
    if (anyDuplicated(d[, c("trial_id", "side", "parameter", "cycle"), drop = FALSE])) {
      cli::cli_abort("A trial/side/parameter/cycle occurs more than once; resolve duplicate observations first.")
    }
  }
  unit_key <- unique(d[, c("parameter", "unit"), drop = FALSE])
  if (anyDuplicated(unit_key$parameter)) cli::cli_abort("Each parameter must use one unit; convert explicitly before comparing.")
  other <- sum(!d$visit %in% c(baseline, followup))
  d <- d[d$visit %in% c(baseline, followup), , drop = FALSE]
  if (!nrow(d)) cli::cli_abort("No observations in the requested visits.")
  keys <- c("subject", "side", "parameter", "unit", by)
  groups <- .study_groups(d, keys)
  rows <- lapply(groups, function(ix) {
    a <- d[ix, , drop = FALSE]
    visit_mean <- function(label) {
      z <- a[a$visit == label, , drop = FALSE]
      split_values <- split(z$value, as.character(z$trial_id))
      usable <- lapply(split_values, function(v) v[is.finite(v)])
      means <- vapply(usable, function(v) if (length(v)) mean(v) else NA_real_, numeric(1))
      c(mean = if (any(is.finite(means))) mean(means[is.finite(means)]) else NA_real_,
        n_trials = sum(is.finite(means)), n_trials_total = length(means),
        n_values = sum(lengths(usable)), n_missing = sum(is.na(z$value)))
    }
    b <- visit_mean(baseline)
    f <- visit_mean(followup)
    ok <- is.finite(c(b["mean"], f["mean"]))
    status <- if (all(ok)) "paired" else if (!any(ok)) "neither visit available" else
      if (!ok[1]) "baseline unavailable" else "followup unavailable"
    out <- a[1, keys, drop = FALSE]
    out$baseline_visit <- baseline
    out$followup_visit <- followup
    for (nm in names(b)) {
      out[[paste0("baseline_", nm)]] <- unname(b[nm])
      out[[paste0("followup_", nm)]] <- unname(f[nm])
    }
    out$change <- if (all(ok)) unname(f["mean"] - b["mean"]) else NA_real_
    out$status <- status
    out
  })
  out <- tibble::as_tibble(do.call(rbind, rows))
  attr(out, "weighting") <- "cycle mean within trial, then equal trial means within participant/visit/group"
  attr(out, "n_other_visit_rows") <- other
  out
}

#' Build references within prespecified participant strata
#'
#' Each participant belongs to exactly one stratum. Within each stratum,
#' [gait_reference()] first averages the person's available cycles, then gives
#' each person equal weight. Strata are defined by supplied categorical labels;
#' the function does not estimate cut points or select a favourable reference.
#' A minimum stratum size is an explicit reporting safeguard, not evidence that
#' a small reference is representative. The per-phase `n` may be smaller when
#' participants have missing values and must also be inspected.
#'
#' @param curves A normalised curve table with a `subject` column.
#' @param participants A data frame with unique `subject` and the strata columns.
#'   Its participant set must match the curve table exactly.
#' @param strata One or more column names in `participants`.
#' @param min_subjects Minimum unique participants per stratum (at least two).
#'   Any undersized stratum causes an error rather than silent omission.
#' @param pool_sides Average anatomical sides as in [gait_reference()].
#' @param label,source Description and citation/version of the reference source.
#' @return A list with `references` (named `gait_reference` objects), a `strata`
#'   key with `n_subjects_total` (listed members) and `n_subjects_finite` (members
#'   contributing at least one finite curve value), and the membership table.
#'   Inspect each reference's per-phase `n` for local coverage.
#' @export
gait_reference_stratified <- function(curves, participants, strata,
                                      min_subjects = 2L, pool_sides = TRUE,
                                      label = NULL, source = NULL) {
  d <- as.data.frame(curves)
  p <- as.data.frame(participants, stringsAsFactors = FALSE)
  if (!is.character(strata) || !length(strata) || anyNA(strata) || anyDuplicated(strata) ||
      any(strata %in% c("subject", "stratum_id", "n_subjects_total", "n_subjects_finite"))) {
    cli::cli_abort("Strata must name distinct participant grouping columns.")
  }
  .study_labels(d, "subject")
  .study_labels(p, c("subject", strata))
  if (anyDuplicated(p$subject) || !setequal(as.character(d$subject), as.character(p$subject))) {
    cli::cli_abort("Participants must identify each curve subject exactly once, with no unmatched subjects.")
  }
  if (length(min_subjects) != 1L || !is.numeric(min_subjects) || !is.finite(min_subjects) ||
      min_subjects < 2 || min_subjects != as.integer(min_subjects)) {
    cli::cli_abort("min_subjects must be an integer of at least two.")
  }
  groups <- .study_groups(p, strata)
  counts <- lengths(groups)
  if (any(counts < min_subjects)) {
    cli::cli_abort("{sum(counts < min_subjects)} strata have fewer than {min_subjects} participants; revise or explicitly combine the prespecified strata.")
  }
  ids <- sprintf("stratum_%03d", seq_along(groups))
  refs <- vector("list", length(groups))
  keys <- vector("list", length(groups))
  p$stratum_id <- NA_character_
  for (i in seq_along(groups)) {
    take <- groups[[i]]
    subjects <- as.character(p$subject[take])
    dd <- d[as.character(d$subject) %in% subjects, , drop = FALSE]
    refs[[i]] <- gait_reference(dd, pool_sides = pool_sides, label = label, source = source)
    if (attr(refs[[i]], "n_subjects") < min_subjects) {
      cli::cli_abort("Stratum {.val {ids[i]}} has too few participants with finite curves.")
    }
    attr(refs[[i]], "stratum") <- p[take[1], strata, drop = FALSE]
    keys[[i]] <- cbind(stratum_id = ids[i], p[take[1], strata, drop = FALSE],
      n_subjects_total = length(take), n_subjects_finite = attr(refs[[i]], "n_subjects"))
    p$stratum_id[take] <- ids[i]
  }
  names(refs) <- ids
  list(references = refs, strata = tibble::as_tibble(do.call(rbind, keys)),
       participants = tibble::as_tibble(p), label = label, source = source)
}

.study_labels <- function(data, columns) {
  if (!all(columns %in% names(data)) || !nrow(data)) cli::cli_abort("Supply non-empty data with columns: {paste(columns, collapse = ', ')}.")
  for (nm in columns) {
    v <- data[[nm]]
    if (!is.atomic(v) || anyNA(v) || any(!nzchar(trimws(as.character(v))))) {
      cli::cli_abort("Column {.val {nm}} must contain non-missing, non-empty labels.")
    }
  }
}

.study_groups <- function(data, columns) {
  # Integer factor codes avoid collisions when user labels contain separators.
  code <- lapply(data[columns], function(v) match(v, unique(v)))
  key <- do.call(paste, c(code, sep = "/"))
  split(seq_len(nrow(data)), factor(key, levels = unique(key)))
}
