# Animate a trial

Writes an animated GIF of the three-dimensional skeleton
([`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md)),
from one or several synchronised camera views, with joint angle curves
and the vertical ground reaction force and a cursor that follows the
animation. Needs the suggested packages 'gifski' and 'patchwork'.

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
  views = NULL,
  width = NULL,
  height = NULL,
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

- views:

  Camera views: `NULL` for one oblique view, `"standard"` for three
  synchronised views side by side (oblique, side, front), or a named
  list of `c(azimuth, elevation)` pairs in degrees (see
  [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md));
  the names become the panel titles.

- width, height:

  Size in pixels; by default 960 x 480 for one view and 300 pixels per
  view for several.

- ...:

  Passed to
  [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md)
  (not `azimuth` or `elevation`, which come from `views`).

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
