# Build references within prespecified participant strata

Each participant belongs to exactly one stratum. Within each stratum,
[`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md)
first averages the person's available cycles, then gives each person
equal weight. Strata are defined by supplied categorical labels; the
function does not estimate cut points or select a favourable reference.
A minimum stratum size is an explicit reporting safeguard, not evidence
that a small reference is representative. The per-phase `n` may be
smaller when participants have missing values and must also be
inspected.

## Usage

``` r
gait_reference_stratified(
  curves,
  participants,
  strata,
  min_subjects = 2L,
  pool_sides = TRUE,
  label = NULL,
  source = NULL
)
```

## Arguments

- curves:

  A normalised curve table with a `subject` column.

- participants:

  A data frame with unique `subject` and the strata columns. Its
  participant set must match the curve table exactly.

- strata:

  One or more column names in `participants`.

- min_subjects:

  Minimum unique participants per stratum (at least two). Any undersized
  stratum causes an error rather than silent omission.

- pool_sides:

  Average anatomical sides as in
  [`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md).

- label, source:

  Description and citation/version of the reference source.

## Value

A list with `references` (named `gait_reference` objects), a `strata`
key with `n_subjects_total` (listed members) and `n_subjects_finite`
(members contributing at least one finite curve value), and the
membership table. Inspect each reference's per-phase `n` for local
coverage.
