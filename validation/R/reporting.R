# Participant-aware summaries shared by pooled and subgroup reports.
source(file.path("validation", "R", "helpers.R"))

participant_id <- function(d, id) {
  if ("subject" %in% names(d)) {
    subject <- as.character(d$subject)
    if (anyNA(subject) || any(!nzchar(subject)) || any(grepl("/", subject, fixed = TRUE)))
      stop("Missing or unresolved participant identity for ", id)
    return(if ("group" %in% names(d) && id == "vancriekinge2023")
      paste(d$group, subject, sep = "/") else subject)
  }
  pattern <- switch(id, vielemeyer2026 = "^(Ref[0-9]+).*",
    vanderzee2022 = "^(p[0-9]+)_.*", fukuchi2018_events_forceplate = "^(WBDS[0-9]+).*", NULL)
  if (is.null(pattern) || any(!grepl(pattern, basename(d$file))))
    stop("Cannot recover participant identity for ", id)
  sub(pattern, "\\1", basename(d$file))
}
trial_identity <- function(d) {
  if ("trial_id" %in% names(d)) return(d$trial_id)
  # Historical outputs omitted relative paths; all retained context is required.
  do.call(paste, c(d[intersect(c("group", "subject", "condition", "setting", "file"), names(d))], sep = "|"))
}
bootstrap_mean <- function(values, seed = 20261210L, replicates = 2000L) {
  values <- values[is.finite(values)]
  if (length(values) < 2L) return(c(lower = NA_real_, upper = NA_real_))
  set.seed(seed)
  stats::quantile(replicate(replicates, mean(sample(values, length(values), replace = TRUE))),
                   c(0.025, 0.975), names = FALSE)
}

report_event_subset <- function(d, id, label, population, reference_label) {
  if (!"reference" %in% names(d)) d$reference <- "file"
  d$trial_id <- trial_identity(d)
  d$participant <- participant_id(d, id)
  rows <- subjects <- list()
  for (rf in unique(d$reference)) for (m in unique(d$method)) for (ty in c("foot_strike", "foot_off")) {
    sub <- d[d$reference == rf & d$method == m & d$type == ty, ]
    if (!nrow(sub)) next
    ok <- sub$error[is.finite(sub$error)] * 1000
    sm <- summarise_events(sub, c("method", "type", "reference"))
    per_person <- do.call(rbind, lapply(split(sub, sub$participant, drop = TRUE), function(p) {
      e <- 1000 * p$error[is.finite(p$error)]
      data.frame(dataset = label, reference = rf, method = m, event = ty,
        participant = p$participant[1], trials = length(unique(p$trial_id)), n_ref = nrow(p),
        n_matched = length(e), bias_ms = if (length(e)) mean(e) else NA_real_,
        mae_ms = if (length(e)) mean(abs(e)) else NA_real_,
        all_reference_within_20ms_pct = 100 * sum(abs(e) <= 20 + 1e-9) / nrow(p))
    }))
    subjects[[length(subjects) + 1L]] <- per_person
    ci_bias <- bootstrap_mean(per_person$bias_ms)
    ci_mae <- bootstrap_mean(per_person$mae_ms)
    rows[[length(rows) + 1L]] <- data.frame(
      dataset_id = id, dataset = label, population = population,
      reference = if (rf == "forceplate") "force plates" else reference_label,
      reference_source = rf, trials = length(unique(sub$trial_id)), participants = nrow(per_person),
      participants_with_matches = sum(is.finite(per_person$bias_ms)),
      method = m, event = sub("_", " ", ty), n = nrow(sub), n_matched = length(ok),
      n_missed = nrow(sub) - length(ok), extra = sm$extra,
      detected_pct = sm$detected_pct, bias_ms = sm$bias_ms, sd_ms = sm$sd_ms,
      mae_ms = sm$mae_ms, within_20ms_pct = sm$within_20ms_pct,
      all_reference_within_20ms_pct = sm$all_reference_within_20ms_pct,
      participant_bias_ms = if (any(is.finite(per_person$bias_ms))) mean(per_person$bias_ms, na.rm = TRUE) else NA_real_,
      participant_bias_low_ms = ci_bias[1], participant_bias_high_ms = ci_bias[2],
      participant_mae_ms = if (any(is.finite(per_person$mae_ms))) mean(per_person$mae_ms, na.rm = TRUE) else NA_real_,
      participant_mae_low_ms = ci_mae[1], participant_mae_high_ms = ci_mae[2])
  }
  list(summary = do.call(rbind, rows), participants = do.call(rbind, subjects))
}
