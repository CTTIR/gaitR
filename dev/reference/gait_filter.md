# Low-pass filter trajectories without phase shift

Applies a second-order Butterworth low-pass filter forwards and
backwards (a fourth-order zero-lag filter). The cut-off is corrected for
the double pass as described by Winter (2009), so `cutoff` is the -3 dB
frequency of the combined filter. Signals are padded by reflection at
both ends to limit edge effects. Runs of valid samples separated by gaps
are filtered separately; runs shorter than `min_run` samples are left
unchanged.

## Usage

``` r
gait_filter(x, cutoff = 6, points = NULL, signals = FALSE, min_run = 15L)
```

## Arguments

- x:

  A `gait_trial`.

- cutoff:

  Cut-off frequency in Hz. Typical values: 6 Hz for walking marker data,
  10-15 Hz for running; see
  [`gait_residual_cutoff()`](https://cttir.github.io/gaitR/dev/reference/gait_residual_cutoff.md).

- points:

  Point names to filter; by default markers, virtual points and
  keypoints.

- signals:

  Also filter scalar signals.

- min_run:

  Shortest run of valid samples that is filtered.

## Value

The modified `gait_trial`.

## References

Winter DA (2009). *Biomechanics and Motor Control of Human Movement*.
4th ed. Wiley.
[doi:10.1002/9780470549148](https://doi.org/10.1002/9780470549148)

## Examples

``` r
tr <- gait_simulate(n_strides = 3, noise = 2)
tr_f <- gait_filter(tr, cutoff = 6)
```
