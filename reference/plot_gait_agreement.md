# Plot agreement and its estimated uncertainty

Plot agreement and its estimated uncertainty

## Usage

``` r
plot_gait_agreement(x, unit = "", show_ci = TRUE)
```

## Arguments

- x:

  Output of
  [`gait_agreement()`](https://cttir.github.io/gaitR/reference/gait_agreement.md).

- unit:

  Unit label for both methods, for example `"m/s"` or `"ms"`.

- show_ci:

  Draw bands showing uncertainty in the bias and limit estimates.

## Value

A ggplot object. Points represent individual pairs, including repeated
pairs; the caption gives the number of independent participants.
