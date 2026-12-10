# Summarise spatiotemporal parameters

Summarise spatiotemporal parameters

## Usage

``` r
gait_spatiotemporal_summary(st)
```

## Arguments

- st:

  Output of
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md).

## Value

A tibble with one row per parameter and side (`"left"`, `"right"`,
`"both"`): `n`, `mean`, `sd`, coefficient of variation `cv` (percent)
and, for the rows of side `"both"`, the symmetry index
`100 * (left - right) / (0.5 * (left + right))`.
