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
  name = paste0(joint, "_angle")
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

  Name of the new signal. The default keeps the side of the joint name
  (`LKNE_angle`, `knee_left_angle`), so that
  [`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md)
  uses the cycles of that side.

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
#>  Min.   : 1.354    Min.   :0             Min.   :0             
#>  1st Qu.:42.567    1st Qu.:0             1st Qu.:0             
#>  Median :50.102    Median :0             Median :0             
#>  Mean   :47.325    Mean   :0             Mean   :0             
#>  3rd Qu.:57.800    3rd Qu.:0             3rd Qu.:0             
#>  Max.   :68.252    Max.   :0             Max.   :0             
```
