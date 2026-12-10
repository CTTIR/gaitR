# Plot intraclass correlation estimates and uncertainty

Plot intraclass correlation estimates and uncertainty

## Usage

``` r
plot_gait_reliability(x)
```

## Arguments

- x:

  One or more rows from
  [`gait_reliability()`](https://cttir.github.io/gaitR/reference/gait_reliability.md),
  combined with [`rbind()`](https://rdrr.io/r/base/cbind.html).

## Value

A ggplot object. No qualitative reliability cut-offs are imposed.

## Examples

``` r
m <- cbind(c(1, 2, 4, 5), c(1.2, 2.1, 3.8, 5.3))
plot_gait_reliability(gait_reliability(m))
```
