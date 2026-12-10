# Plot variables over the gait cycle

Draws time-normalised curves (from
[`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md))
per side: thin lines for single cycles and a thick line for the mean,
optionally with a reference band (mean +/- SD), and a vertical line at
mean foot off.

## Usage

``` r
plot_gait_curves(
  data,
  variables = NULL,
  component = "x",
  reference = NULL,
  x = NULL,
  cycles = TRUE
)
```

## Arguments

- data:

  Output of
  [`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md).

- variables:

  Variables to show (default: all in `data`).

- component:

  Component to show (`"x"` is the sagittal plane for 'Plug-in Gait'
  angles).

- reference:

  Optional data frame with columns `variable`, `percent`, `mean`, `sd`
  (and optionally `component`) for a normative band.

- x:

  A `gait_trial` to mark mean foot off per side (optional).

- cycles:

  Show single cycles as thin lines.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
plot_gait_curves(nd, x = tr)
```
