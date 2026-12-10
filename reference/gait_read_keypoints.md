# Read pose estimation keypoints

Reads keypoints exported by pose estimation tools:

## Usage

``` r
gait_read_keypoints(
  path,
  rate,
  skeleton = c("mediapipe33", "body25", "coco17", "halpe26"),
  image_size = NULL,
  mirror = FALSE,
  min_confidence = NULL
)
```

## Arguments

- path:

  File or folder.

- rate:

  Video frame rate in Hz.

- skeleton:

  Skeleton for index-based formats; see
  [`gait_skeleton()`](https://cttir.github.io/gaitR/reference/gait_skeleton.md).

- image_size:

  Optional `c(width, height)` to convert normalised coordinates (as
  written by 'MediaPipe') to pixels.

- mirror:

  Swap sides for mirrored videos; requires `image_size`.

- min_confidence:

  Optional threshold below which samples are set to missing; see
  [`gait_keypoints_from_table()`](https://cttir.github.io/gaitR/reference/gait_keypoints_from_table.md).

## Value

A `gait_trial` in `"image"` space.

## Details

- a JSON file with one entry per frame, each holding a list of landmarks
  with `x`, `y`, optional `z` and `visibility`/`score` (the usual way to
  dump 'MediaPipe' Pose results; set `skeleton = "mediapipe33"`);

- a folder of 'OpenPose' JSON files (one per frame,
  `pose_keypoints_2d`);

- a CSV file in long format (`frame`, `landmark`, `x`, `y`, ...) or wide
  format (`frame`, `<landmark>_x`, `<landmark>_y`, ...).

If several persons are detected in a frame, the one with the highest
mean finite confidence is kept (first in a tie or when none are
available). Selection is independent in every frame; it does not track
person identity. Empty frames remain missing samples, including at the
recording boundaries.

## Examples

``` r
f <- system.file("extdata", "walk_sim_keypoints.csv", package = "gaitR")
gait_read_keypoints(f, rate = 30)
#> <gait_trial> image space, 136 frames at 30 Hz (4.53 s)
#> Points: keypoint 10
#> Meta: system = pose estimation keypoints
```
