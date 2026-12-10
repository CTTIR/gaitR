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
  method = c("velocity", "zeni", "oconnor", "frontal"),
  sides = c("left", "right"),
  markers = NULL,
  min_stride_time = 0.7,
  replace = FALSE,
  threshold = 0.35,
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

- threshold:

  For `method = "velocity"`: heel speed at foot strike as a fraction of
  the walking speed (values below 5), or as an absolute speed in mm/s
  (values of 5 and above).

- ...:

  Passed to
  [`gait_passes()`](https://cttir.github.io/gaitR/reference/gait_passes.md).

## Value

The `gait_trial` with events (`source = "algorithm"`).

## Details

Methods:

- `"velocity"` (default): foot strike is the first frame in which the
  sagittal speed of the heel falls below `threshold` times the walking
  speed (after Ghoussayni et al. 2004), searched around the Zeni
  estimate; sub-frame refinement requires adjacent finite heel
  observations that bracket the threshold. A search window already below
  threshold uses its first observed qualifying sample. Foot off follows
  Zeni. On a treadmill (see
  [`gait_axes()`](https://cttir.github.io/gaitR/reference/gait_axes.md))
  the heel does not come to rest in the laboratory; the method then
  works on the trial with the belt movement added back
  ([`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/reference/gait_treadmill_to_overground.md)),
  with a message. On 50 adults walking overground at five speeds
  (Schreiber and Moissenet 2019; threshold chosen on 25, tested on the
  other 25) foot strike had a bias of +4 ms and a mean absolute error of
  10 ms at self-selected speed, against -37 ms and 37 ms for Zeni. See
  `validation/README.md` in the source repository.

- `"zeni"` (Zeni et al. 2008): foot strike at the most anterior position
  of the heel relative to the pelvis, foot off at the most posterior
  position of the toe, along the walking direction. Works for 3D data,
  treadmill walking and sagittal-view video. Detects foot strike
  systematically early in overground walking (about 30 to 40 ms at
  normal speed, more when walking slowly).

- `"oconnor"` (foot velocity algorithm, O'Connor et al. 2007): foot
  strike at the trough of the vertical velocity of the foot centre
  (midpoint of heel and toe) before it comes to rest, foot off at the
  peak vertical velocity. Needs 3D data or sagittal video.

- `"frontal"`: for frontal-view video, where the walking direction
  points into the camera. Foot strike is the end of the downward
  movement of the heel in the image, foot off the start of the upward
  movement of the toe. Experimental; validate against a reference system
  before use.

All methods lose accuracy at very slow walking (below about 0.4 m/s).

Events detected by an earlier call (with any method) are replaced, so
the algorithm events of a trial always come from one method; to compare
methods, run them on copies of the trial. Events read from the file and
derived from force plates are kept unless `replace = TRUE`.

## References

Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
determining gait events during treadmill and overground walking using
kinematic data. *Gait & Posture* 27(4):710-714.
[doi:10.1016/j.gaitpost.2007.07.007](https://doi.org/10.1016/j.gaitpost.2007.07.007)

Ghoussayni S, Stevens C, Durham S, Ewins D (2004). Assessment and
validation of a simple automated method for the detection of gait events
and intervals. *Gait & Posture* 20(3):266-272.
[doi:10.1016/j.gaitpost.2003.10.001](https://doi.org/10.1016/j.gaitpost.2003.10.001)

Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at
different walking speeds established on injury-free adult participants.
*Scientific Data* 6:111.
[doi:10.1038/s41597-019-0124-4](https://doi.org/10.1038/s41597-019-0124-4)

O'Connor CM, Thorpe SK, O'Malley MJ, Vaughan CL (2007). Automatic
detection of gait events using kinematic data. *Gait & Posture*
25(3):469-474.
[doi:10.1016/j.gaitpost.2006.05.016](https://doi.org/10.1016/j.gaitpost.2006.05.016)

## Examples

``` r
tr <- gait_simulate(n_strides = 5)
tr <- gait_detect_events(tr)
tr$events
#> # A tibble: 19 × 6
#>    side  type         time frame source    method  
#>    <chr> <chr>       <dbl> <int> <chr>     <chr>   
#>  1 right foot_off    0.116    13 algorithm velocity
#>  2 right foot_strike 0.557    57 algorithm velocity
#>  3 left  foot_off    0.662    67 algorithm velocity
#>  4 left  foot_strike 1.10    111 algorithm velocity
#>  5 right foot_off    1.21    122 algorithm velocity
#>  6 right foot_strike 1.65    166 algorithm velocity
#>  7 left  foot_off    1.75    176 algorithm velocity
#>  8 left  foot_strike 2.19    220 algorithm velocity
#>  9 right foot_off    2.30    231 algorithm velocity
#> 10 right foot_strike 2.74    275 algorithm velocity
#> 11 left  foot_off    2.84    285 algorithm velocity
#> 12 left  foot_strike 3.28    329 algorithm velocity
#> 13 right foot_off    3.39    340 algorithm velocity
#> 14 right foot_strike 3.83    384 algorithm velocity
#> 15 left  foot_off    3.93    394 algorithm velocity
#> 16 left  foot_strike 4.38    439 algorithm velocity
#> 17 right foot_off    4.48    449 algorithm velocity
#> 18 right foot_strike 4.92    493 algorithm velocity
#> 19 left  foot_off    5.03    504 algorithm velocity
```
