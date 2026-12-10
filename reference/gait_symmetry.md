# Describe bilateral symmetry with explicit direction and domains

Computes one row per explicitly paired left/right scalar outcome. No
pairing, cycle averaging, or selection of a preferred limb is inferred.
Values must measure the same nonnegative ratio-scale quantity in the
same units, such as stride time or length. Signed joint angles and
arbitrary-zero scales are outside this API's domain; adding a constant
can change these ratios.

## Usage

``` r
gait_symmetry(left, right, unit = "")
```

## Arguments

- left, right:

  Matched real numeric vectors of nonnegative measurements.

- unit:

  Unit label for the original values and the raw difference.

## Value

A tibble with inputs, raw left-minus-right difference, signed and
absolute symmetry index, ratio, log ratio, and a per-pair status.

## Details

The signed symmetry index is `200 * (left - right) / (left + right)`,
with its absolute value reported separately. Zero indicates equality;
the signed range for nonnegative inputs is -200 to 200 percent. The
ratio is `left/right`, where one indicates equality. The signed log
ratio is `100 * (log(left) - log(right))`; zero indicates equality and
the measure is unbounded. Positive signed indices/log ratios mean larger
left values. Definitions and direction are explicit because symmetry
conventions vary.

Missing pairs remain missing. An all-zero pair has undefined relative
symmetry; a zero right denominator makes the ratio undefined, and either
zero makes the log ratio undefined. These cases are flagged rather than
silently labelled symmetric. No clinical cutoffs or uncertainty
estimates are implied. These are descriptive transformations, not an
instrument score.

## References

Robinson RO, Herzog W, Nigg BM (1987). Use of force platform variables
to quantify the effects of chiropractic manipulation on gait symmetry.
Journal of Manipulative and Physiological Therapeutics 10:172–176.

## Examples

``` r
gait_symmetry(c(1, 1.2, 0), c(1, 1, 0), unit = "s")
#> # A tibble: 3 × 9
#>    left right unit  difference symmetry_index absolute_symmetry_index ratio
#>   <dbl> <dbl> <chr>      <dbl>          <dbl>                   <dbl> <dbl>
#> 1   1       1 s            0              0                       0     1  
#> 2   1.2     1 s            0.2           18.2                    18.2   1.2
#> 3   0       0 s            0             NA                      NA    NA  
#> # ℹ 2 more variables: log_ratio <dbl>, status <chr>
```
