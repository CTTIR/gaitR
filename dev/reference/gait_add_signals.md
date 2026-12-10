# Add scalar signals to a trial

Adds scalar time series (for example joint angles from 'OpenSim' inverse
kinematics) to a trial with the same frame rate, aligned by time.

## Usage

``` r
gait_add_signals(x, signals, unit = "")
```

## Arguments

- x:

  A `gait_trial`.

- signals:

  A `gait_trial` holding signals (for example from
  [`gait_read_mot()`](https://cttir.github.io/gaitR/dev/reference/gait_read_trc.md)),
  or a numeric matrix with one row per frame of `x`.

- unit:

  Units when `signals` is a matrix.

## Value

The modified `gait_trial`.
