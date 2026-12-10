# Spatiotemporal gait parameters

Computes temporal and spatial parameters for every valid gait cycle.
Spatial parameters use the heel position at foot strike, measured along
the walking direction (lengths) and perpendicular to it (width). They
need 3D data walked over ground; for treadmill trials pass
`treadmill_speed`, for image space trials only temporal parameters are
returned.

## Usage

``` r
gait_spatiotemporal(x, treadmill_speed = NULL, markers = NULL)
```

## Arguments

- x:

  A `gait_trial` with cycles (see
  [`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)).

- treadmill_speed:

  Belt speed in m/s for treadmill trials.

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

- stride length: progression of S's heel between its consecutive foot
  strikes; speed = stride length / stride time;

- step length and step width: distance along and across the walking
  direction between the other heel at its preceding foot strike and S's
  heel at foot strike.

## See also

[`gait_spatiotemporal_summary()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal_summary.md)

## Examples

``` r
tr <- gait_simulate(n_strides = 6, speed = 1.3)
tr <- gait_cycles(gait_detect_events(tr))
st <- gait_spatiotemporal(tr)
gait_spatiotemporal_summary(st)
#> # A tibble: 30 × 7
#>    parameter   side      n    mean        sd       cv symmetry_index
#>    <chr>       <chr> <int>   <dbl>     <dbl>    <dbl>          <dbl>
#>  1 stride_time left      4   1.09  0.0000297 0.00273       NA       
#>  2 stride_time right     5   1.09  0.0000107 0.000977      NA       
#>  3 stride_time both      9   1.09  0.0000205 0.00188        0.000995
#>  4 step_time   left      4   0.545 0.0000232 0.00425       NA       
#>  5 step_time   right     4   0.546 0.0000231 0.00423       NA       
#>  6 step_time   both      8   0.545 0.0000746 0.0137        -0.0245  
#>  7 cadence     left      4 110.    0.00300   0.00273       NA       
#>  8 cadence     right     5 110.    0.00108   0.000977      NA       
#>  9 cadence     both      9 110.    0.00207   0.00188       -0.000995
#> 10 stance_pct  left      4  61.3   0.00229   0.00373       NA       
#> # ℹ 20 more rows
```
