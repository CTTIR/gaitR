# Plot trajectories with gait events

Shows the trajectory of one point component over time with vertical
lines at detected or recorded events, and shading outside walking
passes. Use it to check event detection.

## Usage

``` r
plot_gait_events(
  x,
  points = NULL,
  component = "progression",
  relative_to_pelvis = TRUE
)
```

## Arguments

- x:

  A `gait_trial`.

- points:

  Point names (default: left and right heel).

- component:

  `"x"`, `"y"`, `"z"`, or `"progression"`/`"vertical"` for the detected
  axes.

- relative_to_pelvis:

  Subtract the pelvis centre (as used by the Zeni method).

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_detect_events(gait_simulate(n_strides = 4))
plot_gait_events(tr)
```
