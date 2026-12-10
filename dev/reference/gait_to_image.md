# Project a 3D trial into a video image

Creates keypoints in image space from 3D marker trajectories by an
orthographic projection, as a simple stand-in for a video recording. The
result has the keypoint names of
[`gait_skeleton()`](https://cttir.github.io/gaitR/dev/reference/gait_skeleton.md)
for the projected markers (`hip_*`, `knee_*`, `ankle_*`, `heel_*`,
`foot_index_*`), so it can be processed like pose estimation output.
This is meant for testing and teaching; it ignores perspective and
occlusion.

## Usage

``` r
gait_to_image(
  x,
  view = c("sagittal", "frontal"),
  px_per_mm = 0.3,
  image_size = c(1920, 1080),
  rate = 30,
  noise = 0
)
```

## Arguments

- x:

  A `gait_trial` in `"lab"` space.

- view:

  `"sagittal"` (camera looks across the walking direction) or
  `"frontal"` (camera looks along the walking direction; image x is
  mediolateral).

- px_per_mm:

  Image scale.

- image_size:

  Image width and height in pixels.

- rate:

  Video frame rate; the trajectories are resampled to it.

- noise:

  Standard deviation of keypoint noise in pixels.

## Value

A `gait_trial` in `"image"` space.

## Examples

``` r
tr <- gait_simulate(n_strides = 4)
kp <- gait_to_image(tr, view = "sagittal", rate = 30)
kp
#> <gait_trial> image space, 133 frames at 30 Hz (4.43 s)
#> Points: keypoint 10
#> Meta: system = projection sagittal; image_size = 1920 1080; view = sagittal
```
