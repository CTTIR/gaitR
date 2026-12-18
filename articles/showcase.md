# Worked example: walking after stroke

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

The application of gaitR is illustrated using clinical gait data. All
figures are based on the data supplied with the package: six walking
trials and a normative reference from the open dataset of Van Criekinge
et al. (2023), which the authors released under CC0 (public domain).
They recorded 138 able-bodied adults aged 21 to 86 years and 50 people
after stroke with a ‘Vicon’ system, the ‘Plug-in Gait’ model and force
plates.

``` r

library(gaitR)
source("figure-recipes.R")
names(vancriekinge_trials)
#> [1] "healthy_1" "healthy_2" "healthy_3" "stroke_1"  "stroke_2"  "stroke_3"
vancriekinge_trials$stroke_1
#> <gait_trial> lab space, 397 frames at 100 Hz (3.97 s)
#> Points: angle 10, marker 47, moment 6, power 6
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

![Trajectory residual versus filter cutoff for the bundled stroke
recording.](showcase_files/figure-html/residual-1.png)

The early plateau of the residual is attributable to prior filtering of
the exported trajectories by ‘Vicon Nexus’. Each step is logged:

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

[`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
derives reference events from clean single-foot contacts on the force
plates; the file also holds the events the dataset’s authors checked by
eye. The plot shows the detected events on the heel trajectories and the
two references as tracks below them:

``` r

plot_gait_events(st)
```

![Heel trajectories with detected, file-annotated and force-plate events
on separate tracks.](showcase_files/figure-html/events-1.png)

[`gait_compare_events()`](https://cttir.github.io/gaitR/reference/gait_compare_events.md)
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

The validation article reports the registered datasets, denominators,
missed events and timing errors separately. These six bundled recordings
illustrate the workflow and are not an independent population
validation.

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
    plate_cycle <- if ("force_plate" %in% names(x$cycles)) x$cycles$force_plate else
      rep(FALSE, nrow(x$cycles))
    on_plate <- paste(x$cycles$side, x$cycles$cycle)[plate_cycle %in% TRUE]
    d <- d[!grepl("Moment|Power", d$variable) | paste(d$side, d$cycle) %in% on_plate, ]
    d$cycle <- paste(i, d$cycle)
    d
  }))
}
healthy <- person("healthy", c(kinematics, kinetics))
stroke <- person("stroke", c(kinematics, kinetics))
#> ℹ 72 curves with missing data at the cycle ends, a gap longer than 5 frames or
#>   less than 90% of samples set to "NA".
#>   Fill short gaps first with `gait_fill_gaps()`.
cycles_stroke <- gait_cycles(vancriekinge_trials$stroke_1, source = "file")
```

In the able-bodied adult, sagittal-plane kinematics lie within the
normative band (grey, mean ± SD of 138 adults). The coloured bands
indicate the variability between gait cycles in this individual:

``` r

sagittal <- paste0(rep(c("L", "R"), 3), rep(c("HipAngles", "KneeAngles", "AnkleAngles"),
                                            each = 2))
plot_gait_curves(healthy, variables = sagittal, reference = vancriekinge_reference,
                 x = gait_cycles(vancriekinge_trials$healthy_1, source = "file"))
```

![Sagittal joint curves for one able-bodied adult against the reference
mean plus or minus one standard
deviation.](showcase_files/figure-html/curves-healthy-1.png)

In the participant examined after stroke, flexion of the right knee
during swing is appreciably less than that of the left knee. The left
hip does not extend fully in terminal stance, and the left knee remains
flexed during stance. The dashed lines indicate foot-off:

``` r

plot_gait_curves(stroke, variables = sagittal, reference = vancriekinge_reference,
                 x = cycles_stroke)
```

![Sagittal joint curves for one person after stroke, with left and right
variability and a normative
band.](showcase_files/figure-html/curves-stroke-1.png)

The same procedure applies to the frontal and transverse planes and to
the joint moments and powers calculated by ‘Plug-in Gait’. Kinetic
measurements are interpretable only while the foot is on a force plate.
The corresponding cycles are identified by
[`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
in the column `force_plate`. The function above retains moments and
powers only for these cycles. The same criterion was applied to the
reference data:

``` r

plot_gait_curves(stroke, variables = c("LPelvisAngles", "RPelvisAngles", "LHipAngles",
                                       "RHipAngles", "LFootProgressAngles",
                                       "RFootProgressAngles"),
                 component = "y", reference = vancriekinge_reference, x = cycles_stroke)
```

![Frontal-plane model outputs of the stroke example against normative
bands.](showcase_files/figure-html/curves-frontal-1.png)

``` r

plot_gait_curves(stroke, variables = paste0(rep(c("L", "R"), 6),
                                            rep(kinetics, each = 2)),
                 reference = vancriekinge_reference, x = cycles_stroke)
```

![Joint moments and powers restricted to cycles with force-plate
contact.](showcase_files/figure-html/curves-kinetics-1.png)

## Inspect each plane at a readable scale

The following view keeps one joint per row, making the same data
readable on a narrow screen. `component = "y"` and `"z"` select the
other supplied model components. The reference band is population SD,
not uncertainty in the example participant’s mean. These are model
outputs and retain the coordinate conventions of the source laboratory.

``` r

.article_profile("stroke", component = "x", ncol = 1)
```

