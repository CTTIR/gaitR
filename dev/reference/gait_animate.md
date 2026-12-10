# Animate a trial

Writes an animated GIF of the three-dimensional skeleton
([`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md))
next to joint angle curves and the vertical ground reaction force, with
a cursor that follows the animation. Needs the suggested packages
'gifski' and 'patchwork'.

## Usage

``` r
gait_animate(
  x,
  file,
  from = NULL,
  to = NULL,
  fps = 20,
  speed = 0.5,
  variables = c("LKneeAngles", "RKneeAngles"),
  width = 960,
  height = 480,
  ...
)
```

## Arguments

- x:

  A `gait_trial` in `"lab"` space.

- file:

  Output file (`.gif`).

- from, to:

  Time window in seconds (default: the whole trial).

- fps:

  Frames per second of the animation.

- speed:

  Playback speed relative to real time.

- variables:

  Two angle variables for the curve panel (left and right); `NULL` to
  show only the skeleton.

- width, height:

  Size in pixels.

- ...:

  Passed to
  [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md).

## Value

`file`, invisibly.

## Examples

``` r
# \donttest{
if (requireNamespace("gifski", quietly = TRUE) &&
    requireNamespace("patchwork", quietly = TRUE)) {
  f <- tempfile(fileext = ".gif")
  gait_animate(gait_simulate(n_strides = 2), f, fps = 10)
}
# }
```
