# Register an externally supplied, numerically verified GDI reference

This conditional implementation requires the original
Schwartz–Rozumalski 15-feature basis and a compatible control reference
supplied by the caller. No basis or control data are bundled, downloaded
or estimated. A generic PCA basis is not a substitute for the original
GDI basis.

## Usage

``` r
gait_gdi_reference(
  basis,
  control_mean,
  control_log_mean,
  control_log_sd,
  provenance,
  verification,
  tolerance = 1e-08
)
```

## Arguments

- basis:

  Real finite 459-by-15 matrix of the original feature vectors. Row
  names must equal `gait_gdi_layout()$key`, and column names `f1` to
  `f15`. Labelling the rows is an explicit declaration of their meaning;
  do not merely relabel coefficients from a different order or basis.

- control_mean:

  Named numeric vector `f1` to `f15`: mean control feature coefficients
  in this same basis.

- control_log_mean, control_log_sd:

  Mean and sample standard deviation of the controls' natural-log
  Euclidean distances from `control_mean`. Supply the statistics of the
  intended independent control units; duplicated sides or cycles must
  not silently change their weighting or SD denominator.

- provenance:

  List containing nonempty text fields `basis`, `controls` and
  `verification`. Include stable source/version identifiers and the
  reference construction and weighting in these descriptions.

- verification:

  List with `kinematics`, a finite 459-by-case matrix whose row names
  equal the layout keys and whose column names identify cases, and
  `gdi`, a named vector of independently computed scores with those same
  names. At least two cases with distinct scores are required. Values
  must be in degrees and use the exact original ordering and
  conventions.

- tolerance:

  Maximum absolute score discrepancy in verification, positive and no
  greater than `1e-6`. Defaults to `1e-8`; use full-precision oracles.

## Value

A `gait_gdi_reference` containing the supplied inputs, provenance and
verification discrepancy. This object is required by
[`gait_deviation_index()`](https://cttir.github.io/gaitR/reference/gait_deviation_index.md).

## Details

Two or more independently calculated verification cases are required
before the reference can be used. The constructor checks labelled
ordering, orthonormality and numerical agreement. These checks cannot
authenticate the source of a basis or establish its applicability to a
clinical population. Record the original basis source, control
population, participant/side weighting and independent calculator in
`provenance`.

The reference retains the supplied verification curves so that
verification can be repeated when scoring, including after accidental
object modification. It therefore may contain person-level data supplied
by the caller.

## References

Schwartz MH, Rozumalski A (2008). The gait deviation index: a new
comprehensive index of gait pathology. Gait & Posture 28:351–357.
[doi:10.1016/j.gaitpost.2008.05.001](https://doi.org/10.1016/j.gaitpost.2008.05.001)
.
