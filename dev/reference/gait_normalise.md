# Time-normalise variables over gait cycles

Resamples variables to `n` points from 0 to 100 % of each valid gait
cycle. Points with a side prefix or suffix (`LHipAngles`,
`hip_flexion_r`, `knee_left`) are normalised over cycles of their own
side; other variables over the cycles of both sides.

## Usage

``` r
gait_normalise(
  x,
  variables = NULL,
  n = 101L,
  include_invalid = FALSE,
  max_gap = 5L
)
```

## Arguments

- x:

  A `gait_trial` with cycles (see
  [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)).

- variables:

  Names of points or signals. By default all points of type angle,
  moment, power and force, and all signals.

- n:

  Number of samples per cycle (101 gives 1 % steps).

- include_invalid:

  Also normalise cycles flagged as invalid.

- max_gap:

  Longest run of missing frames inside a cycle that is still bridged by
  interpolation. Curves with a longer gap, with missing data at the
  start or end of the cycle, or with less than 90 % of samples are
  returned as `NA` (fill short gaps first with
  [`gait_fill_gaps()`](https://cttir.github.io/gaitR/dev/reference/gait_fill_gaps.md)).

## Value

A tibble with columns `variable`, `component` (`x`, `y`, `z` or `value`
for signals), `side`, `cycle`, `percent` and `value`.

## Examples

``` r
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 5)))
nd <- gait_normalise(tr)
head(nd)
#> # A tibble: 6 × 6
#>   variable   component side  cycle percent value
#>   <chr>      <chr>     <chr> <int>   <dbl> <dbl>
#> 1 LHipAngles x         left      1       0  34.5
#> 2 LHipAngles x         left      1       1  34.8
#> 3 LHipAngles x         left      1       2  35.1
#> 4 LHipAngles x         left      1       3  35.2
#> 5 LHipAngles x         left      1       4  35.3
#> 6 LHipAngles x         left      1       5  35.2
```
