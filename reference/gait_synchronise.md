# Align an acquisition clock using paired synchronisation anchors

Fits `reference_time = offset + scale * time` to explicitly paired
anchors. With `drift = FALSE`, scale is one and the mean offset is used.
With drift, least squares estimates both terms. This does not discover
correspondences or resolve ambiguous periodic gait signals. Inspect the
returned residuals and use independent anchors to assess extrapolation.

## Usage

``` r
gait_synchronise(x, time, reference_time, drift = FALSE)
```

## Arguments

- x:

  A `gait_trial`.

- time:

  Anchor times on the acquisition clock, in seconds.

- reference_time:

  Corresponding times on the reference clock, in seconds.

- drift:

  Estimate a clock-rate difference as well as an offset.

## Value

A `gait_trial`; `attr(x, "clock_fit")` contains offset, scale, paired
anchors and residuals in seconds. Rates are divided by the fitted scale.

## Details

Apply clock alignment before filtering and event detection. Points and
analog values remain unchanged; their rates and start time, and exact
event times, use the fitted clock. Cached cycles, simulation truth and
an existing treadmill speed estimate are cleared because they depend on
the old clock. Physical coordinate frames and units are unchanged.

## Examples

``` r
x <- gait_simulate(n_strides = 3)
y <- gait_synchronise(x, time = c(1, 2), reference_time = c(1.2, 2.2))
attr(y, "clock_fit")
#> $offset
#> [1] 0.2
#> 
#> $scale
#> [1] 1
#> 
#> $drift
#> [1] FALSE
#> 
#> $anchors
#>   time reference_time    residual_s
#> 1    1            1.2 -2.220446e-16
#> 2    2            2.2  0.000000e+00
#> 
```
