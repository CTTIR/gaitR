# Choose a filter cut-off by residual analysis

Implements the residual analysis of Winter (2009): the root mean square
residual between raw and filtered signal is computed over a range of
cut-off frequencies; a straight line fitted to the high-frequency part
(where the residual is noise) is extrapolated to 0 Hz, and the cut-off
is the frequency at which the residual curve reaches this noise level.

## Usage

``` r
gait_residual_cutoff(
  x,
  points = NULL,
  cutoffs = seq(1, 20, by = 0.5),
  fit_from = NULL
)
```

## Arguments

- x:

  A `gait_trial`.

- points:

  Points to analyse (default: all markers); the residual is averaged
  over points and components.

- cutoffs:

  Candidate cut-off frequencies in Hz.

- fit_from:

  Lowest frequency of the linear noise fit (default: the upper half of
  `cutoffs`).

## Value

A list with `cutoff` (Hz) and `table` (cut-off and residual).

## Examples

``` r
tr <- gait_simulate(n_strides = 4, noise = 1.5)
gait_residual_cutoff(tr)$cutoff
#> [1] 7.5
```
