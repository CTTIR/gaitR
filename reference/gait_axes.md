# Laboratory axes of a trial

Determines the vertical axis (from the position of the pelvis relative
to the feet), the axis of walking progression and whether the trial was
recorded on a treadmill (pelvis displacement below 40 cm and below 0.15
m/s on average). For image space trials the vertical axis is `y`
(pointing down) and progression is `x`.

## Usage

``` r
gait_axes(x)
```

## Arguments

- x:

  A `gait_trial`.

## Value

A list with `vertical`, `vertical_sign` (+1 if up is positive),
`progression`, `mediolateral` (axis names `"x"`, `"y"` or `"z"`) and
`treadmill` (logical). `pelvis_source` identifies an explicitly
recognised cluster-centroid fallback when used. Missing usable pelvis
observations or an indeterminate upward direction cause an informative
error.

## Examples

``` r
gait_axes(gait_simulate(n_strides = 2))
#> $vertical
#> [1] "z"
#> 
#> $vertical_sign
#> [1] 1
#> 
#> $progression
#> [1] "x"
#> 
#> $mediolateral
#> [1] "y"
#> 
#> $treadmill
#> [1] FALSE
#> 
```
