# Getting started with gaitR

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

gaitR takes gait data from a file to gait events, gait cycles,
spatiotemporal parameters and graphics. This vignette follows one trial
through the whole chain.

``` r

library(gaitR)
```

## Read a trial

[`gait_read()`](https://cttir.github.io/gaitR/reference/gait_read.md)
chooses a reader from the file. The example is a simulated walking trial
in C3D format with ‘Plug-in Gait’ markers, joint angles and gait events.

``` r

path <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
trial <- gait_read(path)
trial
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: angle 6, marker 12
#> Events: left foot_off 4, left foot_strike 4, right foot_off 4, right foot_strike 4
#> Meta: system = gaitR 0.1.0
```

A `gait_trial` holds points as an array of frames by points by
coordinates, scalar signals, analog channels, events and cycles,
together with units, sampling rates and a processing log.

``` r

gait_point_names(trial)
#>  [1] "LASI"         "RASI"         "LPSI"         "RPSI"         "LKNE"        
#>  [6] "RKNE"         "LANK"         "RANK"         "LHEE"         "RHEE"        
#> [11] "LTOE"         "RTOE"         "LHipAngles"   "RHipAngles"   "LKneeAngles" 
#> [16] "RKneeAngles"  "LAnkleAngles" "RAnkleAngles"
head(gait_point(trial, "LHEE"))
#>              x        y        z
#> [1,] -220.1010 59.57347 29.40100
#> [2,] -219.6105 60.03341 29.55511
#> [3,] -220.3531 59.96818 30.45607
#> [4,] -220.1433 60.44698 29.90413
#> [5,] -219.2209 60.00305 30.02436
#> [6,] -219.6680 59.77279 29.53334
trial$events
#> # A tibble: 16 × 6
#>    side  type         time frame source method
#>    <chr> <chr>       <dbl> <int> <chr>  <chr> 
#>  1 right foot_off    0.111    12 file   c3d   
#>  2 right foot_strike 0.556    57 file   c3d   
#>  3 left  foot_off    0.667    68 file   c3d   
#>  4 left  foot_strike 1.11    112 file   c3d   
#>  5 right foot_off    1.22    123 file   c3d   
#>  6 right foot_strike 1.67    168 file   c3d   
#>  7 left  foot_off    1.78    179 file   c3d   
#>  8 left  foot_strike 2.22    223 file   c3d   
#>  9 right foot_off    2.33    234 file   c3d   
#> 10 right foot_strike 2.78    279 file   c3d   
#> 11 left  foot_off    2.89    290 file   c3d   
#> 12 left  foot_strike 3.33    334 file   c3d   
#> 13 right foot_off    3.44    345 file   c3d   
#> 14 right foot_strike 3.89    390 file   c3d   
#> 15 left  foot_off    4       401 file   c3d   
#> 16 left  foot_strike 4.44    445 file   c3d
```

## Filter

Marker trajectories are usually low-pass filtered before events and
parameters are computed.
[`gait_residual_cutoff()`](https://cttir.github.io/gaitR/reference/gait_residual_cutoff.md)
applies Winter’s residual analysis to suggest a cutoff;
[`gait_filter()`](https://cttir.github.io/gaitR/reference/gait_filter.md)
applies a zero-lag Butterworth filter. The cutoff is corrected for the
two passes of the filter, so the stated cutoff is the effective one.

``` r

gait_residual_cutoff(trial, points = c("LHEE", "RHEE", "LTOE", "RTOE"))
#> $cutoff
#> [1] 8.5
#> 
#> $noise_level
#> [1] 0.8437556
#> 
#> $table
#> # A tibble: 39 × 2
#>    cutoff residual
#>     <dbl>    <dbl>
#>  1    1      40.5 
#>  2    1.5    18.3 
#>  3    2      10.0 
#>  4    2.5     6.60
#>  5    3       4.76
#>  6    3.5     3.59
#>  7    4       2.82
#>  8    4.5     2.28
#>  9    5       1.89
#> 10    5.5     1.60
#> # ℹ 29 more rows
trial <- gait_filter(trial, cutoff = 6)
```

## Detect gait events

[`gait_detect_events()`](https://cttir.github.io/gaitR/reference/gait_detect_events.md)
finds walking passes, removes turns and detects foot strike and foot
off. The default method of Zeni et al. (2008) uses the position of heel
and toe relative to the pelvis along the walking direction and works for
marker-based and markerless data alike.

``` r

trial <- gait_detect_events(trial, method = "zeni")
plot_gait_events(trial)
```

![](gaitR_files/figure-html/events-1.png)

Events read from the file are kept (`source = "file"`), so the detection
can be checked against them:

``` r

ev <- trial$events
ev[ev$type == "foot_strike", c("side", "time", "source")]
#> # A tibble: 15 × 3
#>    side   time source   
#>    <chr> <dbl> <chr>    
#>  1 right 0.549 algorithm
#>  2 right 0.556 file     
#>  3 left  1.10  algorithm
#>  4 left  1.11  file     
#>  5 right 1.66  algorithm
#>  6 right 1.67  file     
#>  7 left  2.22  algorithm
#>  8 left  2.22  file     
#>  9 right 2.77  algorithm
#> 10 right 2.78  file     
#> 11 left  3.33  algorithm
#> 12 left  3.33  file     
#> 13 right 3.88  algorithm
#> 14 right 3.89  file     
#> 15 left  4.44  file
```

## Gait cycles and parameters

``` r

trial <- gait_cycles(trial)
trial$cycles
#> # A tibble: 5 × 9
#>   side  cycle start_time end_time foot_off_time opposite_foot_off_time
#>   <chr> <int>      <dbl>    <dbl>         <dbl>                  <dbl>
#> 1 left      1      1.10      2.22          1.78                  1.23 
#> 2 left      2      2.22      3.33          2.90                  2.34 
#> 3 right     1      0.549     1.66          1.23                  0.673
#> 4 right     2      1.66      2.77          2.34                  1.78 
#> 5 right     3      2.77      3.88          3.45                  2.90 
#> # ℹ 3 more variables: opposite_foot_strike_time <dbl>, valid <lgl>,
#> #   reason <chr>
st <- gait_spatiotemporal(trial)
gait_spatiotemporal_summary(st)
#> # A tibble: 30 × 7
#>    parameter   side      n    mean        sd      cv symmetry_index
#>    <chr>       <chr> <int>   <dbl>     <dbl>   <dbl>          <dbl>
#>  1 stride_time left      2   1.11  0.000369  0.0332        NA      
#>  2 stride_time right     3   1.11  0.0000331 0.00298       NA      
#>  3 stride_time both      5   1.11  0.000193  0.0174         0.00837
#>  4 step_time   left      2   0.555 0.000123  0.0221        NA      
#>  5 step_time   right     2   0.556 0.000140  0.0252        NA      
#>  6 step_time   both      4   0.556 0.000154  0.0277        -0.0342 
#>  7 cadence     left      2 108.    0.0359    0.0332        NA      
#>  8 cadence     right     3 108.    0.00322   0.00298       NA      
#>  9 cadence     both      5 108.    0.0188    0.0174        -0.00837
#> 10 stance_pct  left      2  61.2   0.00613   0.0100        NA      
#> # ℹ 20 more rows
```

``` r

plot_spatiotemporal(st)
```

![](gaitR_files/figure-html/st-plot-1.png)

## Curves over the gait cycle

[`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md)
resamples each cycle to 101 points (0 to 100 %).

``` r

curves <- gait_normalise(trial, variables = c("LHipAngles", "RHipAngles",
                                              "LKneeAngles", "RKneeAngles",
                                              "LAnkleAngles", "RAnkleAngles"))
plot_gait_curves(curves, x = trial)
```

![](gaitR_files/figure-html/curves-1.png)

A normative band can be added with `reference`, a data frame with
`variable`, `percent`, `mean` and `sd`.

## Document what was done

``` r

gait_history(trial)
#> # A tibble: 5 × 3
#>   step          details                                      when               
#>   <chr>         <chr>                                        <dttm>             
#> 1 create        source = /home/runner/work/_temp/Library/ga… 2026-12-10 08:47:52
#> 2 read_c3d      engine = r, format = intel, frames = 451, p… 2026-12-10 08:47:52
#> 3 filter        Butterworth low-pass, 2nd order dual pass, … 2026-12-10 08:47:52
#> 4 detect_events method = zeni, sides = left/right, events =… 2026-12-10 08:47:52
#> 5 cycles        source = algorithm, cycles = 5, valid = 5    2026-12-10 08:47:53
```

## Simulated gait

[`gait_simulate()`](https://cttir.github.io/gaitR/reference/gait_simulate.md)
produces trials with known event times and parameters (`trial$truth`).
They are useful to test a pipeline before it is applied to patients:

``` r

sim <- gait_simulate(n_strides = 6, speed = 1.1, asymmetry = 0.1, noise = 0.5, seed = 1)
sim <- gait_cycles(gait_detect_events(gait_filter(sim, 6)))
sim$truth$parameters$speed
#> [1] 1.1
mean(gait_spatiotemporal(sim)$speed, na.rm = TRUE)
#> [1] 1.100059
```

## References

Winter DA (2009). *Biomechanics and Motor Control of Human Movement*,
4th ed. Wiley. <doi:10.1002/9780470549148>

Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
determining gait events during treadmill and overground walking using
kinematic data. *Gait & Posture* 27(4):710-714.
<doi:10.1016/j.gaitpost.2007.07.007>

O’Connor CM, Thorpe SK, O’Malley MJ, Vaughan CL (2007). Automatic
detection of gait events using kinematic data. *Gait & Posture*
25(3):469-474. <doi:10.1016/j.gaitpost.2006.05.016>
