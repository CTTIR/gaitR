# Create a gait trial

`gait_trial()` builds the central data object of gaitR from plain R
arrays. Readers such as
[`gait_read()`](https://cttir.github.io/gaitR/reference/gait_read.md)
return the same object, so data from any system can be processed with
the same functions.

## Usage

``` r
gait_trial(
  points = NULL,
  rate,
  point_type = "marker",
  point_unit = NULL,
  confidence = NULL,
  signals = NULL,
  signal_unit = "",
  analogs = NULL,
  analog_rate = NA_real_,
  analog_unit = "",
  events = NULL,
  space = c("lab", "image"),
  vertical = NA_character_,
  start_time = 0,
  meta = list(),
  source = "user"
)
```

## Arguments

- points:

  Numeric array `[frames, points, 3]` with point names as the second
  dimension names, or `NULL`.

- rate:

  Sampling rate of `points` and `signals` in Hz.

- point_type:

  Character vector, one per point: `"marker"`, `"angle"`, `"force"`,
  `"moment"`, `"power"`, `"scalar"`, `"keypoint"` or `"virtual"`.
  Recycled if of length one.

- point_unit:

  Character vector of units, one per point (recycled). Laboratory
  marker, keypoint and virtual-point coordinates supplied in metres or
  centimetres are converted to millimetres. Unknown spatial units are
  rejected. Image coordinates must use pixels (`"px"`).

- confidence:

  Optional numeric matrix `[frames, points]` with values in 0 to 1
  (keypoint confidence or visibility).

- signals:

  Optional numeric matrix `[frames, channels]` of scalar time series at
  the point rate (for example 'OpenSim' joint coordinates).

- signal_unit:

  Units of `signals` (recycled).

- analogs:

  Optional numeric matrix `[samples, channels]` (force plates, EMG)
  sampled at `analog_rate`.

- analog_rate:

  Sampling rate of `analogs` in Hz.

- analog_unit:

  Units of `analogs` (recycled).

- events:

  Optional data frame of gait events with columns `side` (`"left"`,
  `"right"` or `"none"`), `type` (for example `"foot_strike"`,
  `"foot_off"`) and `time` (seconds, on the same clock as `start_time`:
  an event at the first frame has `time = start_time`). An optional
  `frame` column contains numeric whole-number nearest-sample indices or
  `NA`.

- space:

  `"lab"` for 3D laboratory coordinates or `"image"` for 2D image
  coordinates.

- vertical:

  Name of the vertical axis (`"x"`, `"y"` or `"z"`), or `NA` to let
  processing functions infer it.

- start_time:

  Time of the first frame in seconds.

- meta:

  Named list of descriptive metadata (`subject_id`, `session`, `trial`,
  `condition`, `system`, ...). Do not store names of persons here; see
  [`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md).

- source:

  Character description of where the data came from (file path or
  `"simulation"`).

## Value

An object of class `gait_trial`.

## Details

Coordinates are stored as an array with dimensions frames x points x 3
(`x`, `y`, `z`). Lengths are kept in millimetres and angles in degrees.
For markerless keypoints in image space (`space = "image"`) the
coordinates are pixels, `z` is usually `NA`, and per-point detection
confidence can be stored in `confidence`.

Side is always anatomical: a point named `heel_left` or `LHEE` belongs
to the participant's left foot, whatever side of the image it appears
on.

## Examples

``` r
xyz <- array(rnorm(300), dim = c(100, 1, 3),
             dimnames = list(NULL, "LHEE", c("x", "y", "z")))
tr <- gait_trial(xyz, rate = 100)
tr
#> <gait_trial> lab space, 100 frames at 100 Hz (1 s)
#> Points: marker 1
```
