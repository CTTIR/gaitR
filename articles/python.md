# Working with Python tools

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

Although gaitR is implemented entirely in R, many tools for gait
analysis are written in Python: pose estimation (‘MediaPipe’, ‘OpenPose’
wrappers), ‘OpenSim’ scripting and the C3D library ‘ezc3d’. gaitR
exchanges data with them through **reticulate**.

``` r

library(gaitR)
source("figure-recipes.R")
```

## Data layout

[`gait_to_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md)
converts a trial to a dictionary with `points` (frames x points x 3),
`names`, `rate`, `space`, `start_time`, `events` and optional
`confidence`, scalar `signals`, higher-rate `analogs`, their names and
units, axis orientation, metadata and processing provenance. The same
layout as an R list works without Python:

``` r

trial <- gait_detect_events(gait_simulate(n_strides = 3))
d <- gait_to_python(trial, convert = TRUE)
str(d, max.level = 1)
#> List of 12
#>  $ points             : num [1:333, 1:18, 1:3] -535 -522 -509 -496 -483 ...
#>  $ names              : chr [1:18] "LASI" "RASI" "LPSI" "RPSI" ...
#>  $ types              : chr [1:18] "marker" "marker" "marker" "marker" ...
#>  $ units              : chr [1:18] "mm" "mm" "mm" "mm" ...
#>  $ rate               : num 100
#>  $ start_time         : num 0
#>  $ space              : chr "lab"
#>  $ vertical           : chr "z"
#>  $ meta               :List of 5
#>  $ provenance         :List of 2
#>  $ events             :List of 5
#>  $ r_character_missing:List of 11
back <- gait_from_python(d)
all.equal(unname(back$points), unname(trial$points))
#> [1] TRUE
```

## See the preservation boundary

``` r

roundtrip <- gait_from_python(gait_to_python(trial, convert = TRUE))
time <- gait_time(trial)
d <- rbind(data.frame(time, value = gait_point(trial, "LHEE")[, "z"],
                      series = "Original", panel = "Heel height (mm)"),
           data.frame(time, value = gait_point(roundtrip, "LHEE")[, "z"],
                      series = "Round trip", panel = "Heel height (mm)"),
           data.frame(time, value = gait_point(roundtrip, "LHEE")[, "z"] -
                                   gait_point(trial, "LHEE")[, "z"],
                      series = "Difference", panel = "Difference (mm)"))
library(ggplot2)
ggplot(d, aes(time, value, colour = series, linetype = series)) +
  geom_line(linewidth = 0.8) + facet_wrap(~panel, ncol = 1, scales = "free_y") +
  scale_colour_manual(values = c(Original = "#A4583A", `Round trip` = "#0072B2",
                                 Difference = "#424242")) +
  labs(x = "Time (s)", y = NULL, colour = NULL, linetype = NULL) + .article_theme()
```

![Original and round-tripped left heel heights over time, plus their
numerical difference. The bridge preserves the acquisition clock and
millimetre units.](python_files/figure-html/bridge-fidelity-1.png)

This always-executed example checks the dictionary layout in R. The
optional **actual NumPy** transfer described below is a separate
procedure. The package’s Python test job executes that transfer and
checks coordinate arrays, event timing, character missingness,
signal/analog units, rates and processing history. Cycles and derived
truth annotations are not transferred: recompute cycles from the
retained events, and keep simulation truth with the source trial. A
bridge transfers data; it does not automatically implement any Python
analysis method.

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
back_numpy <- gait_from_python(py_trial)
stopifnot(isTRUE(all.equal(unname(back_numpy$points), unname(trial$points))))
max(abs(height - gait_point(trial, "LHEE")[, "z"]), na.rm = TRUE)
```

Set `GAITR_TEST_PYTHON=true` and select an installed Python with NumPy
using `RETICULATE_PYTHON` to execute this chunk when rendering the
article. The package does not install a Python environment during normal
analysis.

Results computed in Python, for example keypoints from a video, are
turned into a trial with
[`gait_from_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md):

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
