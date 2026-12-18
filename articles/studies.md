# Participants, visits and reference strata

In a single analysis, several cycles may be available per recording,
several recordings per visit and several visits per person. Keeping
these levels explicit prevents a participant with more recorded strides
from dominating the result.

## Recordings with study identity

Use a unique `trial_id` for each recording and stable coded participant
and visit labels. Additional metadata can retain condition, equipment or
protocol version. The container validates every trial and checks that
metadata and recordings match exactly; it does not change processing
choices.

``` r

make_trial <- function(speed, seed) {
  x <- gait_simulate(n_strides = 4, speed = speed, seed = seed)
  gait_cycles(gait_detect_events(x))
}
study <- gait_study(
  list(P01_before = make_trial(1.0, 1), P01_after = make_trial(1.2, 2)),
  data.frame(trial_id = c("P01_before", "P01_after"), subject = "P01",
             visit = c("before", "after"), condition = "level"))
outcomes <- gait_study_parameters(study)
head(outcomes[, c("subject", "visit", "side", "parameter", "value", "unit")])
#> # A tibble: 6 × 6
#>   subject visit  side  parameter   value unit 
#>   <chr>   <chr>  <chr> <chr>       <dbl> <chr>
#> 1 P01     before left  stride_time 1.09  s    
#> 2 P01     before left  stride_time 1.09  s    
#> 3 P01     before right stride_time 1.09  s    
#> 4 P01     before right stride_time 1.09  s    
#> 5 P01     before right stride_time 1.09  s    
#> 6 P01     before left  step_time   0.546 s
```

Each output row retains its trial, side, cycle and measurement unit. A
failing trial stops with its identifier; it is not silently removed from
the study. Choose the event method, filtering and cycle exclusions
before creating the study, and keep that protocol consistent across
visits.

## Change within a participant

