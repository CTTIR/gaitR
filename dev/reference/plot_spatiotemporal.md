# Plot spatiotemporal parameters

Shows per-cycle values of selected parameters by side, as box plots with
the single cycles. With a `group` column in `st` (for example after
binding the results of several people), groups are shown side by side.

## Usage

``` r
plot_spatiotemporal(
  st,
  parameters = c("speed", "cadence", "stride_length", "step_length", "stance_pct",
    "double_support_pct"),
  ncol = 3
)
```

## Arguments

- st:

  Output of
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md),
  optionally with a `group` column.

- parameters:

  Parameters to show.

- ncol:

  Number of panel columns.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
plot_spatiotemporal(gait_spatiotemporal(tr))
```
