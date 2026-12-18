# Getting started with gaitR

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

The analysis of a single trial in gaitR is described from file import to
the identification of gait events and gait cycles, the assessment of
spatiotemporal parameters and their graphical representation.

``` r

library(gaitR)
source("figure-recipes.R")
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

## See what processing changes

``` r

.article_qc()
```

![Three aligned heel-height traces: raw noisy data with short and long
gaps, short-gap filling, and zero-lag filtering. The long gap remains
missing.](gaitR_files/figure-html/processing-qc-1.png)

The 6-frame gap is filled; the 21-frame gap stays missing. Filtering
operates on contiguous valid runs. A smooth-looking curve is not
evidence that a long gap was observed, and rejected cycles remain
visible in `trial$cycles`.

## Detect gait events

[`gait_detect_events()`](https://cttir.github.io/gaitR/reference/gait_detect_events.md)
finds walking passes, removes turns and detects foot strike and foot
off. The default method finds foot strike when the heel slows below a
fraction of the walking speed and foot off with the method of Zeni et
al. (2008), which uses the position of the toe relative to the pelvis.
Both accept marker-based and suitably mapped keypoint data. Agreement
depends on the event definition, population and recording system; the
validation article reports the dataset-specific results.
`method = "zeni"` and `method = "oconnor"` are available for comparison.

``` r

trial <- gait_detect_events(trial)
plot_gait_events(trial)
```

![Detected events and file reference annotations on the heel
trajectories of a simulated walk.](gaitR_files/figure-html/events-1.png)

Events read from the file are kept (`source = "file"`), so the detection
can be checked against them:

``` r

ev <- trial$events
ev[ev$type == "foot_strike", c("side", "time", "source")]
#> # A tibble: 15 × 3
#>    side   time source   
#>    <chr> <dbl> <chr>    
#>  1 right 0.556 file     
#>  2 right 0.576 algorithm
#>  3 left  1.11  file     
#>  4 left  1.13  algorithm
#>  5 right 1.67  file     
#>  6 right 1.69  algorithm
#>  7 left  2.22  file     
#>  8 left  2.24  algorithm
#>  9 right 2.78  file     
#> 10 right 2.80  algorithm
#> 11 left  3.33  file     
#> 12 left  3.35  algorithm
#> 13 right 3.89  file     
#> 14 right 3.91  algorithm
#> 15 left  4.44  file
```

## Gait cycles and parameters

For a real recorded contact, compare heel slowing with a force-plate
event. The two definitions need not coincide exactly. Positive timing
error means the detected event is later than the reference:

``` r

.article_event_anatomy()
```

![Aligned heel-velocity and single-plate force traces around one
recorded foot strike. Solid and dashed vertical lines distinguish
detection and plate reference, and the 20-newton contact threshold is
shown.](gaitR_files/figure-html/event-anatomy-1.png)

``` r

trial <- gait_cycles(trial)
trial$cycles
#> # A tibble: 5 × 10
#>   side  cycle start_time end_time foot_off_time opposite_foot_off_time
#>   <chr> <int>      <dbl>    <dbl>         <dbl>                  <dbl>
#> 1 left      1      1.13      2.24          1.78                  1.23 
#> 2 left      2      2.24      3.35          2.90                  2.34 
#> 3 right     1      0.576     1.69          1.23                  0.673
#> 4 right     2      1.69      2.80          2.34                  1.78 
#> 5 right     3      2.80      3.91          3.45                  2.90 
#> # ℹ 4 more variables: opposite_foot_strike_time <dbl>, valid <lgl>,
#> #   reason <chr>, source <chr>
st <- gait_spatiotemporal(trial)
gait_spatiotemporal_summary(st)
#> # A tibble: 30 × 7
#>    parameter   side      n    mean       sd      cv symmetry_index
#>    <chr>       <chr> <int>   <dbl>    <dbl>   <dbl>          <dbl>
#>  1 stride_time left      2   1.11  0.000130 0.0117         NA     
#>  2 stride_time right     3   1.11  0.000304 0.0273         NA     
#>  3 stride_time both      5   1.11  0.000248 0.0223          0.0175
#>  4 step_time   left      2   0.555 0.000115 0.0207         NA     
#>  5 step_time   right     2   0.556 0.000307 0.0553         NA     
#>  6 step_time   both      4   0.555 0.000256 0.0461         -0.0537
#>  7 cadence     left      2 108.    0.0126   0.0117         NA     
#>  8 cadence     right     3 108.    0.0295   0.0273         NA     
#>  9 cadence     both      5 108.    0.0241   0.0224         -0.0175
#> 10 stance_pct  left      2  58.8   0.00428  0.00728        NA     
#> # ℹ 20 more rows
```

``` r

