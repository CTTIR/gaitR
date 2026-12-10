# Fit an orientation-preserving rigid transform between landmarks

Corresponding rows must identify the same physical landmarks in the same
units. The Kabsch least-squares fit estimates a proper rotation and
translation, never a reflection or change of scale. This aligns supplied
coordinates; it does not identify landmarks or validate anatomical
models. Fit on calibration landmarks and assess independent held-out
landmarks.

## Usage

``` r
gait_align_landmarks(moving, reference)
```

## Arguments

- moving, reference:

  Numeric matrices with three columns and paired rows.

## Value

A list with `rotation` and `translation` using the row-vector convention
`moving %*% rotation + translation`, `aligned` coordinates, per-landmark
residual distances, RMS distance and the included row indices.
Incomplete pairs are excluded from fitting and reported explicitly.

## References

Kabsch W (1976). A solution for the best rotation to relate two sets of
vectors.
[doi:10.1107/S0567739476001873](https://doi.org/10.1107/S0567739476001873)
.

## Examples

``` r
a <- rbind(c(0, 0, 0), c(1, 0, 0), c(0, 1, 0), c(0, 0, 1))
gait_align_landmarks(a, sweep(a, 2, c(2, 3, 4), "+"))$translation
#> [1] 2 3 4
```
