# Plot a stick figure

Draws the points of one or more frames, connected by segments, in the
sagittal (progression/vertical) or frontal (mediolateral/vertical)
plane, or in image coordinates for keypoint trials. Several frames are
drawn as a stroboscopic sequence that fades from early (light) to late
(dark); with `cycle` the frames are spread evenly over one gait cycle.

## Usage

``` r
plot_stick(
  x,
  time = x$start_time,
  plane = c("sagittal", "frontal"),
  cycle = NULL,
  n = 9L
)
```

## Arguments

- x:

  A `gait_trial`.

- time:

  Time(s) of the frame(s) in seconds (nearest frame is used).

- plane:

  `"sagittal"` or `"frontal"` (ignored for image space).

- cycle:

  Optional row number of `x$cycles` (after
  [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)):
  draw `n` frames spread over that cycle instead of `time`.

- n:

  Number of frames for `cycle`.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
plot_stick(tr, time = c(0.2, 0.5, 0.8))

tr <- gait_cycles(gait_detect_events(tr))
plot_stick(tr, cycle = 1)
```
