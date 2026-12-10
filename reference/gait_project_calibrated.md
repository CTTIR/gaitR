# Project calibrated three-dimensional coordinates into an image

Uses the distortion-free pinhole camera model. Camera coordinates are
`points %*% t(rotation) + translation`; pixels are obtained by
multiplying by `t(intrinsics)` and dividing by depth. The supplied
extrinsics map world to camera coordinates, with positive camera z in
front of the camera. Intrinsics use focal lengths in pixels and a pixel
principal point. Points and translation must have the same physical
unit. Supply undistorted image coordinates for comparisons: lens
distortion is not modelled here.

## Usage

``` r
gait_project_calibrated(
  points,
  intrinsics,
  rotation = diag(3),
  translation = c(0, 0, 0)
)
```

## Arguments

- points:

  Numeric matrix with three columns, one world point per row.

- intrinsics:

  Upper-triangular 3 by 3 camera intrinsic matrix, final row
  `c(0, 0, 1)` and positive focal lengths.

- rotation:

  Proper 3 by 3 world-to-camera rotation; identity by default.

- translation:

  World-to-camera translation, in the units of `points`.

## Value

A data frame with `x`, `y` (pixels), `depth` (input units) and `visible`
(finite positive depth). Missing/behind-camera points have missing image
coordinates. Visibility does not test occlusion or bounds.

## Details

Unlike
[`gait_to_image()`](https://cttir.github.io/gaitR/reference/gait_to_image.md),
this requires an independent camera calibration. It projects known 3D
points; it cannot recover unknown depth from one image.

## See also

<https://docs.opencv.org/4.x/d9/d0c/group__calib3d.html>

## Examples

``` r
K <- matrix(c(800, 0, 320, 0, 800, 240, 0, 0, 1), 3, byrow = TRUE)
gait_project_calibrated(rbind(c(0, 0, 2), c(1, 0, 2)), K)
#>     x   y depth visible
#> 1 320 240     2    TRUE
#> 2 720 240     2    TRUE
```
