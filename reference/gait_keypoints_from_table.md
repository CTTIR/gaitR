# Build a keypoint trial from a table

Converts a long table of keypoints (one row per frame and landmark) into
a `gait_trial` in image space. This is the general entry point for
output of any pose estimation tool: export it as CSV, read it and pass
it here.

## Usage

``` r
gait_keypoints_from_table(
  data,
  rate,
  image_size = NULL,
  mirror = FALSE,
  min_confidence = NULL,
  meta = list(),
  source = "table"
)
```

## Arguments

- data:

  Data frame with columns `frame` (integer, counted from 0 or 1),
  `landmark`, `x`, `y` and optionally `z` and `confidence`.

- rate:

  Video frame rate in Hz.

- image_size:

  Optional `c(width, height)` in pixels. If given and the coordinates
  are normalised (nearly all within 0 to 1; pose estimators place
  occluded landmarks slightly outside), they are converted to pixels.

- mirror:

  Set to `TRUE` for mirrored (selfie) videos: left and right labels are
  swapped and x is flipped about the supplied image width. Requires
  `image_size`; a landmark maximum is not an image boundary.

- min_confidence:

  Optional threshold: samples with a lower confidence are set to
  missing, so that gap filling and filtering bridge them.

- meta, source:

  See
  [`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md).

## Value

A `gait_trial` in `"image"` space with `"keypoint"` points.

## Examples

``` r
df <- data.frame(frame = rep(1:3, each = 2), landmark = rep(c("hip_left", "hip_right"), 3),
                 x = c(100, 140, 101, 141, 102, 142), y = 500, confidence = 0.9)
gait_keypoints_from_table(df, rate = 30)
#> <gait_trial> image space, 3 frames at 30 Hz (0.1 s)
#> Points: keypoint 2
```
