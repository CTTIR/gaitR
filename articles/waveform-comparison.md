# Waveform differences and bilateral symmetry

A shift of several degrees can occur without a change in the shape of
the curve. A bilateral ratio can change simply because a measurement’s
zero was redefined. This article shows how to keep those distinctions
visible. All examples are synthetic; none defines a clinical threshold
or a normative population.

## Compare the same quantity on the same phase grid

[`gait_compare_waveforms()`](https://cttir.github.io/gaitR/reference/gait_compare_waveforms.md)
compares one explicitly aligned pair. Use the same variable, units,
anatomical convention and regular 0–100% phase grid. It does not align
peaks, warp the cycle, interpolate missing phases, or choose a side.

``` r

phase <- seq(0, 100, length.out = 101)
reference <- 20 + 15 * sin(2 * pi * phase / 100)
examples <- list(
  Offset = reference + 5,
  Amplitude = reference * 1.15,
  Phase = 20 + 15 * sin(2 * pi * (phase / 100 - 0.1)))
comparisons <- lapply(examples, function(y) {
  gait_compare_waveforms(y, reference, percent = phase, unit = "degrees")
})
metrics <- do.call(rbind, lapply(names(comparisons), function(name) {
  cbind(example = name, comparisons[[name]]$summary)
}))
metrics[, c("example", "bias", "mae", "rmse", "max_absolute_error", "correlation")]
#>     example        bias      mae     rmse max_absolute_error correlation
#> 1    Offset  5.00000000 5.000000 5.000000            5.00000   1.0000000
#> 2 Amplitude  3.00000000 3.000000 3.392077            5.25000   1.0000000
#> 3     Phase -0.08729484 5.928729 6.581442            9.27051   0.8062637
```

![Three synthetic comparisons show a fixed offset, an amplitude change
and a phase shift. Upper panels overlay the reference and data curves;
lower panels show data minus reference across the gait
cycle.](waveform-comparison_files/figure-html/waveform-figure-1.png)

Synthetic curves in degrees. Offset and amplitude changes can both
retain a correlation of one. Error magnitude and the difference curve
reveal what correlation alone does not.

Bias is the mean signed difference; MAE averages its absolute magnitude;
RMSE gives larger errors more weight. Every supplied grid point has
equal weight, including both endpoints. These discrete summaries depend
on the chosen grid. The first maximum-error phase is reported when
several phases tie.

Pearson correlation measures association, not agreement. It is
unavailable when either waveform is constant. Phase samples are
correlated observations, so the function does not turn them into
independent replicates or provide a p-value. For participant-level
measurement agreement and uncertainty, see [Reliability and
agreement](https://cttir.github.io/gaitR/articles/reliability.md).

``` r

incomplete <- examples$Offset
incomplete[41:60] <- NA_real_
partial <- gait_compare_waveforms(incomplete, reference,
                                  unit = "degrees", allow_partial = TRUE)
partial$summary[, c("n_points", "n_paired", "coverage_pct", "complete", "rmse")]
#> # A tibble: 1 × 5
#>   n_points n_paired coverage_pct complete  rmse
#>      <int>    <int>        <dbl> <lgl>    <dbl>
#> 1      101       81         80.2 FALSE        5
```

Without `allow_partial = TRUE`, that comparison stops. A partial RMSE
describes only the finite pairs. Its coverage is a grid-point count, not
the percentage of a continuous interval with reliable tracking.
`plot_gait_waveforms(partial)` keeps the gap visible. Removing rows from
the phase grid is not a substitute for recording missing samples: an
irregular or truncated grid fails.

## Direction, scale and zero matter for symmetry

[`gait_symmetry()`](https://cttir.github.io/gaitR/reference/gait_symmetry.md)
accepts already paired nonnegative ratio-scale quantities, such as step
time or stride length in the same units. It never pairs unrelated cycles
automatically. For a study, define whether each pair represents matched
steps or participant-level averages before calculating an index.

``` r

gait_symmetry(left = c(1, 1.2, 0), right = c(1, 1, 0), unit = "s")
#> # A tibble: 3 × 9
#>    left right unit  difference symmetry_index absolute_symmetry_index ratio
#>   <dbl> <dbl> <chr>      <dbl>          <dbl>                   <dbl> <dbl>
#> 1   1       1 s            0              0                       0     1  
#> 2   1.2     1 s            0.2           18.2                    18.2   1.2
#> 3   0       0 s            0             NA                      NA    NA  
#> # ℹ 2 more variables: log_ratio <dbl>, status <chr>
```

The signed index is `200 * (left - right) / (left + right)`. Its
absolute value is also returned. This is the explicitly oriented
mean-normalised index associated with Robinson, Herzog and Nigg
(1987)[^1]; implementations differ in which side is subtracted or
whether the result is absolute. A positive signed index in this analysis
always denotes a larger value on the left. The left/right ratio has
equality at one. The signed log ratio, `100 * (log(left) - log(right))`,
has equality at zero and changes sign when the limbs are exchanged.

![For synthetic positive left-to-right ratios, a signed symmetry index
and a signed log ratio cross zero at equality. Swapping the limbs
reverses the sign, while the two formulas have different
ranges.](waveform-comparison_files/figure-html/symmetry-figure-1.png)

Mathematical examples only. Both signed measures retain direction, but
their values are on different scales and are not interchangeable
clinical cutoffs.

Changing metres to millimetres leaves these relative measures unchanged;
adding an arbitrary constant does not. Signed angles that pass through
zero therefore belong outside this API. A zero denominator or an
all-zero pair produces explicitly unavailable relative measures. Missing
pairs remain in the output with a status. Equality of two zero
measurements is not presented as evidence of meaningful gait symmetry.

## Numerical checks and scope

Analytical fixtures check known sums, squared errors, orthogonal
vectors, constant offsets, a known 10-versus-8 index, limb exchange,
common scaling, zero limits, missing phases and large finite inputs.
These tests establish the implemented arithmetic, not clinical validity.
These descriptive waveform and symmetry measures are separate from
composite clinical scores. The conditional [GDI
implementation](https://cttir.github.io/gaitR/articles/gait-deviation-index.md)
requires an externally supplied original feature basis, a documented
control reference and independent numerical verification; it supplies no
default basis.

[^1]: Robinson RO, Herzog W, Nigg BM (1987). Use of force platform
    variables to quantify the effects of chiropractic manipulation on
    gait symmetry. *J Manipulative Physiol Ther*, 10(4):172–176. PMID:
    2958572.
