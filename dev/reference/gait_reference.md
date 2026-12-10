# Build a normative reference from gait curves

Pools time-normalised curves of several people into a reference band:
for every variable, component and percent of the cycle, the mean and
standard deviation across people. Each person counts once, whatever the
number of cycles: their cycles are first averaged (the person's mean
curve), so that people with many recorded cycles do not dominate the
band.

## Usage

``` r
gait_reference(..., pool_sides = TRUE, label = NULL, source = NULL)
```

## Arguments

- ...:

  Outputs of
  [`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md),
  one per person, or a single data frame with a `subject` column. A
  named list is also accepted.

- pool_sides:

  Average left and right (`TRUE`, the usual normative band), or keep the
  sides apart.

- label:

  Short description, for example `"healthy adults"`.

- source:

  Where the data come from (citation or DOI).

## Value

A tibble of class `gait_reference` with columns `variable` (without side
prefix, for example `"KneeAngles"`), `component`, (`side`), `percent`,
`mean`, `sd` and `n` (people), and attributes `label`, `source` and
`n_subjects`.

## See also

[`plot_gait_curves()`](https://cttir.github.io/gaitR/dev/reference/plot_gait_curves.md)
to draw the band,
[`gait_profile_score()`](https://cttir.github.io/gaitR/dev/reference/gait_profile_score.md)
to compare a person with it.

## Examples

``` r
people <- lapply(1:4, function(i) {
  tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 4, seed = i,
                                                     speed = 1.2 + i / 20)))
  gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
})
ref <- gait_reference(people, label = "simulated")
ref
#> <gait_reference> simulated 
#> People: 4  Variables: KneeAngles 
```
