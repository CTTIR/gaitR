# Check a gait trial

Checks dimensions, names and units of a `gait_trial` and stops with an
informative error if the object is inconsistent.

## Usage

``` r
validate_gait_trial(x, event_bounds = c("allow", "error"))
```

## Arguments

- x:

  A `gait_trial`.

- event_bounds:

  Whether to retain annotations outside the acquired recording
  (`"allow"`, the default for readers of cropped C3D trials), or reject
  them (`"error"`). Event times must always be finite and any supplied
  frame indices must identify a nearest sample on the trial clock. At an
  exact half-frame tie, either adjacent sample is accepted.

## Value

`x`, invisibly.
