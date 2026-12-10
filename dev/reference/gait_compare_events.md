# Compare detected gait events with reference events

Matches every reference event (for example from force plates or from the
file) to the nearest detected event of the same side and type within a
tolerance, one to one, and reports the timing error. Use it to check
event detection on your own data, as was done for the published
validation of gaitR (see the `validation/` folder of the source
repository).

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

A tibble with one row per reference event (`side`, `type`,
`reference_time`, `detected_time`, `error` in s; `NA` when unmatched)
and attributes `summary` (per type: n, detected %, bias, SD, mean
absolute error in ms, % within 20 ms) and `extra` (detected events
without a reference partner).

## Examples

``` r
tr <- vancriekinge_trials$healthy_1
tr <- gait_events_forceplate(tr)
tr <- gait_detect_events(gait_filter(gait_fill_gaps(tr), 6))
cmp <- gait_compare_events(tr, reference = "forceplate")
attr(cmp, "summary")
#> # A tibble: 2 × 7
#>   type            n detected_pct bias_ms sd_ms mae_ms within_20ms_pct
#>   <chr>       <int>        <dbl>   <dbl> <dbl>  <dbl>           <dbl>
#> 1 foot_off        3          100   -7.58  2.14   7.58           100  
#> 2 foot_strike     3          100   17.1   5.31  17.1             66.7
```
