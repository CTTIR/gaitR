# A tour of gaitR with open data

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

This article walks through what gaitR does with real clinical gait data.
All figures are drawn from data that ship with the package: six walking
trials and a normative reference from the open dataset of Van Criekinge
et al. (2023), which the authors released under CC0 (public domain).
They recorded 138 able-bodied adults aged 21 to 86 years and 50 people
after stroke with a ‘Vicon’ system, the ‘Plug-in Gait’ model and force
plates.

``` r

library(gaitR)
names(vancriekinge_trials)
#> [1] "healthy_1" "healthy_2" "healthy_3" "stroke_1"  "stroke_2"  "stroke_3"
vancriekinge_trials$stroke_1
#> <gait_trial> lab space, 397 frames at 100 Hz (3.97 s)
#> Points: marker 69
#> Analogs: 24 channels at 1000 Hz
#> Events: left foot_off 3, left foot_strike 4, right foot_off 4, right foot_strike 3
#> Meta: subject_id = stroke01; trial = 1; condition = stroke; system = Vicon Nexus 2.13.0.138379h; anthropometry = 80 1710
```

The `healthy_*` trials are three walks of one able-bodied adult, the
`stroke_*` trials three walks of one person after stroke who walked at
about 0.8 m/s. `vancriekinge_reference` holds the mean and standard
deviation over the gait cycle of all 138 able-bodied adults, with each
person counted once.

## From markers to gait events

A trial is processed in a few documented steps: gaps in the marker
trajectories are filled, the trajectories are low-pass filtered, and
foot strike and foot off are detected from the heel and toe markers. The
cut-off frequency can be chosen with Winter’s residual analysis.

``` r

st <- vancriekinge_trials$stroke_1
r <- gait_residual_cutoff(gait_fill_gaps(st))
plot_residual_cutoff(r)
```

![](showcase_files/figure-html/residual-1.png)

The residual flattens early here because ‘Vicon Nexus’ had already
filtered the exported trajectories. Each step is logged:

``` r

st <- st |>
  gait_fill_gaps(max_gap = 10) |>
  gait_filter(cutoff = 6) |>
  gait_events_forceplate() |>
  gait_detect_events(method = "velocity")
gait_history(st)[, c("step", "details")]
#> # A tibble: 6 × 2
#>   step              details                                                     
#>   <chr>             <chr>                                                       
#> 1 create            source = Van Criekinge et al. (2023) Sci Data 10:852, doi:1…
#> 2 read_c3d          engine = r, format = intel, frames = 397, points = 192      
#> 3 fill_gaps         method = spline, max_gap = 10, coordinates filled = 126     
#> 4 filter            Butterworth low-pass, 2nd order dual pass, cutoff = 6 Hz, p…
#> 5 events_forceplate threshold = 20 N, clean contacts = 1                        
#> 6 detect_events     method = velocity, sides = left/right, events = 13
```

