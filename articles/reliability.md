# Reliability, measurement error and agreement

A substantial measurement offset can persist despite a stable ranking of
individuals. For a gait study, specify the question before choosing the
statistic: repeatability of one visit, reliability of an average, or
agreement between matched measurements. The examples below are
**simulated measurements**, not clinical validation data.

## A systematic offset changes the question

In this example, three speed measurements are available for each of the
24 simulated participants. The second and third occasions have
deliberately added offsets of 0.10 and 0.14 m/s. Each row is one
participant; each column is the same occasion across participants.

``` r

set.seed(472)
true_speed <- seq(0.7, 1.8, length.out = 24)
visits <- cbind(
  Visit1 = true_speed + rnorm(24, sd = 0.04),
  Visit2 = true_speed + 0.10 + rnorm(24, sd = 0.04),
  Visit3 = true_speed + 0.14 + rnorm(24, sd = 0.04))
ratings <- data.frame(
  participant = rep(seq_len(nrow(visits)), times = ncol(visits)),
  visit = rep(colnames(visits), each = nrow(visits)),
  speed = as.vector(visits))
```

![Twenty-four simulated participant trajectories rise across three
visits because systematic offsets were added. Participant rankings
remain largely
stable.](reliability_files/figure-html/repeated-speed-1.png)

Synthetic speed measurements. Thin lines connect the same person; the
bold line shows the visit mean. The imposed offsets preserve much of the
ranking while changing the absolute values.

``` r

scores <- do.call(rbind, lapply(c("agreement", "consistency"), function(type) {
  do.call(rbind, lapply(c("single", "average"), function(unit) {
    gait_reliability(visits, type = type, unit = unit)
  }))
}))
scores[, c("model", "estimate", "lower", "upper", "sem", "mdc")]
#> # A tibble: 4 × 6
#>   model    estimate lower upper    sem    mdc
#>   <chr>       <dbl> <dbl> <dbl>  <dbl>  <dbl>
#> 1 ICC(A,1)    0.924 0.509 0.978 0.0958 0.266 
#> 2 ICC(A,3)    0.973 0.757 0.992 0.0553 0.153 
#> 3 ICC(C,1)    0.981 0.962 0.991 0.0472 0.131 
#> 4 ICC(C,3)    0.993 0.987 0.997 0.0272 0.0755
```

![Four intraclass correlation estimates with confidence intervals
distinguish absolute agreement from consistency, and a single visit from
an average of three
visits.](reliability_files/figure-html/icc-figure-1.png)

All four estimates describe the same simulated measurements. Consistency
removes mean occasion offsets; agreement includes them. An
average-of-three result applies to that average, not to one visit.

`ICC(A,1)` and `ICC(A,k)` use a two-way random-rater/occasion agreement
model. `ICC(C,1)` and `ICC(C,k)` describe consistency for the fixed set
of columns. The distinction follows [Shrout and Fleiss
(1979)](https://doi.org/10.1037/0033-2909.86.2.420) and [McGraw and Wong
(1996)](https://doi.org/10.1037/1082-989X.1.1.30), including [their
correction](https://doi.org/10.1037/1082-989X.1.4.390).

SEM and MDC retain the original measurement units, here m/s. The
reported SEM uses the ANOVA error component appropriate to the selected
model. For average scores, it is divided by the square root of the
number of columns. MDC uses
`qnorm((1 + conf_level) / 2) * sqrt(2) * SEM` and assumes independent
measurement errors between the two measurements being compared. It does
not establish a clinically important change. Negative variance-component
estimates are flagged; negative ICC estimates are retained. For unstable
small-sample variance configurations, an interval can cross a
transformation boundary or fail to contain its estimate. Such intervals
are reported as unavailable with an explicit `ci_method` explanation;
endpoints are never reversed or clipped.

Missing cells cause an error. `na_action = "complete"` explicitly
removes entire incomplete participant rows and reports the count. It
does not fit an unbalanced mixed model. Do not turn repeated strides
from one person into participant rows.

## Paired strides need participant-aware uncertainty

The next example deliberately includes person-specific method offsets:
each simulated participant contributes five matched strides. A row is a
pair measured on the **same occasion** by both methods.

``` r

set.seed(812)
participant <- rep(sprintf("S%02d", 1:32), each = 5)
reference <- rep(seq(0.7, 1.7, length.out = 32), each = 5) + rnorm(160, sd = 0.02)
person_offset <- rep(rnorm(32, sd = 0.06), each = 5)
estimate <- reference + 0.03 + person_offset + rnorm(160, sd = 0.015)
agreement <- gait_agreement(estimate, reference, subject = participant,
                            bootstrap = 2000, seed = 41)
agreement$summary[, c("n_pairs", "n_participants", "bias", "lower", "upper",
                       "bias_low", "bias_high")]
#> # A tibble: 1 × 7
#>   n_pairs n_participants   bias   lower upper bias_low bias_high
#>     <int>          <int>  <dbl>   <dbl> <dbl>    <dbl>     <dbl>
#> 1     160             32 0.0414 -0.0869 0.170   0.0197    0.0638
```

![A difference-versus-mean plot of 160 simulated stride pairs, clustered
within 32 people, shows the bias and limits of agreement with
participant-bootstrap confidence
bands.](reliability_files/figure-html/agreement-figure-1.png)

Simulated method differences in m/s. Limits describe a future single
paired difference. Shaded bands describe uncertainty in the estimated
bias and limit endpoints; they are not normative bands or additional
limits.

The repeated-pair analysis separates within-person and between-person
variation in differences, following [Bland and Altman (2007), section
3](https://doi.org/10.1080/10543400701329422). Unequal repeat counts are
supported. Bias weights observed pairs equally; `participant_mean_bias`
also reports an equally weighted mean across people. The bootstrap
resamples whole people, retaining all their paired observations. Its
seed is recorded, and the caller’s random-number state is restored.

The function assumes independent people, homogeneous within-person
variation and conditionally independent differences. It does not correct
serially correlated stride errors, fit a constant-true-value model for
unmatched repeats, or establish interchangeability. Inspect
difference-versus-mean patterns and sampling design before interpreting
limits. For independent pairs, omit `subject`; the function then uses
classical paired limits and approximate analytical confidence intervals.

`loa_level` controls the population coverage of the limits. `conf_level`
controls uncertainty about their endpoints. When some cluster resamples
contain no repeat pairs, the result reports that confidence intervals
are not estimable rather than silently dropping those resamples.
`bootstrap = 0` explicitly requests only point estimates for repeated
data.

## What verifies these calculations?

The tests reproduce the six-participant, four-rater example of Shrout
and Fleiss, the 17 independent pairs in [Bland and Altman
(1986)](https://doi.org/10.1016/S0140-6736(86)90837-8), and the
repeated-pair variance example in Bland and Altman (2007). Estimates and
ICC intervals were also compared independently with `psych::ICC()` over
64 combinations of designs and coefficient definitions. These are
numerical checks of statistical methods; they do not validate a gait
instrument or a clinical threshold.

The repeated-pair test fixture records a source discrepancy explicitly:
three participant IDs differ between the original [1999 Table
4](https://doi.org/10.1177/096228029900800204) and the printed 2007
Table 1. The original IDs reproduce the later paper’s reported variance
components. Both mappings are preserved in the fixture provenance
instead of silently changing the measurements.
