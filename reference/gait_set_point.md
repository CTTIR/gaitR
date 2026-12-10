# Add or replace points in a trial

Add or replace points in a trial

## Usage

``` r
gait_set_point(x, name, value, type = "virtual", unit = NULL)
```

## Arguments

- x:

  A `gait_trial`.

- name:

  Name of the new point.

- value:

  Numeric matrix `[frames, 3]`.

- type:

  Point type (see
  [`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md)).

- unit:

  Unit of the point. Spatial units follow
  [`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md);
  laboratory coordinates in metres or centimetres are converted to
  millimetres.

## Value

The modified `gait_trial`.

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
mid <- (gait_point(tr, "LASI") + gait_point(tr, "RASI")) / 2
tr <- gait_set_point(tr, "ASIS_mid", mid, type = "virtual")
```
