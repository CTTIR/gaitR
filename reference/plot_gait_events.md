# Plot trajectories with gait events

Shows the trajectory of one point component over time with the events
marked on it: filled circles at foot strike, open triangles at foot off.
Events from other sources (for example the file or force plates) are
shown as ticks in separate tracks below the trajectory, so detected and
reference events can be compared at a glance. Time outside walking
passes is shaded.

## Usage

``` r
plot_gait_events(
  x,
  points = NULL,
  component = "progression",
  relative_to_pelvis = TRUE,
  source = NULL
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

- source:

  Event source drawn on the trajectory (default: `"algorithm"` if
  present, otherwise the first source); all other sources get a track.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_detect_events(gait_simulate(n_strides = 4))
plot_gait_events(tr)
```
