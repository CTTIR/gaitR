# Spatiotemporal gait parameters

Computes temporal and spatial parameters for every valid gait cycle.
Spatial parameters use the heel position at foot strike in the
horizontal plane. The walking direction of each stride is the line
between the two foot strikes of the same foot, so the results do not
depend on how the walkway is aligned with the laboratory axes. They need
3D data; on a treadmill (see
[`gait_axes()`](https://cttir.github.io/gaitR/dev/reference/gait_axes.md))
the belt movement is added back with
[`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/dev/reference/gait_treadmill_to_overground.md),
from `treadmill_speed` when given and otherwise from the estimated belt
speed. For image space trials only temporal parameters are returned.

## Usage

``` r
gait_spatiotemporal(x, treadmill_speed = NULL, markers = NULL)
```

## Arguments

- x:

  A `gait_trial` with cycles (see
  [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)).

- treadmill_speed:

  Belt speed in m/s for treadmill trials, or `NULL` to estimate it.

- markers:

  Optional named list with `heel_left`, `heel_right`.

## Value

A tibble with one row per valid cycle. Times in seconds, lengths in
metres, speed in m/s, cadence in steps/min, phases in percent of the
cycle.

## Details

Definitions per cycle of side S (starting with foot strike of S):

- stride time: time between consecutive foot strikes of S;

- cadence: 120 / stride time (steps per minute);

- stance and swing: foot off of S as percentage of the cycle;

- double support: initial (foot strike of S to foot off of the other
  side) plus terminal (foot strike of the other side to foot off of S),
  in percent;

- step time: time from the preceding foot strike of the other side to
  the foot strike of S;

- stride length: horizontal distance of S's heel between its consecutive
  foot strikes; speed = stride length / stride time;

- step length and step width: distance along and perpendicular to the
  stride line of S between the other heel at its preceding foot strike
  and S's heel at foot strike.

'Vicon Nexus' uses the toe marker and counts the step from the opposite
foot strike inside the cycle; pass
`markers = list(heel_left = "LTOE", heel_right = "RTOE")` to reproduce
its lengths and widths. The first cycle of a side has no step time when
no opposite foot strike precedes it.

## See also

[`gait_spatiotemporal_summary()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal_summary.md)

## Examples

``` r
tr <- gait_simulate(n_strides = 6, speed = 1.3)
tr <- gait_cycles(gait_detect_events(tr))
st <- gait_spatiotemporal(tr)
gait_spatiotemporal_summary(st)
#> # A tibble: 30 × 7
#>    parameter   side      n    mean        sd      cv symmetry_index
#>    <chr>       <chr> <int>   <dbl>     <dbl>   <dbl>          <dbl>
#>  1 stride_time left      4   1.09  0.0000233 0.00214       NA      
#>  2 stride_time right     5   1.09  0.0000966 0.00886       NA      
#>  3 stride_time both      9   1.09  0.0000701 0.00642       -0.00112
#>  4 step_time   left      4   0.546 0.0000845 0.0155        NA      
#>  5 step_time   right     4   0.545 0.0000749 0.0137        NA      
#>  6 step_time   both      8   0.545 0.000210  0.0385         0.0674 
#>  7 cadence     left      4 110.    0.00235   0.00214       NA      
#>  8 cadence     right     5 110.    0.00974   0.00886       NA      
#>  9 cadence     both      9 110.    0.00707   0.00642        0.00112
#> 10 stance_pct  left      4  59.6   0.00366   0.00614       NA      
#> # ℹ 20 more rows
```
