# Agreement between paired measurements

Estimates bias and limits of agreement for `x - y`. Without repeated
participant IDs, rows are independent pairs. With repeated IDs, the
Bland–Altman (2007, section 3) model separates within-participant and
between-participant variation in paired differences. Unequal repeat
counts use the one-way ANOVA effective replication factor. Limits
describe a future single paired difference, not a participant's averaged
measurements.

## Usage

``` r
gait_agreement(
  x,
  y,
  subject = NULL,
  loa_level = 0.95,
  conf_level = 0.95,
  bootstrap = 2000L,
  seed = 1L,
  na_action = c("fail", "complete")
)
```

## Arguments

- x, y:

  Numeric vectors of matched measurements in the same units.

- subject:

  Participant identifiers, one per pair. Omit only when every row is an
  independent participant. Matching occasions is the caller's task.

- loa_level:

  Population coverage of limits, default 0.95.

- conf_level:

  Confidence level for bias and limit endpoints.

- bootstrap:

  Number of participant bootstrap resamples for repeated data: at least
  200, or 0 to omit confidence intervals. Default 2000.

- seed:

  Reproducible bootstrap seed. The caller's RNG state is restored.

- na_action:

  Fail on missing pairs or use `"complete"` to remove them explicitly.
  Infinite measurements are always rejected.

## Value

A `gait_agreement` list with `summary` (bias, limits, confidence
intervals, counts, variance components and assumptions), paired `data`
and optional `bootstrap` estimates. Units are the units supplied by the
caller.

## Details

Repeated pairs must measure the same occasion by both methods. This
model allows the true quantity to vary between occasions, assumes
independent participants and conditionally independent differences with
homogeneous within-participant variance, and does not model serial
correlation or unmatched repeats. A negative between-participant
variance estimate is truncated to zero and flagged in the result. Bias
is the observation-weighted mean difference; `participant_mean_bias`
also reports the equally weighted mean of participant means. Informative
repeat counts need a different design.

For independent pairs, the bias interval uses Student's t distribution
and limit intervals use the normal-theory delta approximation. For
repeated pairs, uncertainty uses a percentile bootstrap resampling whole
participants with all their paired observations. Bootstrap copies
receive distinct participant IDs. `loa_level` specifies the population
coverage of the limits; `conf_level` specifies uncertainty about their
estimated endpoints. These are different quantities. Distributional
assumptions and proportional bias should be assessed from plots; the
function does not decide clinical interchangeability.

## References

Bland JM, Altman DG (1986). Statistical methods for assessing agreement
between two methods of clinical measurement. Lancet 327:307–310.
[doi:10.1016/S0140-6736(86)90837-8](https://doi.org/10.1016/S0140-6736%2886%2990837-8)
. Bland JM, Altman DG (2007). Agreement between methods of measurement
with multiple observations per individual. Journal of Biopharmaceutical
Statistics 17:571–582.
[doi:10.1080/10543400701329422](https://doi.org/10.1080/10543400701329422)
.

## Examples

``` r
measured <- c(1.0, 1.2, 1.4, 1.5, 1.7)
reference <- c(1.1, 1.2, 1.3, 1.6, 1.6)
agreement <- gait_agreement(measured, reference)
agreement$summary
#> # A tibble: 1 × 29
#>   design            difference n_pairs n_participants min_repeats max_repeats
#>   <chr>             <chr>        <int>          <int>       <int>       <int>
#> 1 independent pairs x - y            5              5           1           1
#> # ℹ 23 more variables: n_omitted_pairs <int>, n_omitted_participants <int>,
#> #   bias <dbl>, participant_mean_bias <dbl>, sd_difference <dbl>, lower <dbl>,
#> #   upper <dbl>, bias_low <dbl>, bias_high <dbl>, lower_low <dbl>,
#> #   lower_high <dbl>, upper_low <dbl>, upper_high <dbl>, within_variance <dbl>,
#> #   between_variance <dbl>, between_variance_untruncated <dbl>,
#> #   variance_truncated <lgl>, loa_level <dbl>, conf_level <dbl>,
#> #   ci_method <chr>, bootstrap <int>, n_bootstrap_valid <int>, seed <int>
plot_gait_agreement(agreement)
```
