# Segment gait cycles

Builds gait cycles (strides) from consecutive foot strikes of the same
side and checks each cycle: it must lie within one walking pass, last
between `stride_time` seconds, and contain exactly one foot off of the
same side. Opposite-side foot off and foot strike within the cycle are
recorded when present; they are needed for double support and step
parameters.

## Usage

``` r
gait_cycles(
  x,
  stride_time = c(0.6, 2.5),
  source = c("auto", "algorithm", "file", "user"),
  ...
)
```

## Arguments

- x:

  A `gait_trial` with events (see
  [`gait_detect_events()`](https://cttir.github.io/gaitR/reference/gait_detect_events.md)).

- stride_time:

  Plausible range of stride durations in seconds.

- source:

  Which events to use: `"auto"` prefers algorithm events and falls back
  to events from the file; or `"algorithm"`, `"file"`, `"user"`.

- ...:

  Passed to
  [`gait_passes()`](https://cttir.github.io/gaitR/reference/gait_passes.md).

## Value

The `gait_trial` with `x$cycles` filled.

## Examples

``` r
tr <- gait_detect_events(gait_simulate(n_strides = 5))
tr <- gait_cycles(tr)
tr$cycles
#> # A tibble: 7 × 9
#>   side  cycle start_time end_time foot_off_time opposite_foot_off_time
#>   <chr> <int>      <dbl>    <dbl>         <dbl>                  <dbl>
#> 1 left      1      1.08      2.17          1.75                  1.21 
#> 2 left      2      2.17      3.27          2.84                  2.30 
#> 3 left      3      3.27      4.36          3.93                  3.39 
#> 4 right     1      0.538     1.63          1.21                  0.662
#> 5 right     2      1.63      2.72          2.30                  1.75 
#> 6 right     3      2.72      3.81          3.39                  2.84 
#> 7 right     4      3.81      4.90          4.48                  3.93 
#> # ℹ 3 more variables: opposite_foot_strike_time <dbl>, valid <lgl>,
#> #   reason <chr>
```
