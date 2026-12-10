# Keep a time window of a trial

Keep a time window of a trial

## Usage

``` r
gait_window(x, from = -Inf, to = Inf)
```

## Arguments

- x:

  A `gait_trial`.

- from, to:

  Start and end time in seconds (inclusive).

## Value

A shorter `gait_trial`; events outside the window are dropped and cycles
are cleared.

## Examples

``` r
tr <- gait_simulate(n_strides = 5)
gait_window(tr, 1, 2)
#> <gait_trial> lab space, 101 frames at 100 Hz (1.01 s)
#> Points: angle 6, marker 12
#> Meta: subject_id = sim01; system = gaitR simulation
```
