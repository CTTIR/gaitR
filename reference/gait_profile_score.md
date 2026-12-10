# Gait Profile Score and Gait Variable Scores

Summarises how far a person's kinematics are from a normative reference.
The Gait Variable Score (GVS) of a variable is the root mean square
difference, over the gait cycle, between the person's mean curve and the
reference mean; the Gait Profile Score (GPS) is the root mean square of
the GVS over the kinematic variables (Baker et al. 2009,
[doi:10.1016/j.gaitpost.2009.05.020](https://doi.org/10.1016/j.gaitpost.2009.05.020)
). Both are in degrees.

## Usage

``` r
gait_profile_score(data, reference, variables = NULL, allow_partial = FALSE)
```

## Arguments

- data:

  Output of
  [`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md)
  for one person.

- reference:

  A
  [`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md)
  with pooled sides.

- variables:

  A data frame with columns `variable` (without side) and `component`;
  default the nine standard variables.

- allow_partial:

  Allow an incomplete set of variables. Partial aggregate rows are named
  `partial_GPS`, never `GPS`. Missing intervals or incomplete cycle
  coverage exclude the affected variable; they are not extrapolated.

## Value

A tibble with one row per side and variable (`gvs`), plus complete
`variable = "GPS"` or explicitly partial aggregate rows. A bilateral
profile also includes `side = "both"`. Custom variable sets are labelled
`custom_score` and are not a standard GPS.

## Details

The standard set has nine variables per side: pelvic tilt, obliquity and
rotation, hip flexion, abduction and rotation, knee flexion, ankle
dorsiflexion and foot progression ('Plug-in Gait' names). Variables
missing in the data or the reference cause an error by default. Set
`allow_partial = TRUE` to obtain explicitly labelled partial scores; the
ordinary columns `n_variables`, `n_expected`, `complete` and `missing`
describe their completeness. Entirely absent sides are not scored. A
unilateral standard profile still requires all nine variables. The
overall score (`side = "both"`) counts the pelvis once, as in Baker's
GDI-GPS calculator: the 9 variables of the left side and the 6 hip,
knee, ankle and foot variables of the right side. The values depend on
the reference, so compare scores only when they come from the same
reference.

## Examples

``` r
people <- lapply(1:4, function(i) {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, seed = i)))
  gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
                                   "LHipAngles", "RHipAngles"))
})
ref <- gait_reference(people)
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, asymmetry = 0.2)))
nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles",
                                       "LHipAngles", "RHipAngles"))
gait_profile_score(nd, ref, allow_partial = TRUE)
#> # A tibble: 11 × 9
#>    side  variable    component label         gvs n_variables n_expected complete
#>    <chr> <chr>       <chr>     <chr>       <dbl>       <int>      <int> <lgl>   
#>  1 left  HipAngles   x         Hip flex…  0.0143           1          1 TRUE    
#>  2 right HipAngles   x         Hip flex…  6.10             1          1 TRUE    
#>  3 left  HipAngles   y         Hip ab/a…  0                1          1 TRUE    
#>  4 right HipAngles   y         Hip ab/a…  0                1          1 TRUE    
#>  5 left  HipAngles   z         Hip rota…  0                1          1 TRUE    
#>  6 right HipAngles   z         Hip rota…  0                1          1 TRUE    
#>  7 left  KneeAngles  x         Knee fle…  0.0215           1          1 TRUE    
#>  8 right KneeAngles  x         Knee fle… 14.3              1          1 TRUE    
#>  9 left  partial_GPS NA        Partial …  0.0129           4          9 FALSE   
#> 10 right partial_GPS NA        Partial …  7.78             4          9 FALSE   
#> 11 both  partial_GPS NA        Partial …  5.50             8         15 FALSE   
#> # ℹ 1 more variable: missing <chr>
```
