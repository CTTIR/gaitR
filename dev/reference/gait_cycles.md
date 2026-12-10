# Segment gait cycles

Builds gait cycles (strides) from consecutive foot strikes of the same
side and checks each cycle: it must lie within one walking pass, its
duration must lie within `stride_time` (seconds), and it must contain
exactly one foot off of the same side. A missed foot strike merges two
strides into one cycle; such cycles are recognised by two opposite-side
foot strikes or foot offs inside (`reason` `"opposite_events"`) or by a
duration above 1.5 times the median of the other valid cycles of that
side (`"long"`, with at least three cycles). Opposite-side foot off and
foot strike within the cycle are recorded when present; they are needed
for double support and step parameters.

## Usage

``` r
gait_cycles(
  x,
  stride_time = c(0.6, 2.5),
  source = c("auto", "algorithm", "file", "forceplate", "user"),
  ...
)
```

## Arguments

- x:

  A `gait_trial` with events (see
  [`gait_detect_events()`](https://cttir.github.io/gaitR/dev/reference/gait_detect_events.md)).

- stride_time:

  Plausible range of stride durations in seconds.

- source:

  Which events to use: `"auto"` takes the first available of algorithm,
  file, force-plate and user events; or name one of them. The choice is
  stored in the column `source` and used by
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md).

- ...:

  Passed to
  [`gait_passes()`](https://cttir.github.io/gaitR/dev/reference/gait_passes.md).

## Value

The `gait_trial` with `x$cycles` filled. When force-plate events are
present (see
[`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)),
the column `force_plate` marks cycles whose foot strike lies within 50
ms of a clean plate contact of the same foot. Joint moments and powers
of inverse-dynamics models such as 'Plug-in Gait' are only meaningful in
those cycles.

## Examples

``` r
tr <- gait_detect_events(gait_simulate(n_strides = 5))
tr <- gait_cycles(tr)
tr$cycles
#> # A tibble: 7 × 10
#>   side  cycle start_time end_time foot_off_time opposite_foot_off_time
#>   <chr> <int>      <dbl>    <dbl>         <dbl>                  <dbl>
#> 1 left      1      1.10      2.19          1.75                  1.21 
#> 2 left      2      2.19      3.28          2.84                  2.30 
#> 3 left      3      3.28      4.38          3.93                  3.39 
#> 4 right     1      0.557     1.65          1.21                  0.662
#> 5 right     2      1.65      2.74          2.30                  1.75 
#> 6 right     3      2.74      3.83          3.39                  2.84 
#> 7 right     4      3.83      4.92          4.48                  3.93 
#> # ℹ 4 more variables: opposite_foot_strike_time <dbl>, valid <lgl>,
#> #   reason <chr>, source <chr>
```
