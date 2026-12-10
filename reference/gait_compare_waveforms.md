# Compare two explicitly aligned gait waveforms

Descriptive comparison of one pair of waveforms sampled on the same
regular 0–100 percent gait-cycle grid. The caller must establish the
same variable, units, sign convention and anatomical interpretation. No
shifting, warping, interpolation or missing-interval bridging is
performed.

## Usage

``` r
gait_compare_waveforms(
  data,
  reference,
  percent = seq(0, 100, length.out = length(data)),
  unit = "",
  allow_partial = FALSE
)
```

## Arguments

- data, reference:

  Real numeric vectors of equal length, at least three regularly spaced
  phase samples. Supply NA for unavailable measurements.

- percent:

  Common phase grid. Defaults to equally spaced 0–100 percent.

- unit:

  Measurement unit, for example `"degrees"` or `"N/kg"`.

- allow_partial:

  Explicitly permit incomplete paired samples.

## Value

A `gait_waveform_comparison` list with a one-row `summary` and `curves`
containing all input samples, their differences and paired availability.

## Details

Differences are `data - reference`. Bias, MAE and RMSE are the
arithmetic mean difference, mean absolute difference and root mean
squared difference across paired grid points, with equal weight per
point (including both endpoints). Peak error is the largest absolute
difference; ties report the first grid point. Pearson correlation
describes shape association, not agreement, and is undefined for a
constant waveform. No p-values or confidence intervals treat
autocorrelated phase samples as independent observations.

Missing values fail by default. `allow_partial = TRUE` reports metrics
only over finite pairs, labels the result incomplete, and retains
missing samples in the returned curves. Coverage is the percentage of
paired grid points, not the percentage of a continuously observed time
interval. Partial and complete summaries must not be interpreted
interchangeably.

## Examples

``` r
phase <- seq(0, 100, length.out = 101)
reference <- 20 + 15 * sin(2 * pi * phase / 100)
z <- gait_compare_waveforms(reference + 5, reference, unit = "degrees")
z$summary # correlation is one despite a five-degree offset
#> # A tibble: 1 × 13
#>   n_points n_paired coverage_pct complete unit    difference    bias   mae  rmse
#>      <int>    <int>        <dbl> <lgl>    <chr>   <chr>        <dbl> <dbl> <dbl>
#> 1      101      101          100 TRUE     degrees data - refe…     5     5     5
#> # ℹ 4 more variables: max_absolute_error <dbl>, max_error_percent <dbl>,
#> #   correlation <dbl>, correlation_status <chr>
plot_gait_waveforms(z)
```
