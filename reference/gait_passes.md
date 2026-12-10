# Detect straight walking passes

Splits a trial into passes of steady walking and excludes standing and
turning, which are common when participants walk back and forth across a
laboratory or in front of a camera. A frame belongs to a pass when the
pelvis moves faster than `speed_fraction` of the trial's typical speed
and the walking direction stays the same for at least `min_duration`
seconds. Treadmill trials form a single pass.

## Usage

``` r
gait_passes(x, speed_fraction = 0.3, min_duration = 0.8)
```

## Arguments

- x:

  A `gait_trial`.

- speed_fraction:

  Fraction of the 90th percentile pelvis speed below which frames are
  treated as standing or turning.

- min_duration:

  Shortest pass in seconds.

## Value

A tibble with one row per frame: `frame`, `time`, `pass` (integer, `NA`
outside passes) and `direction` (+1 or -1 along the progression axis).

## Examples

``` r
tr <- gait_simulate(n_strides = 4, passes = 2)
p <- gait_passes(tr)
table(p$pass, useNA = "ifany")
#> 
#>    1    2 <NA> 
#>  446  444  194 
```
