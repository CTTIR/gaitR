# Write a gait trial to a C3D file

Writes points, analog channels and events to an Intel floating point C3D
file that common software (for example 'Vicon Nexus', 'Mokka', 'ezc3d',
'c3dr') can open. Person metadata is omitted; marker and analog channel
labels are retained and should be reviewed before sharing. Marker
coordinates in metres or centimetres are converted to millimetres; lists
of more than 255 labels, channels or events continue in `LABELS2`,
`LABELS3`, ... as usual in C3D. With analog channels, `analog_rate` must
be a positive integer multiple of the point rate (allowing
floating-point roundoff). Unsupported rate ratios are rejected; the
writer does not resample either stream.

## Usage

``` r
gait_write_c3d(x, path)
```

## Arguments

- x:

  A `gait_trial` in `"lab"` space.

- path:

  Output file path.

## Value

`path`, invisibly.

## Examples

``` r
tr <- gait_simulate(n_strides = 3)
f <- tempfile(fileext = ".c3d")
gait_write_c3d(tr, f)
gait_read_c3d(f)
#> <gait_trial> lab space, 333 frames at 100 Hz (3.33 s)
#> Points: angle 6, marker 12
#> Meta: system = gaitR 0.1.0.9000
```