[`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
derives reference events from clean single-foot contacts on the force
plates; the file also holds the events the dataset’s authors checked by
eye. The plot shows the detected events on the heel trajectories and the
two references as tracks below them:

``` r

plot_gait_events(st)
```

![](showcase_files/figure-html/events-1.png)

[`gait_compare_events()`](https://cttir.github.io/gaitR/dev/reference/gait_compare_events.md)
quantifies the agreement. Over all six trials, the default heel velocity
method agrees with the force plates (five of the six trials have clean
plate contacts):

``` r

cmp <- do.call(rbind, lapply(names(vancriekinge_trials), function(id) {
  x <- vancriekinge_trials[[id]] |>
    gait_fill_gaps() |>
    gait_filter(cutoff = 6) |>
    gait_events_forceplate() |>
    gait_detect_events()
  if (!any(x$events$source == "forceplate")) return(NULL)  # no clean plate contact
  out <- gait_compare_events(x, reference = "forceplate")
  out$trial <- id
  out
}))
data.frame(event = c("foot strike", "foot off"),
           n = c(sum(cmp$type == "foot_strike"), sum(cmp$type == "foot_off")),
           bias_ms = round(1000 * tapply(cmp$error, cmp$type, mean, na.rm = TRUE)[
             c("foot_strike", "foot_off")], 1),
           mae_ms = round(1000 * tapply(abs(cmp$error), cmp$type, mean, na.rm = TRUE)[
             c("foot_strike", "foot_off")], 1))
#>                   event  n bias_ms mae_ms
#> foot_strike foot strike 11     4.1   12.0
#> foot_off       foot off 12    -3.0    5.7
```

The full validation on more than 10,000 events of four open datasets is
described in the `validation/` folder of the source repository.

## Gait curves against a normative band

The trials are cut into gait cycles and every cycle is time-normalised
to 0-100 %. To use all three trials of a person, the normalised curves
are stacked:

``` r

kinematics <- c("PelvisAngles", "HipAngles", "KneeAngles", "AnkleAngles",
                "FootProgressAngles")
kinetics <- c("HipMoment", "KneeMoment", "AnkleMoment", "HipPower", "KneePower",
              "AnklePower")
person <- function(group, variables) {
  trials <- vancriekinge_trials[startsWith(names(vancriekinge_trials), group)]
  do.call(rbind, lapply(seq_along(trials), function(i) {
    x <- gait_cycles(gait_events_forceplate(trials[[i]]), source = "file")
    d <- gait_normalise(x, variables = paste0(rep(c("L", "R"), each = length(variables)),
                                              variables))
    # moments and powers only from cycles that start on a force plate
    on_plate <- paste(x$cycles$side, x$cycles$cycle)[x$cycles$force_plate %in% TRUE]
    d <- d[!grepl("Moment|Power", d$variable) | paste(d$side, d$cycle) %in% on_plate, ]
    d$cycle <- paste(i, d$cycle)
    d
  }))
}
healthy <- person("healthy", c(kinematics, kinetics))
#> Warning: Unknown or uninitialised column: `force_plate`.
stroke <- person("stroke", c(kinematics, kinetics))
cycles_stroke <- gait_cycles(vancriekinge_trials$stroke_1, source = "file")
```

The sagittal-plane kinematics of the able-bodied adult lie within the
normative band (grey, mean ± SD of 138 adults); the coloured bands show
the person’s own variability between cycles:

``` r

sagittal <- paste0(rep(c("L", "R"), 3), rep(c("HipAngles", "KneeAngles", "AnkleAngles"),
                                            each = 2))
plot_gait_curves(healthy, variables = sagittal, reference = vancriekinge_reference,
                 x = gait_cycles(vancriekinge_trials$healthy_1, source = "file"))
```

![](showcase_files/figure-html/curves-healthy-1.png)

After stroke, the picture changes: the right knee flexes clearly less in
swing than the left, the left hip does not extend fully in terminal
stance, and the left knee stays flexed during stance. The dashed lines
mark foot off:

``` r

plot_gait_curves(stroke, variables = sagittal, reference = vancriekinge_reference,
                 x = cycles_stroke)
```

![](showcase_files/figure-html/curves-stroke-1.png)

The same works in the frontal and transverse planes, and for the joint
moments and powers computed by ‘Plug-in Gait’. Kinetics are only
meaningful while the foot is on a force plate, so
[`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)
marks those cycles in the column `force_plate`; the function above keeps
moments and powers only from them (the reference was built the same
way):

``` r

plot_gait_curves(stroke, variables = c("LPelvisAngles", "RPelvisAngles", "LHipAngles",
                                       "RHipAngles", "LFootProgressAngles",
                                       "RFootProgressAngles"),
                 component = "y", reference = vancriekinge_reference, x = cycles_stroke)
```

![](showcase_files/figure-html/curves-frontal-1.png)

``` r

plot_gait_curves(stroke, variables = paste0(rep(c("L", "R"), 6),
                                            rep(kinetics, each = 2)),
                 reference = vancriekinge_reference, x = cycles_stroke)
```

![](showcase_files/figure-html/curves-kinetics-1.png)

## Gait Profile Score

The Gait Profile Score condenses the kinematic deviation from the
normative mean into one number in degrees (Baker et al. 2009); the Gait
Variable Scores show where it comes from. Here they are for both people
against the same reference:

``` r

gps <- rbind(
  transform(gait_profile_score(healthy, vancriekinge_reference), group = "Able-bodied"),
  transform(gait_profile_score(stroke, vancriekinge_reference), group = "After stroke"))
plot_gait_profile(gps)
```