![A vertical arrangement of hip, knee and ankle curves for the stroke
example, with normative bands and foot-off
markers.](showcase_files/figure-html/profile-portrait-1.png)

``` r

p <- .article_profile("stroke", ncol = 1)
ggplot2::ggsave("profile.svg", p, width = 7, height = 8)
ggplot2::ggsave("profile.pdf", p, width = 7, height = 8)
```

## Gait Profile Score

The Gait Profile Score condenses the kinematic deviation from the
normative mean into one number in degrees (Baker et al. 2009); the Gait
Variable Scores show where it comes from. Here they are for both people
against the same reference. The standard score requires all nine
specified variables for each evaluated side. An incomplete profile
raises an error. Setting `allow_partial = TRUE` explicitly produces a
labelled partial profile with counts of missing variables. This result
must not be interpreted as standard GPS:

``` r

gps <- rbind(
  transform(gait_profile_score(healthy, vancriekinge_reference), group = "Able-bodied"),
  transform(gait_profile_score(stroke, vancriekinge_reference), group = "After stroke"))
plot_gait_profile(gps)
```

![Complete Gait Profile Scores and their component Gait Variable Scores
for two individual examples.](showcase_files/figure-html/gps-1.png)

``` r

transform(gps[gps$variable == "GPS", c("group", "side", "gvs")], gvs = round(gvs, 1))
#>           group  side gvs
#> 19  Able-bodied  left 4.7
#> 20  Able-bodied right 4.2
#> 21  Able-bodied  both 4.7
#> 40 After stroke  left 6.8
#> 41 After stroke right 8.4
#> 42 After stroke  both 8.3
```

## Spatiotemporal parameters

[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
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

![Spatiotemporal measurements for two individual participants, with
sides and cycles
shown.](showcase_files/figure-html/spatiotemporal-1.png)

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

![Successive measured poses during one gait cycle, fading from early to
late.](showcase_files/figure-html/stick-1.png)

``` r

plot_stick(cycles_stroke, cycle = 2, n = 9)
```

![Successive measured poses during one gait cycle, fading from early to
late.](showcase_files/figure-html/stick-2.png)

## Three-dimensional reconstruction

The trials also hold the full marker set, joint centres and force
plates, so the walk can be seen in three dimensions, from any point of
view and as an animation.
[`vignette("reconstruction-3d", package = "gaitR")`](https://cttir.github.io/gaitR/articles/reconstruction-3d.md)
builds that picture in stages.

``` r

healthy <- gait_events_forceplate(vancriekinge_trials$healthy_1)
plot_skeleton_3d(healthy, time = seq(2.76, 3.75, length.out = 6), azimuth = -10)
```

![Recorded full-body poses across one stride of the able-bodied
example.](showcase_files/figure-html/teaser-1.png)

## Simulated gait with known truth

[`gait_simulate()`](https://cttir.github.io/gaitR/reference/gait_simulate.md)
creates trials with known events and parameters, for example to test a
pipeline before it meets real data or to see how measurement noise
affects event detection:

``` r

sim <- gait_simulate(n_strides = 8, speed = 1.1, asymmetry = 0.15, noise = 1.5, seed = 1)
sim <- gait_detect_events(gait_filter(sim, cutoff = 6))
truth <- sim$truth$events
truth$source <- "truth"
truth$method <- "simulation"
truth$frame <- round((truth$time - sim$start_time) * sim$rate) + 1L
sim$events <- rbind(sim$events, truth[, names(sim$events)])
comparison <- gait_compare_events(sim, reference = "truth")
attr(comparison, "summary")
#> # A tibble: 2 × 10
#>   type            n n_matched n_missed detected_pct bias_ms sd_ms mae_ms
#>   <chr>       <int>     <int>    <int>        <dbl>   <dbl> <dbl>  <dbl>
#> 1 foot_off       16        16        0          100    1.68  5.17   4.99
#> 2 foot_strike    15        15        0          100   23.8   2.87  23.8 
#> # ℹ 2 more variables: within_20ms_pct <dbl>,
#> #   all_reference_within_20ms_pct <dbl>
```

## Interactive app

All analyses shown here can also be performed without writing code:
[`gait_app()`](https://cttir.github.io/gaitR/reference/gait_app.md)
opens an app that runs on your own computer only. It loads the example
data, a simulated trial or your own C3D, CSV, TRC, MOT or keypoint file,
and shows events, curves with the normative band, the Gait Profile
Score, spatiotemporal parameters, stick figures and the filter analysis.
It also downloads the results and an R script that reproduces them.

``` r

gait_app()
```

![The local gaitR app showing hip, knee and ankle curves for the bundled
able-bodied example, with processing controls and the normative mean
plus or minus one standard deviation](figures/app-curves.png)

Open **Interactive 3D** to rotate the supplied marker/model geometry,
scrub through the same recording and inspect its linked curves. Camera
changes and rendering controls do not change the computed measurements.

![The local app's interactive 3D tab at 3.30 seconds, with a right
oblique view of the bundled able-bodied recording, camera controls, a
time slider and linked knee-angle curves](figures/app-3d.png)

The **Export** tab exposes the resolved analysis script, including the
actual filter cutoff and event source. Download it alongside the result
tables. For an uploaded recording, keep its original file and update the
script’s input path before replaying it on another computer.

![The export tab with CSV and C3D downloads beside the exact R commands
used for the displayed example, including a 9.5 Hz cutoff chosen by
residual analysis](figures/app-export.png)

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
