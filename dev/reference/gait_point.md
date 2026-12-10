# Extract point trajectories

`gait_point()` returns the trajectory of one point as a matrix with
columns `x`, `y`, `z`. `gait_points_long()` returns all (or selected)
points as a long tibble, convenient for plotting and summaries.

## Usage

``` r
gait_point(x, name)

gait_points_long(x, names = NULL)
```

## Arguments

- x:

  A `gait_trial`.

- name:

  Point name. Matching is exact first, then case-insensitive.

- names:

  Point names to include; all points if `NULL`.

## Value

A numeric matrix `[frames, 3]`.

`gait_points_long()`: tibble with columns `frame`, `time`, `point`,
`type`, `x`, `y`, `z` (and `confidence` if present).

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
head(gait_point(tr, "LHEE"))
#>         x  y  z
#> [1,] -220 60 30
#> [2,] -220 60 30
#> [3,] -220 60 30
#> [4,] -220 60 30
#> [5,] -220 60 30
#> [6,] -220 60 30
```