plot_spatiotemporal(st)
```

![Per-cycle spatiotemporal measurements for the simulated walk,
separated by anatomical side.](gaitR_files/figure-html/st-plot-1.png)

## Curves over the gait cycle

[`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md)
resamples each cycle to 101 points (0 to 100 %).

``` r

curves <- gait_normalise(trial, variables = c("LHipAngles", "RHipAngles",
                                              "LKneeAngles", "RKneeAngles",
                                              "LAnkleAngles", "RAnkleAngles"))
plot_gait_curves(curves, x = trial)
```

![Hip, knee and ankle curves over the gait cycle, with left and right
cycle variability.](gaitR_files/figure-html/curves-1.png)

A normative band can be added with `reference`, a data frame with
`variable`, `percent`, `mean` and `sd`.

## Document what was done

``` r

gait_history(trial)
#> # A tibble: 5 × 3
#>   step          details                                      when               
#>   <chr>         <chr>                                        <dttm>             
#> 1 create        source = walk_sim.c3d                        2026-12-18 17:57:59
#> 2 read_c3d      engine = r, format = intel, frames = 451, p… 2026-12-18 17:57:59
#> 3 filter        Butterworth low-pass, 2nd order dual pass, … 2026-12-18 17:57:59
#> 4 detect_events method = velocity, sides = left/right, even… 2026-12-18 17:58:01
#> 5 cycles        source = algorithm, cycles = 5, valid = 5    2026-12-18 17:58:02
```

## See it in three dimensions

Full-body markers and force plates allow a three-dimensional
representation of the walk, including the ground reaction force under
the feet:

``` r

healthy <- gait_events_forceplate(vancriekinge_trials$healthy_1)
plot_skeleton_3d(healthy, time = 3.3)
```

![Recorded full-body markers and model joint centres with a force vector
at 3.30 seconds.](gaitR_files/figure-html/skeleton-1.png)

## Where to go next

The *Deep dive* articles take each part further:

- [`vignette("showcase")`](https://cttir.github.io/gaitR/articles/showcase.md):
  a worked example comparing an able-bodied adult with a person after
  stroke, from markers to the Gait Profile Score.
- [`vignette("reconstruction-3d")`](https://cttir.github.io/gaitR/articles/reconstruction-3d.md):
  the three-dimensional reconstruction in stages, from one instant to an
  animation seen from three sides.
- [`vignette("validation")`](https://cttir.github.io/gaitR/articles/validation.md):
  how the event methods and the force plate processing work and how they
  compare with open reference datasets and explicit trial accounting.
- [`vignette("python")`](https://cttir.github.io/gaitR/articles/python.md):
  using gaitR from Python.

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
#> [1] 1.099911
```

## References

Winter DA (2009). *Biomechanics and Motor Control of Human Movement*,
4th ed. Wiley. <https://doi.org/10.1002/9780470549148>

Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
determining gait events during treadmill and overground walking using
kinematic data. *Gait & Posture* 27(4):710-714.
<https://doi.org/10.1016/j.gaitpost.2007.07.007>

O’Connor CM, Thorpe SK, O’Malley MJ, Vaughan CL (2007). Automatic
detection of gait events using kinematic data. *Gait & Posture*
25(3):469-474. <https://doi.org/10.1016/j.gaitpost.2006.05.016>
