# Reliability of repeated measurements

Two-way intraclass correlations for a complete
participants-by-measurements design. Each column must represent the same
rater, session or measurement occasion for every participant.
`type = "agreement"` estimates ICC(A,1) or ICC(A,k) for random
raters/occasions; `type = "consistency"` estimates ICC(C,1) or ICC(C,k)
for the specified fixed raters, removing their mean offsets.
`unit = "average"` describes the average of all k columns, not a single
visit.

## Usage

``` r
gait_reliability(
  data,
  type = c("agreement", "consistency"),
  unit = c("single", "average"),
  conf_level = 0.95,
  na_action = c("fail", "complete")
)
```

## Arguments

- data:

  Numeric matrix or data frame, participants in rows and repeated
  measurements in columns. At least two of each are required.

- type:

  `"agreement"` or `"consistency"`.

- unit:

  `"single"` or `"average"`.

- conf_level:

  Confidence level in (0, 1), also used for MDC.

- na_action:

  Fail on missing measurements, or use `"complete"` to remove every
  participant with any missing measurement. Infinite values fail.

## Value

A one-row tibble containing the ICC, confidence limits, SEM, MDC, design
counts and definitions. Attribute `anova` contains the mean squares;
`variance_components` contains the untruncated method-of-moments
estimates.

## Details

Estimates use two-way ANOVA mean squares. Negative ICC estimates are
retained. Confidence intervals use F distributions (Satterthwaite
denominator degrees of freedom for absolute agreement); average-measure
intervals are transformed from the corresponding single-measure
interval. This incorporates the McGraw–Wong correction for
average-measure agreement intervals. An interval crossing a
transformation pole, numerically unstable interval, or interval
incompatible with its point estimate is returned as `NA` with an
explicit `ci_method` explanation; it is not reversed or clipped.

SEM is the square root of the estimated measurement-error variance: MSE
for consistency and MSE + (MS_measurement - MSE)/n for absolute
agreement, divided by k for an average score. MDC is
`qnorm((1 + conf_level)/2) * sqrt(2) * SEM`. It assumes two independent
measurements with the specified error variance, no systematic change,
and approximately normal measurement errors. MDC is a measurement-error
threshold, not a minimal clinically important difference.

Subject-by-rater interaction and residual error cannot be separated
without replicate cells. The model assumes independent participants,
homogeneous errors and an appropriate normal random-effects model.
Incomplete designs require another model; optional complete-case
deletion removes whole rows and reports how many participants were
excluded. Replicate strides are not independent participant rows.

## References

Shrout PE, Fleiss JL (1979). Intraclass correlations: uses in assessing
rater reliability. Psychological Bulletin 86:420–428.
[doi:10.1037/0033-2909.86.2.420](https://doi.org/10.1037/0033-2909.86.2.420)
. McGraw KO, Wong SP (1996). Forming inferences about some intraclass
correlation coefficients. Psychological Methods 1:30–46.
[doi:10.1037/1082-989X.1.1.30](https://doi.org/10.1037/1082-989X.1.1.30)
. Correction:
[doi:10.1037/1082-989X.1.4.390](https://doi.org/10.1037/1082-989X.1.4.390)
.

## Examples

``` r
# Published numerical example, not a gait reference population.
ratings <- matrix(c(9,2,5,8, 6,1,3,2, 8,4,6,8,
                    7,1,2,6, 10,5,6,9, 6,2,4,7), ncol = 4, byrow = TRUE)
gait_reliability(ratings, type = "agreement")
#> # A tibble: 1 × 15
#>   model    type    unit  n_participants n_measurements n_omitted estimate  lower
#>   <chr>    <chr>   <chr>          <int>          <int>     <int>    <dbl>  <dbl>
#> 1 ICC(A,1) agreem… sing…              6              4         0    0.290 0.0188
#> # ℹ 7 more variables: upper <dbl>, conf_level <dbl>, sem <dbl>, mdc <dbl>,
#> #   sem_definition <chr>, negative_variance_component <lgl>, ci_method <chr>
gait_reliability(ratings, type = "consistency", unit = "average")
#> # A tibble: 1 × 15
#>   model type  unit  n_participants n_measurements n_omitted estimate lower upper
#>   <chr> <chr> <chr>          <int>          <int>     <int>    <dbl> <dbl> <dbl>
#> 1 ICC(… cons… aver…              6              4         0    0.909 0.676 0.986
#> # ℹ 6 more variables: conf_level <dbl>, sem <dbl>, mdc <dbl>,
#> #   sem_definition <chr>, negative_variance_component <lgl>, ci_method <chr>
```
