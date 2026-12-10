# Plot variables over the gait cycle

Draws time-normalised curves (from
[`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md))
per side: the mean over cycles as a thick line, the cycle-to-cycle
variability as a band (mean +/- SD) and, optionally, the single cycles
as thin lines. A normative reference can be shown as a grey band, and
mean foot off per side as a dashed line. 'Plug-in Gait' variables get
clinical panel titles (for example "Knee flexion/extension") and units.
Left mean curves are solid and right mean curves dashed. Phases
unavailable in every cycle remain gaps; available cycles alone
contribute at other phases.

## Usage

``` r
plot_gait_curves(
  data,
  variables = NULL,
  component = "x",
  reference = NULL,
  x = NULL,
  cycles = FALSE,
  band = TRUE,
  ncol = NULL
)
```

## Arguments

- data:

  Output of
  [`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md).

- variables:

  Variables to show (default: all in `data`), in panel order.

- component:

  Component to show (`"x"` is the sagittal plane for 'Plug-in Gait'
  angles).

- reference:

  Optional data frame with columns `variable`, `percent`, `mean`, `sd`
  (and optionally `component`) for a normative band, for example from
  [`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md).

- x:

  A `gait_trial` to mark mean foot off per side (optional).

- cycles:

  Show single cycles as thin lines.

- band:

  Show the cycle-to-cycle variability (mean +/- SD) per side.

- ncol:

  Number of panel columns.

## Value

A 'ggplot2' object.

## Examples

``` r
tr <- gait_cycles(gait_detect_events(gait_simulate(n_strides = 6)))
nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
plot_gait_curves(nd, x = tr)
```
