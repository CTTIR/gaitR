# Read a 'Vicon Nexus' CSV export

Reads the sections of a 'Vicon Nexus' ASCII export ("Trajectories",
"Model Outputs", "Devices", "Joints", "Segments"). Trajectories and
model outputs with X/Y/Z columns become points; device channels become
analogs. Subject prefixes of labels (`"Name:LASI"`) are removed.

## Usage

``` r
gait_read_vicon_csv(path)
```

## Arguments

- path:

  Path to the `.csv` file.

## Value

A `gait_trial` in `"lab"` space.

## Examples

``` r
f <- system.file("extdata", "walk_sim_nexus.csv", package = "gaitR")
gait_read_vicon_csv(f)
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: angle 6, marker 12
#> Events: left foot_off 4, left foot_strike 4, right foot_off 4, right foot_strike 4
#> Meta: system = Vicon Nexus (CSV export)
```
