# Organise trials by participant and visit

Keeps the recordings and their study identifiers together without
changing their processing. Trial identifiers are unique; participant and
visit labels may repeat across trials. Use coded identifiers when
sharing a study.

## Usage

``` r
gait_study(trials, metadata)
```

## Arguments

- trials:

  A uniquely named list of validated `gait_trial` objects.

- metadata:

  A data frame with one row per trial and columns `trial_id`, `subject`,
  and `visit`. Additional columns can describe condition or strata.

## Value

A `gait_study` list containing `trials` and metadata in trial order.

## See also

[`gait_study_parameters()`](https://cttir.github.io/gaitR/reference/gait_study_parameters.md),
[`gait_longitudinal()`](https://cttir.github.io/gaitR/reference/gait_longitudinal.md)
