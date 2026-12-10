# Extract study outcomes while retaining trial identity

Calls
[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
on each processed trial. Events and cycles must already exist; the
function does not choose a detection method or silently discard a
failing recording. Each finite or missing cycle-level value retains its
participant, visit, trial, side, cycle and unit.

## Usage

``` r
gait_study_parameters(x, ...)
```

## Arguments

- x:

  A
  [`gait_study()`](https://cttir.github.io/gaitR/reference/gait_study.md).

- ...:

  Additional arguments passed to
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md).

## Value

A long tibble with columns from the study metadata and `side`, `cycle`,
`parameter`, `unit`, `value` and `start_time`.