[`gait_longitudinal()`](https://cttir.github.io/gaitR/reference/gait_longitudinal.md)
first averages finite cycles within each trial, then gives each trial
equal weight within a participant and visit. It returns one paired
change per person, side and parameter. `by = "condition"` keeps walking
conditions separate. Missing visits remain in the table with an explicit
status and missing change.

``` r

change <- gait_longitudinal(outcomes, "before", "after", by = "condition")
change[change$parameter == "speed",
       c("subject", "side", "baseline_mean", "followup_mean", "change", "status")]
#> # A tibble: 2 × 6
#>   subject side  baseline_mean followup_mean change status
#>   <chr>   <chr>         <dbl>         <dbl>  <dbl> <chr> 
#> 1 P01     left           1.00          1.20  0.200 paired
#> 2 P01     right          1.00          1.20  0.200 paired
```

The following illustrative table is entirely synthetic. It has six
people, two visits and two trials per visit, with unequal cycle counts.
The plot is a descriptive account of paired values, not evidence of
treatment benefit.

``` r

d <- expand.grid(subject = sprintf("P%02d", 1:6), visit = c("before", "after"),
                 repetition = 1:2, stringsAsFactors = FALSE)
d$trial_id <- paste(d$subject, d$visit, d$repetition, sep = "_")
d$side <- "left"
d$parameter <- "speed"
d$unit <- "m/s"
d$value <- 0.8 + as.integer(factor(d$subject)) * .07 +
  ifelse(d$visit == "after", c(.12, -.04, .08, .02, .15, .06), 0) +
  ifelse(d$repetition == 1, -.02, .02)
d <- d[rep(seq_len(nrow(d)), ifelse(d$repetition == 1, 3, 5)), ]
paired <- gait_longitudinal(d, "before", "after")
long <- rbind(data.frame(subject = paired$subject, visit = "Before",
                        speed = paired$baseline_mean),
              data.frame(subject = paired$subject, visit = "After",
                         speed = paired$followup_mean))
long$visit <- factor(long$visit, levels = c("Before", "After"))
p1 <- ggplot2::ggplot(long, ggplot2::aes(visit, speed, group = subject)) +
  ggplot2::geom_line(colour = "#727C87", linewidth = .6) +
  ggplot2::geom_point(colour = "#A4583A", size = 2.5) +
  ggplot2::labs(x = NULL, y = "Speed (m/s)", title = "One line per person") +
  .article_theme()
p2 <- ggplot2::ggplot(paired, ggplot2::aes(change, subject)) +
  ggplot2::geom_vline(xintercept = 0, linetype = 2, colour = "#727C87") +
  ggplot2::geom_point(colour = "#24699B", size = 2.5) +
  ggplot2::labs(x = "After minus before (m/s)", y = NULL,
                title = "Paired descriptive change") + .article_theme()
patchwork::wrap_plots(p1, p2) + patchwork::plot_annotation(
  caption = "Synthetic example; equal trial weighting within each visit. No clinical threshold or inference is implied.")
```

![Synthetic participant speeds before and after a visit, with lines
linking the same person. A second panel shows each paired change;
neither panel treats repeated cycles as independent
people.](studies_files/figure-html/change-figure-1.png)

Before interpreting a change, examine `baseline_n_trials`,
`followup_n_trials` and the corresponding counts of total trials, finite
values and missing values. A change in the original measurement unit is
not automatically clinically important. [Reliability and
agreement](https://cttir.github.io/gaitR/articles/reliability.md)
explains measurement error, SEM and MDC; a treatment-effect model
requires its own design and assumptions.

## Prespecified reference strata

Provide participant-level membership before constructing references.
Each person must belong to one stratum, and the participant table must
match the curve data exactly. Repeated cycles are averaged within a
person before the population mean and standard deviation are calculated.

``` r

people <- lapply(1:8, function(i) {
  x <- make_trial(if (i <= 4) 1.0 else 1.4, i)
  z <- gait_normalise(x, variables = c("LKneeAngles", "RKneeAngles"))
  z$subject <- sprintf("P%02d", i)
  z
})
curves <- do.call(rbind, people)
participants <- data.frame(subject = sprintf("P%02d", 1:8),
                           protocol = rep(c("1.0 m/s", "1.4 m/s"), each = 4))
refs <- gait_reference_stratified(curves, participants, strata = "protocol",
  min_subjects = 4, label = "Simulated speed protocols",
  source = "gait_simulate; seeds 1:8; demonstration version 1")
refs$strata
#> # A tibble: 2 × 4
#>   stratum_id  protocol n_subjects_total n_subjects_finite
#>   <chr>       <chr>               <int>             <int>
#> 1 stratum_001 1.0 m/s                 4                 4
#> 2 stratum_002 1.4 m/s                 4                 4
```

These are simulated protocol groups, not a normative human population.
The function refuses undersized strata instead of dropping them.
`min_subjects` is a safeguard chosen by the analyst, not a sample-size
justification. Check the per-phase `n` within each reference as well:
missing trajectories can reduce the number of contributors at a
particular phase. The strata key distinguishes `n_subjects_total`, all
listed members, from `n_subjects_finite`, members with at least one
usable curve value. A person whose entire recording is missing remains
in the membership table but cannot contribute to the reference or
satisfy `min_subjects`.

Reference `source`, label, strata membership and per-phase participant
counts travel with the result. Keep the same version and membership when
comparing scores over time; changing the reference can change a score
even if the person’s gait is unchanged.

## Reproducible report inputs

``` r

saveRDS(study, "study-with-processing-history.rds")
write.csv(outcomes, "cycle-outcomes.csv", row.names = FALSE)
write.csv(change, "paired-changes.csv", row.names = FALSE)
saveRDS(refs, "reference-strata-v1.rds")
writeLines(capture.output(sessionInfo()), "session-info.txt")
```

Keep the analysis script and source checksums alongside these files.
Tables contain participant labels and study metadata; use coded
identifiers and review free text before sharing them.
