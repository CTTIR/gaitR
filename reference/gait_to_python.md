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
`signal_names`, `signal_units`, `analogs`, `analog_names`,
`analog_units`, `analog_rate`, `events` (dictionary with lists `side`,
`type`, `time`, `source`, `method`), `space` (`"lab"` or `"image"`),
`vertical`, `start_time`, `meta` and `provenance`. Arrays use frames or
samples as their first dimension. Units, clocks and processing history
survive the round trip. Derived cycle tables are deliberately cleared:
call
[`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
after changes made in Python. Metadata and provenance may contain source
identifiers; use
[`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md)
before sharing a dictionary.

The C3D reader can also use the Python package 'ezc3d'
(`gait_read_c3d(path, engine = "ezc3d")`).

## Examples

``` r
# An R list in the same layout works without Python:
d <- gait_to_python(gait_simulate(n_strides = 2), convert = TRUE)
tr <- gait_from_python(d)
```
