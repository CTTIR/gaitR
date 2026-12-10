# Register a reader for an additional format

Register a reader for an additional format

## Usage

``` r
gait_register_reader(name, fun, extensions, description = "")

gait_readers()
```

## Arguments

- name:

  Reader name.

- fun:

  Function taking a path (and further arguments) and returning a
  `gait_trial`.

- extensions:

  File extensions (lower case, without dot) that select the reader in
  [`gait_read()`](https://cttir.github.io/gaitR/reference/gait_read.md);
  use `"<dir>"` for folders.

- description:

  Short description.

## Value

The registry (invisibly).

## Examples

``` r
gait_register_reader("my_csv", function(path, ...) gait_simulate(n_strides = 2),
                     extensions = "mycsv", description = "Example")
gait_readers()
#> # A tibble: 8 × 3
#>   name            extensions         description                                
#>   <chr>           <chr>              <chr>                                      
#> 1 c3d             "c3d"              C3D motion capture file (pure R reader)    
#> 2 vicon_csv       "csv"              Vicon Nexus CSV export                     
#> 3 trc             "trc"              OpenSim/OpenCap marker file                
#> 4 mot             "mot, sto"         OpenSim motion/storage file                
#> 5 bids_motion     ""                 One Motion-BIDS tracking system with expli…
#> 6 insole_gaitrite ""                 One raw-signal foot recording from Insole-…
#> 7 keypoints       "json, csv, <dir>" Pose estimation keypoints (MediaPipe, Open…
#> 8 my_csv          "mycsv"            Example                                    
```
