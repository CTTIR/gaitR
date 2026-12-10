# Three-dimensional skeleton of a trial

Draws the reconstructed body at one or more instants in a perspective
view: segments between markers (or joint centres, when the trial has
them), the floor with force plates, shadows, the recent path of the feet
and the ground reaction force vectors from the centre of pressure. With
several instants the poses are drawn as a stroboscopic sequence, fading
from light (earliest) to full colour (latest).

## Usage

``` r
plot_skeleton_3d(
  x,
  time = NULL,
  azimuth = -30,
  elevation = 12,
  distance = 4000,
  follow = NULL,
  floor = TRUE,
  forces = TRUE,
  force_scale = 0.8,
  trail = 0.6,
  shadow = TRUE,
  extent = 1800,
  limits = NULL
)
```

## Arguments

- x:

  A `gait_trial` in `"lab"` space.

- time:

  Time or times in seconds. Defaults to the middle of the trial.

- azimuth:

  Horizontal camera angle in degrees: 0 looks at the right side of the
  person, 90 from the front, -90 from behind.

- elevation:

  Vertical camera angle in degrees above the floor.

- distance:

  Camera distance from the centre of the scene in mm; smaller values
  give a stronger perspective.

- follow:

  Centre the scene on the person at each instant (`TRUE`) or on the
  whole sequence (`FALSE`). Defaults to `TRUE` for one instant.

- floor:

  Draw the floor grid and force plates.

- forces:

  Draw ground reaction force vectors (C3D trials with type 2 force
  plates).

- force_scale:

  Length of the force vectors in mm per newton.

- trail:

  Length in seconds of the foot paths drawn on the floor (0 for none).

- shadow:

  Draw the shadow of the skeleton on the floor.

- extent:

  Length of the walkway drawn before and after the centre, in mm.

- limits:

  Optional fixed plot limits, a list with `x` and `y` (screen units); by
  default the view is fitted to the person. Used by
  [`gait_animate()`](https://cttir.github.io/gaitR/reference/gait_animate.md)
  to keep the frame steady.

## Value

A 'ggplot2' object.

## Details

The skeleton is built from the point names: 'Plug-in Gait' markers (full
body or lower body), joint centres named `LHJC`, `LKJC`, `LAJC`, `LSJC`,
`LEJC`, `LWJC` (and right side), and pose estimation keypoints
(`hip_left`, `knee_left`, ...). Missing points are skipped. Documented
Kuopio rigid marker clusters are shown as connections between their
measured points, without estimating anatomical hip or joint centres. A
complete `Pelvis1`–`Pelvis4` cluster can centre the scene and determine
progression; that centroid is a tracking proxy, not an anatomical
landmark.

## See also

[`plot_stick()`](https://cttir.github.io/gaitR/reference/plot_stick.md)
for two-dimensional stick figures,
[`gait_animate()`](https://cttir.github.io/gaitR/reference/gait_animate.md).

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
plot_skeleton_3d(tr, time = 1.2)

plot_skeleton_3d(tr, time = seq(1, 2, by = 0.1), azimuth = -20)
```
