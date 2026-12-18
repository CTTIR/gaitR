# Gait Deviation Index with a supplied reference

The original Gait Deviation Index (GDI) represents nine kinematic curves
by 15 feature coefficients, measures their distance from a control
centre, and standardises the natural logarithm of that distance. The
method is described by [Schwartz and Rozumalski
(2008)](https://doi.org/10.1016/j.gaitpost.2008.05.001).

gaitR provides this calculation **only with a caller-supplied original
feature basis and compatible control reference**. It does not include or
download the original coefficients, substitute a newly fitted PCA basis,
or infer compatible kinematics from ordinary video. The constructor
requires independent numerical verification cases. Passing those checks
establishes numerical agreement with those cases; it cannot establish a
reference’s origin, clinical applicability or suitability for a new
population.

## The calculation

Let g contain one side’s 459 degree-valued samples, F the original
459\times15 orthonormal feature matrix, and \bar c the mean control
feature vector. With reference log-distance mean \mu and sample SD s:

\begin{aligned} c &= F^Tg,\\ d &= \lVert c-\bar c\rVert_2,\\
\mathrm{GDI} &= 100-10\frac{\log(d)-\mu}{s}. \end{aligned}

Ten points correspond to one SD of the reference log-distance
distribution. This is not a diagnosis or a threshold for clinically
meaningful change. Values are not clipped at 0 or 100. At zero feature
distance, the logarithm is undefined; the result reports an unavailable
score and an explicit status.

``` r

scale <- data.frame(z = seq(-2, 4, length.out = 121))
scale$gdi <- 100 - 10 * scale$z
marks <- data.frame(z = -2:4, gdi = 100 - 10 * (-2:4))
ggplot(scale, aes(z, gdi)) +
  geom_hline(yintercept = 100, colour = "#8b969c", linetype = "dashed") +
  geom_line(colour = gait_colours()[["accent"]], linewidth = 1.1) +
  geom_point(data = marks, colour = "#24699b", size = 2.4) +
  scale_x_continuous(breaks = -2:4) +
  scale_y_continuous(breaks = seq(60, 120, by = 10)) +
  labs(x = "Reference-standardised log distance (SD)", y = "GDI",
    title = "The score's mathematical scale",
    subtitle = "One reference SD farther from the centre lowers the score by ten points",
    caption = "Formula illustration only. No fitted basis, patient data or clinical cutoff is implied.") +
  theme_gait()
```

![The mathematical GDI scale falls by ten points for each
one-standard-deviation increase in reference-standardised log distance.
No patient observations or clinical thresholds are
shown.](gait-deviation-index_files/figure-html/gdi-scale-1.png)

## Fixed inputs and conventions

Each variable contributes 51 samples: 0, 2, …, 100% of a complete gait
cycle. The ordering is variable-major; all phases of pelvic tilt precede
all phases of pelvic obliquity, and so on. The complete input layout is
available without any reference data:

``` r

layout <- gait_gdi_layout()
layout[seq(1, nrow(layout), by = 51), c("variable", "component")]
#> # A tibble: 9 × 2
#>   variable           component
#>   <chr>              <chr>    
#> 1 PelvisAngles       x        
#> 2 PelvisAngles       y        
#> 3 PelvisAngles       z        
#> 4 HipAngles          x        
#> 5 HipAngles          y        
#> 6 HipAngles          z        
#> 7 KneeAngles         x        
#> 8 AnkleAngles        x        
#> 9 FootProgressAngles z
head(layout$key)
#> [1] "PelvisAngles:x:0"  "PelvisAngles:x:2"  "PelvisAngles:x:4" 
#> [4] "PelvisAngles:x:6"  "PelvisAngles:x:8"  "PelvisAngles:x:10"
```

The variables are pelvic tilt, obliquity and rotation; hip flexion,
adduction and rotation; knee flexion; ankle dorsiflexion; and foot
progression. Names and units alone do not ensure compatible anatomical
models, angle signs or side conventions. Establish those from the
original basis documentation and your acquisition/model pipeline before
calculating a score.

`gait_normalise(x, n = 51)` supplies the required grid. Missing values,
deleted phases, duplicate rows and partial sets of variables fail
explicitly. The scoring function does not interpolate, fill gaps or
average cycles. It returns one score per complete side/cycle for one
person, keeping the subsequent study summary separate. Every side/cycle
present in the input must have the complete set, even when a group
contains only unrelated signals; filter to the intended side/cycles
before scoring.

## Register and verify a reference

The following is a template for an externally prepared reference. This
calculation is omitted here because neither the original coefficients
nor the control data are supplied with the package.

``` r

# Prepared outside the package from an identified original source:
reference_inputs <- readRDS("my-verified-original-gdi-inputs.rds")

# basis: 459 x 15; row names = layout$key; column names = f1, ..., f15.
# control_mean: 15 coefficients named f1, ..., f15.
# verification$kinematics: 459 x case, with layout row keys and named cases.
# verification$gdi: independent full-precision scores with matching case names.
reference <- gait_gdi_reference(
  basis = reference_inputs$basis,
  control_mean = reference_inputs$control_mean,
  control_log_mean = reference_inputs$control_log_mean,
  control_log_sd = reference_inputs$control_log_sd,
  provenance = list(
    basis = reference_inputs$basis_source,
    controls = reference_inputs$control_population_and_weighting,
    verification = reference_inputs$independent_calculator_and_version),
  verification = reference_inputs$verification)

curves <- gait_normalise(trial, n = 51)
scores <- gait_deviation_index(curves, reference, unit = "deg")
scores
```

At least two independent verification cases with distinct scores are
required. The constructor checks ordering, orthonormality and absolute
score agreement within `1e-8` by default. It retains the verification
curves and repeats those checks when scoring; a reference object can
therefore contain caller-supplied person-level data. Its provenance must
describe the basis source, control population and weighting, and
independent verification source. Merely renaming the rows of an
unrelated basis does not make it compatible.

Control weighting matters. Repeating each person’s identical curve as
two sides leaves the mean unchanged but changes a sample SD. A control
reference must define its independent units and retain its original
construction; do not pool duplicated people, sides or cycles implicitly.

## Verification and limits

The implementation was independently checked against all 17 available
subject-side outputs in Baker’s GDI-GPS calculator version 3.2, using
its original Gillette basis and control reference supplied outside the
repository. Maximum absolute discrepancy was below 4\times10^{-14} score
units. Its 38 independent control curves also reproduced the supplied
reference moments. The workbook, original coefficients and person-level
curves are not included.

The supplied tests use deliberately constructed coordinate vectors for
which distances and scores are known algebraically. They verify
ordering, projection, logarithmic scaling, separate side/cycle handling,
missingness, unit declarations and rejection of inconsistent reference
inputs. Those artificial vectors are not offered as a GDI reference.
Numerical reproduction is distinct from clinical validation or
measurement equivalence across acquisition systems.
