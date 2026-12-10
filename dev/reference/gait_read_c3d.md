# Read a C3D file

Reads 3D point trajectories (markers and model outputs such as joint
angles), analog channels (force plates, EMG) and events from a C3D file.
The default engine is written in pure R and supports Intel, DEC and MIPS
byte orders, integer and floating point storage, files with more than
65535 frames, point residuals (invalid samples become `NA`) and more
than 255 points or channels.

## Usage

``` r
gait_read_c3d(
  path,
  engine = c("r", "c3dr", "ezc3d"),
  identifiers = c("drop", "keep"),
  zero_as_missing = TRUE,
  keep_parameters = TRUE
)
```

## Arguments

- path:

  Path to a `.c3d` file.

- engine:

  `"r"` (default, pure R), `"c3dr"` (the 'c3dr' package) or `"ezc3d"`
  (the 'ezc3d' Python package through 'reticulate').

- identifiers:

  `"drop"` (default) removes person names from labels and parameters;
  `"keep"` retains them.

- zero_as_missing:

  Treat points that are exactly `(0, 0, 0)` as missing. Some writers
  mark gaps this way instead of using a negative residual.

- keep_parameters:

  Keep the full parameter section in `x$provenance$c3d_parameters`.

## Value

A `gait_trial` in `"lab"` space.

## Details

Labels written with a subject prefix (for example `"Name:LASI"`) are
returned without the prefix. Person names in the `SUBJECTS` group and in
label prefixes are dropped unless `identifiers = "keep"`, because C3D
files from clinical labs often contain the participant's name.

Point types are taken from the `POINT:ANGLES`, `FORCES`, `MOMENTS`,
`POWERS` and `SCALARS` parameters (written by 'Vicon Nexus' for model
outputs); all other points are markers.

## References

Motion Lab Systems (2008). The C3D File Format: User Guide.

## Examples

``` r
f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
tr <- gait_read_c3d(f)
tr
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: angle 6, marker 12
#> Events: left foot_off 4, left foot_strike 4, right foot_off 4, right foot_strike 4
#> Meta: system = gaitR 0.1.0
```
