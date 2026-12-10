# Exchange gait trials with Python

gaitR is written in pure R. These functions let Python gait tools work
on the same data through 'reticulate': `gait_to_python()` converts a
trial to a Python dictionary of 'NumPy' arrays, `gait_from_python()`
builds a trial from such a dictionary (for example the output of a pose
estimation or 'OpenSim' pipeline run in Python).

## Usage

``` r
gait_to_python(x, convert = FALSE)

gait_from_python(data)
```

## Arguments

- x:

  A `gait_trial`.

- convert:

  Return a Python object (`FALSE`) or an R list (`TRUE`).

- data:

  A Python dictionary or an R list in the layout described above.

## Value

`gait_to_python()`: a Python dictionary (or an R list).
`gait_from_python()`: a `gait_trial`.

## Details

The dictionary layout is: `points` (array frames x points x 3), `names`
(list of point names), `rate` (Hz), and optionally `types`, `units`,
`confidence` (frames x points), `signals` (frames x channels),
`signal_names`, `events` (dictionary with lists `side`, `type`, `time`),
`space` (`"lab"` or `"image"`) and `start_time`.

The C3D reader can also use the Python package 'ezc3d'
(`gait_read_c3d(path, engine = "ezc3d")`).

## Examples

``` r
# An R list in the same layout works without Python:
d <- gait_to_python(gait_simulate(n_strides = 2), convert = TRUE)
tr <- gait_from_python(d)
```
