# Plot spatiotemporal parameters

Shows per-cycle values of selected parameters by side.

## Usage

``` r
plot_spatiotemporal(
  st,
  parameters = c("speed", "cadence", "stride_length", "step_length", "stance_pct",
    "double_support_pct")
)
```

## Arguments

- st:

  Output of
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md).

- parameters:

  Parameters to show.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
plot_spatiotemporal(gait_spatiotemporal(tr))
```
