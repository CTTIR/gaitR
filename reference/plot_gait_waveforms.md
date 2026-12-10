# Plot aligned waveforms and their difference

Plot aligned waveforms and their difference

## Usage

``` r
plot_gait_waveforms(x)
```

## Arguments

- x:

  Output of
  [`gait_compare_waveforms()`](https://cttir.github.io/gaitR/reference/gait_compare_waveforms.md).

## Value

A ggplot object with the input curves and a separate difference panel.
Missing intervals remain interrupted. No normative or inferential bands
are inferred from the two input curves.
