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
  [`gait_read()`](https://cttir.github.io/gaitR/dev/reference/gait_read.md);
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
#> # A tibble: 6 × 3
#>   name      extensions       description                                        
#>   <chr>     <chr>            <chr>                                              
#> 1 c3d       c3d              C3D motion capture file (pure R reader)            
#> 2 vicon_csv csv              Vicon Nexus CSV export                             
#> 3 trc       trc              OpenSim/OpenCap marker file                        
#> 4 mot       mot, sto         OpenSim motion/storage file                        
#> 5 keypoints json, csv, <dir> Pose estimation keypoints (MediaPipe, OpenPose, ta…
#> 6 my_csv    mycsv            Example                                            
```
