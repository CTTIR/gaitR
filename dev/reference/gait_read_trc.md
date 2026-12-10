# Read 'OpenSim' and 'OpenCap' files

`gait_read_trc()` reads marker trajectories from a TRC file (units are
converted to millimetres). `gait_read_mot()` reads an 'OpenSim' motion
or storage file (`.mot`, `.sto`), for example inverse kinematics
results, as scalar signals; rotational coordinates are returned in
degrees.

## Usage

``` r
gait_read_trc(path)

gait_read_mot(path)
```

## Arguments

- path:

  File path.

## Value

A `gait_trial`.

## Details

'OpenCap' sessions contain both file types (`MarkerData/*.trc` and
`OpenSimData/Kinematics/*.mot`); read them separately and combine with
[`gait_add_signals()`](https://cttir.github.io/gaitR/dev/reference/gait_add_signals.md).

## Examples

``` r
f <- system.file("extdata", "walk_sim.trc", package = "gaitR")
gait_read_trc(f)
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: marker 12
#> Meta: system = OpenSim TRC
```
