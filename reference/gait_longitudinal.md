# Describe within-participant change between visits

Finite cycle values are averaged within each trial, then trial means are
averaged with equal weight within participant, visit, side and
parameter. Thus a longer recording cannot dominate another recording.
Conditions can be kept separate with `by`; they are otherwise pooled.
Missing values and unpaired visits remain visible through counts and
`status`.

## Usage

``` r
gait_longitudinal(data, baseline, followup, by = character())
```

## Arguments

- data:

  Long cycle-level outcomes, for example
  [`gait_study_parameters()`](https://cttir.github.io/gaitR/reference/gait_study_parameters.md).
  Required columns are `subject`, `visit`, `trial_id`, `side`,
  `parameter`, `unit`, and numeric `value`.

- baseline, followup:

  Distinct visit labels to compare.

- by:

  Additional columns such as `"condition"` to keep separate.

## Value

One row per participant, side, parameter and optional grouping, with
visit means, change, trial/value counts and pairing status. Attribute
`weighting` states the aggregation rule; `n_other_visit_rows` records
rows outside the requested visits.

## Details

This is a descriptive paired change (`followup - baseline`) in the
original unit, not an estimate of treatment effect, clinical importance
or statistical significance. There are no cycle-level confidence
intervals. Feed one row per independent participant to a suitable
inferential model if needed.

## Examples

``` r
d <- data.frame(subject = rep(c("P1", "P2"), each = 2),
  visit = rep(c("before", "after"), 2), trial_id = paste0("T", 1:4),
  side = "left", parameter = "speed", unit = "m/s", value = c(1, 1.2, .8, .9))
gait_longitudinal(d, "before", "after")
#> # A tibble: 2 × 18
#>   subject side  parameter unit  baseline_visit followup_visit baseline_mean
#>   <chr>   <chr> <chr>     <chr> <chr>          <chr>                  <dbl>
#> 1 P1      left  speed     m/s   before         after                    1  
#> 2 P2      left  speed     m/s   before         after                    0.8
#> # ℹ 11 more variables: followup_mean <dbl>, baseline_n_trials <dbl>,
#> #   followup_n_trials <dbl>, baseline_n_trials_total <dbl>,
#> #   followup_n_trials_total <dbl>, baseline_n_values <dbl>,
#> #   followup_n_values <dbl>, baseline_n_missing <dbl>,
#> #   followup_n_missing <dbl>, change <dbl>, status <chr>
```
