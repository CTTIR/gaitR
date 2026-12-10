# Compare detected gait events with reference events

Matches events of the same side and type one to one within a tolerance.
The assignment first maximises the number of matches, then minimises the
total absolute timing error. Events are ordered by time; exact ties
retain their input order. Duplicate reference annotations remain in the
denominator and cannot reuse a detection. Use this to check detection on
your own data.

## Usage

``` r
gait_compare_events(
  x,
  reference = "file",
  detected = "algorithm",
  tolerance = 0.15,
  edge = 0.1
)
```

## Arguments

- x:

  A `gait_trial` with events from at least two sources.

- reference:

  Source of the reference events (`"forceplate"`, `"file"`, `"user"` or
  `"algorithm"`).

- detected:

  Source of the events to check.

- tolerance:

  Largest time difference (s) that counts as a match.

- edge:

  Ignore reference events closer than this (s) to the start or end of
  the recording, where detectors cannot see the whole step.

## Value

A tibble with one row per eligible reference event (`side`, `type`,
`reference_time`, `detected_time`, `error` in s; `NA` when unmatched),
plus `reference_index` and `detected_index` identifying the original
rows in `x$events`. Attributes: `summary` gives reference, matched and
missed counts, detection percentage, bias, SD and mean absolute error in
ms, the percentage of matched events within 20 ms, and the percentage of
all reference events within 20 ms. `extra` contains unused detections in
reference-annotated side/type groups within the labelled interval (first
to last eligible reference, extended by `tolerance`). In-window
detections from groups with no references are returned separately as
`unassessed`; neither is a false-positive rate for partially labelled
data. `duplicate_references` counts repeated side/type/time annotations.

## Examples

``` r
tr <- vancriekinge_trials$healthy_1
tr <- gait_events_forceplate(tr)
tr <- gait_detect_events(gait_filter(gait_fill_gaps(tr), 6))
cmp <- gait_compare_events(tr, reference = "forceplate")
attr(cmp, "summary")
#> # A tibble: 2 × 10
#>   type            n n_matched n_missed detected_pct bias_ms sd_ms mae_ms
#>   <chr>       <int>     <int>    <int>        <dbl>   <dbl> <dbl>  <dbl>
#> 1 foot_off        3         3        0          100   -7.58  2.14   7.58
#> 2 foot_strike     3         3        0          100   17.1   5.31  17.1 
#> # ℹ 2 more variables: within_20ms_pct <dbl>,
#> #   all_reference_within_20ms_pct <dbl>
```
