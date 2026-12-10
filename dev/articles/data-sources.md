# Data sources and markerless data

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

gaitR brings data from different systems into the same `gait_trial`
structure. Analyses then run unchanged on any source, which is what
method comparisons (for example a markerless system against a
marker-based laboratory) need.

``` r

library(gaitR)
ext <- function(f) system.file("extdata", f, package = "gaitR")
```

## Readers

``` r

gait_readers()
#> # A tibble: 5 × 3
#>   name      extensions       description                                        
#>   <chr>     <chr>            <chr>                                              
#> 1 c3d       c3d              C3D motion capture file (pure R reader)            
#> 2 vicon_csv csv              Vicon Nexus CSV export                             
#> 3 trc       trc              OpenSim/OpenCap marker file                        
#> 4 mot       mot, sto         OpenSim motion/storage file                        
#> 5 keypoints json, csv, <dir> Pose estimation keypoints (MediaPipe, OpenPose, ta…
```

### C3D

The C3D reader is written in R. It reads Intel, DEC and MIPS files with
integer or floating point storage, analog channels with their scaling,
events and anthropometry, and trials with more than 65,535 frames. Names
of persons stored in the file (`SUBJECTS` group, marker prefixes) are
removed by default (`identifiers = "drop"`).

``` r

c3d <- gait_read_c3d(ext("walk_sim.c3d"))
c3d$meta
#> $subject_id
#> [1] NA
#> 
#> $session
#> [1] NA
#> 
#> $trial
#> [1] NA
#> 
#> $condition
#> [1] NA
#> 
#> $system
#> [1] "gaitR 0.1.0"
```

The packages **c3dr** (R) and **ezc3d** (Python) can be used as
alternative engines, for example to cross-check a file:

``` r

alt <- gait_read_c3d(ext("walk_sim.c3d"), engine = "c3dr")
max(abs(alt$points - c3d$points), na.rm = TRUE)
#> [1] 0
```

### ‘Vicon Nexus’ CSV

``` r

nexus <- gait_read(ext("walk_sim_nexus.csv"))
nexus
#> <gait_trial> lab space, 451 frames at 100 Hz (4.51 s)
#> Points: angle 6, marker 12
#> Events: left foot_off 4, left foot_strike 4, right foot_off 4, right foot_strike 4
#> Meta: system = Vicon Nexus (CSV export)
```

### ‘OpenSim’ and ‘OpenCap’

TRC files hold marker trajectories (converted to millimetres); MOT and
STO files hold coordinates such as joint angles (converted to degrees).
An ‘OpenCap’ session provides both.

``` r

trc <- gait_read(ext("walk_sim.trc"))
gait_axes(trc)
#> $vertical
#> [1] "y"
#> 
#> $vertical_sign
#> [1] 1
#> 
#> $progression
#> [1] "x"
#> 
#> $mediolateral
#> [1] "z"
#> 
#> $treadmill
#> [1] FALSE
ik <- gait_read(ext("walk_sim_ik.mot"))
trc <- gait_add_signals(trc, ik)
colnames(trc$signals)
#> [1] "hip_flexion_r" "knee_angle_r"  "ankle_angle_r" "hip_flexion_l"
#> [5] "knee_angle_l"  "ankle_angle_l"
```

### Markerless keypoints

Pose estimation produces keypoints in image coordinates (pixels) with a
confidence per point. gaitR reads JSON per frame, ‘OpenPose’ output
directories and tables in long or wide format, and knows the ‘MediaPipe’
(33 landmarks), ‘OpenPose’ BODY_25, COCO-17 and Halpe-26 skeletons.

``` r

kp <- gait_read(ext("walk_sim_keypoints.csv"), rate = 30)
kp
#> <gait_trial> image space, 136 frames at 30 Hz (4.53 s)
#> Points: keypoint 10
#> Meta: system = pose estimation keypoints
head(gait_skeleton("mediapipe33"))
#> [1] "nose"            "eye_inner_left"  "eye_left"        "eye_outer_left" 
#> [5] "eye_inner_right" "eye_right"
```

Events, cycles and spatiotemporal timing work on keypoints as on
markers. Distances stay in pixels unless the trial is scaled.

``` r

kp <- gait_cycles(gait_detect_events(kp))
st <- gait_spatiotemporal(kp)
st[, c("side", "stride_time", "stance_pct", "cadence")]
#> # A tibble: 5 × 4
#>   side  stride_time stance_pct cadence
#>   <chr>       <dbl>      <dbl>   <dbl>
#> 1 left         1.11       57.4    108.
#> 2 left         1.11       57.6    108.
#> 3 right        1.11       57.7    108.
#> 4 right        1.12       57.8    108.
#> 5 right        1.11       57.2    108.
```

Projected joint angles, for example knee flexion in the sagittal view or
the frontal plane projection angle, come from
[`gait_angle_2d()`](https://cttir.github.io/gaitR/dev/reference/gait_angle_2d.md):

``` r

kp <- gait_angle_2d(kp, "hip_left", "knee_left", "ankle_left", name = "knee_left_2d")
summary(kp$signals[, "knee_left_2d"])
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#> 0.09769 1.73632 2.87598 2.88125 3.90005 7.84640
```

## Comparing systems

Because all sources share one structure, a comparison reduces to running
the same chain on both trials. Here the same simulated walk is
“measured” by a marker system and by a 30 Hz video:

``` r

sim <- gait_simulate(n_strides = 8, seed = 2)
video <- gait_to_image(sim, view = "sagittal", rate = 30, noise = 1)
a <- gait_spatiotemporal(gait_cycles(gait_detect_events(sim)))
b <- gait_spatiotemporal(gait_cycles(gait_detect_events(video)))
c(markers = mean(a$stance_pct, na.rm = TRUE), video = mean(b$stance_pct, na.rm = TRUE),
  truth = sim$truth$parameters$stance_pct)
#>  markers    video    truth 
#> 59.58190 57.60634 60.00000
```

The lower frame rate of video limits event timing to about one frame (33
ms at 30 Hz).

## Your own format

Any function that returns a `gait_trial` can be registered as a reader:

``` r

read_my_format <- function(path, ...) {
  d <- utils::read.csv(path)
  pts <- array(NA_real_, dim = c(nrow(d), 1, 3),
               dimnames = list(NULL, "HEEL", c("x", "y", "z")))
  pts[, 1, ] <- as.matrix(d[, c("x", "y", "z")])
  gait_trial(pts, rate = 100, source = path)
}
gait_register_reader("my_format", read_my_format, extensions = "myfmt",
                     description = "Example format")
```

## Sharing data

[`gait_deidentify()`](https://cttir.github.io/gaitR/dev/reference/gait_deidentify.md)
replaces the subject identifier with a keyed pseudonym (HMAC-SHA-256)
and removes dates, source paths and the file hash. Use the same secret
`salt` for all trials of a study and keep it separate from the data. The
C3D reader has already removed person names, so a trial read from C3D
carries no identifier; give the study identifier as `id` then, or set it
first and derive the pseudonym from it:

``` r

d <- gait_deidentify(c3d, id = "P017")
d$meta$subject_id
#> [1] "P017"
c3d$meta$subject_id <- "hospital-number-12345"
gait_deidentify(c3d, salt = "study-secret")$meta$subject_id
#> [1] "Sda384acf95c03b5a"
```