![](showcase_files/figure-html/gps-1.png)

``` r

transform(gps[gps$variable == "GPS", c("group", "side", "gvs")], gvs = round(gvs, 1))
#>           group  side gvs
#> 19  Able-bodied  left 4.7
#> 20  Able-bodied right 4.2
#> 21  Able-bodied  both 4.5
#> 40 After stroke  left 6.8
#> 41 After stroke right 8.4
#> 42 After stroke  both 7.6
```

## Spatiotemporal parameters

[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md)
computes speed, cadence, stride and step length and width, stance, swing
and double support per cycle; with a `group` column the two people can
be compared directly:

``` r

spatio <- function(group) {
  trials <- vancriekinge_trials[startsWith(names(vancriekinge_trials), group)]
  out <- do.call(rbind, lapply(trials, function(x) {
    gait_spatiotemporal(gait_cycles(x, source = "file"))
  }))
  out$group <- group
  out
}
both <- rbind(spatio("healthy"), spatio("stroke"))
both$group <- ifelse(both$group == "healthy", "Able-bodied", "After stroke")
plot_spatiotemporal(both)
```

![](showcase_files/figure-html/spatiotemporal-1.png)

The summary gives mean, standard deviation and coefficient of variation
per side, as reported in clinical gait reports:

``` r

s <- gait_spatiotemporal_summary(both[both$group == "After stroke", ])
s[s$parameter %in% c("speed", "cadence", "step_length", "stance_pct"), ]
#> # A tibble: 12 × 7
#>    parameter   side      n    mean      sd    cv symmetry_index
#>    <chr>       <chr> <int>   <dbl>   <dbl> <dbl>          <dbl>
#>  1 cadence     left      6  99.5   1.61     1.62         NA    
#>  2 cadence     right     5 101.    2.20     2.19         NA    
#>  3 cadence     both     11 100.0   1.88     1.88         -1.07 
#>  4 stance_pct  left      6  63.9   1.17     1.82         NA    
#>  5 stance_pct  right     5  64.3   1.25     1.94         NA    
#>  6 stance_pct  both     11  64.1   1.16     1.80         -0.563
#>  7 step_length left      4   0.511 0.00789  1.55         NA    
#>  8 step_length right     4   0.451 0.0167   3.71         NA    
#>  9 step_length both      8   0.481 0.0341   7.09         12.4  
#> 10 speed       left      6   0.809 0.0255   3.15         NA    
#> 11 speed       right     5   0.820 0.0238   2.90         NA    
#> 12 speed       both     11   0.814 0.0241   2.96         -1.31
```

## Stick figures

A stroboscopic stick figure over one gait cycle shows the movement
itself, from light (start of the cycle) to dark (end):

``` r

plot_stick(gait_cycles(vancriekinge_trials$healthy_2, source = "file"), cycle = 1, n = 9)
```

![](showcase_files/figure-html/stick-1.png)

``` r

plot_stick(cycles_stroke, cycle = 2, n = 9)
```

![](showcase_files/figure-html/stick-2.png)

## Three-dimensional reconstruction

