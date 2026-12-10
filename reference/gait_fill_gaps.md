# Fill gaps in point trajectories

Interpolates missing samples inside trajectories. Gaps longer than
`max_gap` frames and missing samples at the start or end stay `NA`.

## Usage

``` r
gait_fill_gaps(x, max_gap = 10L, method = c("spline", "linear"), points = NULL)
```

## Arguments

- x:

  A `gait_trial`.

- max_gap:

  Longest gap (in frames) that is filled.

- method:

  `"spline"` (natural cubic spline through the valid samples) or
  `"linear"`.

- points:

  Point names to process; all points if `NULL`.

## Value

The modified `gait_trial`.

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
tr$points[50:55, "LHEE", ] <- NA
tr <- gait_fill_gaps(tr, max_gap = 10)
anyNA(gait_point(tr, "LHEE"))
#> [1] FALSE
```
