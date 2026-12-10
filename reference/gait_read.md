# Read gait data from any supported format

`gait_read()` chooses a reader from the file extension (or `format`) and
returns a `gait_trial`. Additional formats can be added by other
packages with
[`gait_register_reader()`](https://cttir.github.io/gaitR/reference/gait_register_reader.md),
so vendor-specific readers can live outside gaitR.

## Usage

``` r
gait_read(path, format = NULL, ...)
```

## Arguments

- path:

  File (or folder, for 'OpenPose' output).

- format:

  Optional reader name; see
  [`gait_readers()`](https://cttir.github.io/gaitR/reference/gait_register_reader.md).

- ...:

  Passed to the reader.

## Value

A `gait_trial`.

## Examples

``` r
f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
gait_read(f)
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: angle 6, marker 12
#> Events: left foot_off 4, left foot_strike 4, right foot_off 4, right foot_strike 4
#> Meta: system = gaitR 0.1.0
gait_readers()
#> # A tibble: 7 × 3
#>   name            extensions         description                                
#>   <chr>           <chr>              <chr>                                      
#> 1 c3d             "c3d"              C3D motion capture file (pure R reader)    
#> 2 vicon_csv       "csv"              Vicon Nexus CSV export                     
#> 3 trc             "trc"              OpenSim/OpenCap marker file                
#> 4 mot             "mot, sto"         OpenSim motion/storage file                
#> 5 bids_motion     ""                 One Motion-BIDS tracking system with expli…
#> 6 insole_gaitrite ""                 One raw-signal foot recording from Insole-…
#> 7 keypoints       "json, csv, <dir>" Pose estimation keypoints (MediaPipe, Open…
```
