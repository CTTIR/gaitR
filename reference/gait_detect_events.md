# Detect gait events from kinematics

Detects foot strike (initial contact) and foot off (toe off) for each
side from marker or keypoint trajectories. Detection is restricted to
walking passes (see
[`gait_passes()`](https://cttir.github.io/gaitR/reference/gait_passes.md)),
so standing and turning do not create false events.

## Usage

``` r
gait_detect_events(
  x,
  method = c("zeni", "oconnor", "frontal"),
  sides = c("left", "right"),
  markers = NULL,
  min_stride_time = 0.7,
  replace = FALSE,
  ...
)
```

## Arguments

- x:

  A `gait_trial`.

- method:

  Detection method.

- sides:

  Sides to process.

- markers:

  Optional named list overriding the automatic choice of points, with
  elements `heel_left`, `heel_right`, `toe_left`, `toe_right`.

- min_stride_time:

  Shortest plausible stride in seconds; events of the same type on the
  same side are at least 0.5 times this far apart.

- replace:

  Remove all existing events (including those from the file) first.

- ...:

  Passed to
  [`gait_passes()`](https://cttir.github.io/gaitR/reference/gait_passes.md).

## Value

The `gait_trial` with events (`source = "algorithm"`).

## Details

Methods:

- `"zeni"` (default; Zeni et al. 2008): foot strike at the most anterior
  position of the heel relative to the pelvis, foot off at the most
  posterior position of the toe, along the walking direction. Works for
  3D data, treadmill walking and sagittal-view video.

- `"oconnor"` (foot velocity algorithm, O'Connor et al. 2007): foot
  strike at the trough of the vertical velocity of the foot centre
  (midpoint of heel and toe) before it comes to rest, foot off at the
  peak vertical velocity. Needs 3D data or sagittal video.

- `"frontal"`: for frontal-view video, where the walking direction
  points into the camera. Foot strike is the end of the downward
  movement of the heel in the image, foot off the start of the upward
  movement of the toe. Experimental; validate against a reference system
  before use.

Events detected by an earlier call with the same method are replaced;
events read from the file are kept unless `replace = TRUE`.

## References

Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
determining gait events during treadmill and overground walking using
kinematic data. *Gait & Posture* 27(4):710-714.
[doi:10.1016/j.gaitpost.2007.07.007](https://doi.org/10.1016/j.gaitpost.2007.07.007)

O'Connor CM, Thorpe SK, O'Malley MJ, Vaughan CL (2007). Automatic
detection of gait events using kinematic data. *Gait & Posture*
25(3):469-474.
[doi:10.1016/j.gaitpost.2006.05.016](https://doi.org/10.1016/j.gaitpost.2006.05.016)

## Examples

``` r
tr <- gait_simulate(n_strides = 5)
tr <- gait_detect_events(tr)
tr$events
#> # A tibble: 18 × 6
#>    side  type         time frame source    method
#>    <chr> <chr>       <dbl> <int> <chr>     <chr> 
#>  1 right foot_strike 0.538    55 algorithm zeni  
#>  2 left  foot_off    0.662    67 algorithm zeni  
#>  3 left  foot_strike 1.08    109 algorithm zeni  
#>  4 right foot_off    1.21    122 algorithm zeni  
#>  5 right foot_strike 1.63    164 algorithm zeni  
#>  6 left  foot_off    1.75    176 algorithm zeni  
#>  7 left  foot_strike 2.17    218 algorithm zeni  
#>  8 right foot_off    2.30    231 algorithm zeni  
#>  9 right foot_strike 2.72    273 algorithm zeni  
#> 10 left  foot_off    2.84    285 algorithm zeni  
#> 11 left  foot_strike 3.27    328 algorithm zeni  
#> 12 right foot_off    3.39    340 algorithm zeni  
#> 13 right foot_strike 3.81    382 algorithm zeni  
#> 14 left  foot_off    3.93    394 algorithm zeni  
#> 15 left  foot_strike 4.36    437 algorithm zeni  
#> 16 right foot_off    4.48    449 algorithm zeni  
#> 17 right foot_strike 4.90    491 algorithm zeni  
#> 18 left  foot_off    5.03    504 algorithm zeni  
```
