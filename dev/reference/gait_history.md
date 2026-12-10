# Processing history of a trial

Every reader and processing function records what it did. The log makes
a processed trial reproducible and can be reported in a methods section.

## Usage

``` r
gait_history(x)
```

## Arguments

- x:

  A `gait_trial`.

## Value

A tibble with columns `step`, `details` and `when`.

## Examples

``` r
tr <- gait_filter(gait_simulate(n_strides = 3), cutoff = 6)
gait_history(tr)
#> # A tibble: 3 × 3
#>   step     details                                           when               
#>   <chr>    <chr>                                             <dttm>             
#> 1 create   source = simulation                               2026-12-10 13:56:29
#> 2 simulate strides = 3, passes = 1, speed = 1.3, cadence = … 2026-12-10 13:56:29
#> 3 filter   Butterworth low-pass, 2nd order dual pass, cutof… 2026-12-10 13:56:29
```
