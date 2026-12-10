# Plot a stick figure

Draws the points of one frame, connected by segments, in the sagittal
(progression/vertical) or frontal (mediolateral/vertical) plane, or in
image coordinates for keypoint trials.

## Usage

``` r
plot_stick(x, time = x$start_time, plane = c("sagittal", "frontal"))
```

## Arguments

- x:

  A `gait_trial`.

- time:

  Time of the frame in seconds (nearest frame is used); several times
  give overlaid figures.

- plane:

  `"sagittal"` or `"frontal"` (ignored for image space).

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
plot_stick(tr, time = c(0.2, 0.5, 0.8))
```