The bundled trials keep the full ‘Plug-in Gait’ marker set and the joint
centres the model computed (`LHJC`, `LKJC`, `LAJC` for hip, knee and
ankle, `LSJC`, `LEJC`, `LWJC` for shoulder, elbow and wrist, and the
right side).
[`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md)
draws the body in perspective with the floor, the force plates (shaded
while loaded), shadows, the recent path of the heels and the ground
reaction force from the centre of pressure. The camera can look from any
direction:

``` r

healthy <- gait_events_forceplate(vancriekinge_trials$healthy_1)
library(patchwork)
plot_skeleton_3d(healthy, time = 3.3, azimuth = -35) +
  plot_skeleton_3d(healthy, time = 3.3, azimuth = 0, elevation = 5) +
  plot_skeleton_3d(healthy, time = 3.3, azimuth = 60, elevation = 20)
```

![](showcase_files/figure-html/skeleton-views-1.png)

Several instants give a stroboscopic view of one gait cycle. The person
after stroke (second figure) covers less ground in one cycle than the
able-bodied adult (first figure), and the right arm swings far less than
the left (about 13 cm against 35 cm forward and back relative to the
pelvis in this trial):

``` r

plot_skeleton_3d(healthy, time = seq(2.76, 3.75, length.out = 6), azimuth = -10)
```

![](showcase_files/figure-html/skeleton-strobe-1.png)

``` r

stroke <- gait_events_forceplate(vancriekinge_trials$stroke_2)
plot_skeleton_3d(stroke, time = seq(3.64, 4.88, length.out = 6), azimuth = -10)
```

![](showcase_files/figure-html/skeleton-strobe-2.png)

The same works for the lower-body marker set of simulated trials and for
pose estimation keypoints:

``` r

plot_skeleton_3d(gait_simulate(n_strides = 4, seed = 3), time = seq(1, 2, length.out = 6),
                 azimuth = -10)
```

![](showcase_files/figure-html/skeleton-sim-1.png)

[`gait_forceplates()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
returns, besides the vertical force, the full ground reaction force and
the centre of pressure of each plate. The butterfly diagram (Pedotti
1977) draws the force vectors in the sagittal plane every 10 ms. Each
fan starts with the force leaning backward against the walking direction
(braking) and ends leaning forward (push-off). The able-bodied adult
shows the same double-humped shape at every step; after stroke the fans
differ between steps, and the last step of the left foot lacks the
push-off peak:

``` r

plot_butterfly(healthy)
```

![](showcase_files/figure-html/butterfly-1.png)

``` r

plot_butterfly(stroke)
```

![](showcase_files/figure-html/butterfly-2.png)

[`gait_animate()`](https://cttir.github.io/gaitR/dev/reference/gait_animate.md)
writes the reconstruction as an animated GIF next to the knee angles and
the vertical force, with a cursor that follows the movement. The
animation below shows one stride of the able-bodied adult, slowed down
to 40% (made with `tools/animation.R`):

``` r

gait_animate(healthy, "walk.gif", from = 2.76, to = 3.74, fps = 15, speed = 0.4)
```

![Animated three-dimensional skeleton of an able-bodied adult walking
over force plates, with the ground reaction force vector, next to the
knee angles of both sides and the vertical force with a moving time
cursor](figures/walk.gif)

## Simulated gait with known truth

[`gait_simulate()`](https://cttir.github.io/gaitR/dev/reference/gait_simulate.md)
creates trials with known events and parameters, for example to test a
pipeline before it meets real data or to see how measurement noise
affects event detection:

``` r

sim <- gait_simulate(n_strides = 8, speed = 1.1, asymmetry = 0.15, noise = 1.5, seed = 1)
sim <- gait_detect_events(gait_filter(sim, cutoff = 6))
truth <- sim$truth$events
fs <- sim$events[sim$events$type == "foot_strike", ]
err <- vapply(seq_len(nrow(fs)), function(i) {
  t <- truth$time[truth$side == fs$side[i] & truth$type == "foot_strike"]
  1000 * (fs$time[i] - t[which.min(abs(t - fs$time[i]))])
}, numeric(1))
summary(err)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   20.10   21.05   25.55   23.79   26.40   27.05
```

## Interactive app

Everything shown here is also available without writing code:
[`gait_app()`](https://cttir.github.io/gaitR/dev/reference/gait_app.md)
opens an app that runs on your own computer only. It loads the example
data, a simulated trial or your own C3D, CSV, TRC, MOT or keypoint file,
and shows events, curves with the normative band, the Gait Profile
Score, spatiotemporal parameters, stick figures and the filter analysis.
It also downloads the results and an R script that reproduces them.

``` r

gait_app()
```

![The gaitR app with gait curves of the stroke example against the
normative band](figures/app-curves.png)

## Data source and licence

Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A
(2023). A full-body motion capture gait dataset of 138 able-bodied
adults across the life span and 50 stroke survivors. *Scientific Data*
10:852. <https://doi.org/10.1038/s41597-023-02767-y>. Data released
under CC0 1.0 (figshare collection 6503791). The excerpts bundled with
gaitR were made with `data-raw/vancriekinge.R` in the source repository.

Baker R, McGinley JL, Schwartz MH, et al. (2009). The Gait Profile Score
and Movement Analysis Profile. *Gait & Posture* 30:265-269.
<https://doi.org/10.1016/j.gaitpost.2009.05.020>.
