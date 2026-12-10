# Working with Python tools

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

gaitR is written in pure R, but many gait tools are written in Python:
pose estimation (‘MediaPipe’, ‘OpenPose’ wrappers), ‘OpenSim’ scripting
and the C3D library ‘ezc3d’. gaitR exchanges data with them through
**reticulate**.

``` r

library(gaitR)
```

## Data layout

[`gait_to_python()`](https://cttir.github.io/gaitR/dev/reference/gait_to_python.md)
converts a trial to a dictionary with `points` (frames x points x 3),
`names`, `rate`, `space`, `start_time`, `events` and optional
`confidence` and `signals`. The same layout as an R list works without
Python:

``` r

trial <- gait_detect_events(gait_simulate(n_strides = 3))
d <- gait_to_python(trial, convert = TRUE)
str(d, max.level = 1)
#> List of 10
#>  $ points    : num [1:333, 1:18, 1:3] -535 -522 -509 -496 -483 ...
#>  $ names     : chr [1:18] "LASI" "RASI" "LPSI" "RPSI" ...
#>  $ types     : chr [1:18] "marker" "marker" "marker" "marker" ...
#>  $ units     : chr [1:18] "mm" "mm" "mm" "mm" ...
#>  $ rate      : num 100
#>  $ start_time: num 0
#>  $ space     : chr "lab"
#>  $ vertical  : chr "z"
#>  $ meta      :List of 5
#>  $ events    :List of 5
back <- gait_from_python(d)
all.equal(unname(back$points), unname(trial$points))
#> [1] TRUE
```

## From R to Python and back

``` r

library(reticulate)
np <- import("numpy")

py_trial <- gait_to_python(trial)          # Python dictionary of NumPy arrays
py_run_string("
import numpy as np
def heel_height(d):
    i = list(d['names']).index('LHEE')
    return np.asarray(d['points'])[:, i, 2]
")
height <- py$heel_height(py_trial)
```

Results computed in Python, for example keypoints from a video, are
turned into a trial with
[`gait_from_python()`](https://cttir.github.io/gaitR/dev/reference/gait_to_python.md):

``` r

py_run_string("
import numpy as np
# ... run pose estimation and collect landmarks per frame ...
result = {'points': np.zeros((300, 33, 3)), 'names': names, 'rate': 30.0,
          'space': 'image', 'confidence': np.ones((300, 33))}
")
kp <- gait_from_python(py$result)
```

## C3D through ‘ezc3d’

``` r

reticulate::py_install("ezc3d")
tr <- gait_read_c3d("trial.c3d", engine = "ezc3d")
```

The R reader is the default and needs no Python; ‘ezc3d’ is useful to
cross-check unusual files.
