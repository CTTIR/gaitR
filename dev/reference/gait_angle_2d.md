# Projected joint angles and foot progression

`gait_angle_2d()` computes the angle at a joint from three points
projected onto the sagittal or frontal plane (or directly in image
coordinates). It is the usual way to obtain knee flexion or the frontal
plane projection angle (FPPA) from video keypoints, and a transparent
cross-check for 3D model outputs. The result is added as a signal.

## Usage

``` r
gait_angle_2d(
  x,
  proximal,
  joint,
  distal,
  plane = c("sagittal", "frontal", "image"),
  name = paste0("angle_", joint)
)

gait_foot_progression(x, sides = c("left", "right"))
```

## Arguments

- x:

  A `gait_trial`.

- proximal, joint, distal:

  Point names (for example hip, knee, ankle).

- plane:

  `"sagittal"`, `"frontal"` or `"image"`.

- name:

  Name of the new signal.

- sides:

  Sides to compute.

## Value

The `gait_trial` with a new signal (degrees). `gait_angle_2d()` returns
180 degrees minus the inner angle, so a straight limb is 0.

## Details

`gait_foot_progression()` computes the foot progression angle: the angle
between the heel-to-toe vector and the walking direction in the
horizontal plane, positive for out-toeing (external rotation).

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
tr <- gait_angle_2d(tr, "LASI", "LKNE", "LANK", name = "knee_flexion_left")
tr <- gait_foot_progression(tr)
summary(tr$signals)
#>  knee_flexion_left foot_progression_left foot_progression_right
#>  Min.   : 6.788    Min.   :0             Min.   :0             
#>  1st Qu.: 9.291    1st Qu.:0             1st Qu.:0             
#>  Median :10.564    Median :0             Median :0             
#>  Mean   :10.014    Mean   :0             Mean   :0             
#>  3rd Qu.:10.815    3rd Qu.:0             3rd Qu.:0             
#>  Max.   :11.753    Max.   :0             Max.   :0             
```
