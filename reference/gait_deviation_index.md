# Compute the original GDI with a supplied verified reference

Projects each complete side/cycle onto the supplied original 15-feature
basis. If `c = t(basis) %*% kinematics`, the distance is
`d = sqrt(sum((c - control_mean)^2))`, and the score is
`100 - 10 * (log(d) - control_log_mean) / control_log_sd`. No control
statistics, feature basis, missing values or phase samples are inferred.
A score is returned for each side/cycle without averaging cycles or
combining sides. The averaging rule for a study must be specified
separately.

## Usage

``` r
gait_deviation_index(data, reference, unit)
```

## Arguments

- data:

  Long curve table for one person, with `variable`, `component`, `side`,
  `cycle`, `percent` and `value`, as returned by
  [`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md).
  The nine required curves must be finite at every exact 2-percent phase
  for each supplied side/cycle. Other variables/components are ignored.
  Duplicate or missing required rows are errors. Phase comparisons allow
  `1e-8` percent floating-point tolerance. No interpolation or partial
  GDI is used. Every side/cycle present in the input is checked,
  including groups containing only unrelated variables; filter to the
  intended side/cycles first.

- reference:

  A verified
  [`gait_gdi_reference()`](https://cttir.github.io/gaitR/reference/gait_gdi_reference.md).
  There is no default.

- unit:

  Explicit declaration `"deg"` or `"degrees"`. Other units fail.

## Value

A tibble with `side`, `cycle`, `gdi`, `distance`, `log_distance`,
`complete` and `status`. Reference provenance and verification
discrepancy are retained as attributes; the coefficient matrix and input
curves are not.

## Details

Data must use the original compatible kinematic model, degree units,
angle signs and side conventions. The fixed variable order is given by
[`gait_gdi_layout()`](https://cttir.github.io/gaitR/reference/gait_gdi_layout.md).
Generate the exact phase grid with `gait_normalise(x, n = 51)`.
Arbitrary video angles or other anatomical models do not become
compatible merely by renaming columns. Numerical verification of the
algorithm does not establish clinical validity for a new population.

Scores are not clipped at 0 or 100. A ten-point decrease is one
reference log-distance SD farther from the control centre. A zero
feature distance has no finite logarithm and returns `gdi = NA` with an
explicit status.
