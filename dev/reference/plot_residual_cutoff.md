# Plot a residual analysis for the filter cut-off

Shows the residual between raw and filtered trajectories against the
cut-off frequency (Winter 2009), with the fitted noise line and the
chosen cut-off from
[`gait_residual_cutoff()`](https://cttir.github.io/gaitR/dev/reference/gait_residual_cutoff.md).

## Usage

``` r
plot_residual_cutoff(r)
```

## Arguments

- r:

  Output of
  [`gait_residual_cutoff()`](https://cttir.github.io/gaitR/dev/reference/gait_residual_cutoff.md).

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_simulate(n_strides = 4, noise = 1.5, seed = 1)
plot_residual_cutoff(gait_residual_cutoff(tr))
```
