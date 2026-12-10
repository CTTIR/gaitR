# Basic properties of a gait trial

Basic properties of a gait trial

## Usage

``` r
gait_n_frames(x)

gait_time(x)

gait_point_names(x, type = NULL)
```

## Arguments

- x:

  A `gait_trial`.

- type:

  Optional point type to filter on.

## Value

`gait_n_frames()` the number of frames, `gait_time()` the time of each
frame in seconds, `gait_point_names()` the point names (optionally of
one type).

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
gait_n_frames(tr)
#> [1] 333
head(gait_point_names(tr))
#> [1] "LASI" "RASI" "LPSI" "RPSI" "LKNE" "RKNE"
```
