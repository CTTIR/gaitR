# Plot the Movement Analysis Profile

Bar chart of the Gait Variable Scores per variable and side, with the
Gait Profile Score in the first panel (Baker et al. 2009). An optional
`group` column (for example after binding the scores of several people)
shows the groups side by side. A dashed line marks the typical GPS of
unimpaired adults reported by Baker et al. (about 5 degrees) for
orientation only.

## Usage

``` r
plot_gait_profile(gps, typical = 5)
```

## Arguments

- gps:

  Output of
  [`gait_profile_score()`](https://cttir.github.io/gaitR/reference/gait_profile_score.md),
  optionally with a `group` column.

- typical:

  Value drawn as orientation line (degrees); `NULL` for none.

## Value

A 'ggplot2' object.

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
plot_gait_profile(gait_profile_score(nd, ref, allow_partial = TRUE))
```
