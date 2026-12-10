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
gait_profile_score(data, reference, variables = NULL)
```

## Arguments

- data:

  Output of
  [`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md)
  for one person.

- reference:

  A
  [`gait_reference()`](https://cttir.github.io/gaitR/dev/reference/gait_reference.md)
  with pooled sides.

- variables:

  A data frame with columns `variable` (without side) and `component`;
  default the nine standard variables.

## Value

A tibble with one row per side and variable (`gvs`), plus rows
`variable = "GPS"` per side and for both sides together.

## Details

The standard set has nine variables per side: pelvic tilt, obliquity and
rotation, hip flexion, abduction and rotation, knee flexion, ankle
dorsiflexion and foot progression ('Plug-in Gait' names). Variables
missing in the data or the reference are left out and reported in the
attribute `missing`. The overall score (`side = "both"`) counts the
pelvis once, as in Baker's GDI-GPS calculator: the 9 variables of the
left side and the 6 hip, knee, ankle and foot variables of the right
side. The values depend on the reference, so compare scores only when
they come from the same reference.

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
gait_profile_score(nd, ref)
#> # A tibble: 11 × 5
#>    side  variable   component label                      gvs
#>    <chr> <chr>      <chr>     <chr>                    <dbl>
#>  1 left  HipAngles  x         Hip flexion/extension   0.0143
#>  2 right HipAngles  x         Hip flexion/extension   6.10  
#>  3 left  HipAngles  y         Hip ab/adduction        0     
#>  4 right HipAngles  y         Hip ab/adduction        0     
#>  5 left  HipAngles  z         Hip rotation            0     
#>  6 right HipAngles  z         Hip rotation            0     
#>  7 left  KneeAngles x         Knee flexion/extension  0.0215
#>  8 right KneeAngles x         Knee flexion/extension 14.3   
#>  9 left  GPS        NA        Gait Profile Score      0.0129
#> 10 right GPS        NA        Gait Profile Score      7.78  
#> 11 both  GPS        NA        Gait Profile Score      5.50  
```
