# Data sources and markerless data

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

In gaitR, data obtained from different systems are represented in the
same `gait_trial` structure. The shared processing interface supports
method comparisons, but equivalent structure alone does not establish
equivalent measurements.

``` r

library(gaitR)
source("figure-recipes.R")
ext <- function(f) system.file("extdata", f, package = "gaitR")
```

## Readers

``` r

gait_readers()
#> # A tibble: 7 × 3
#>   name            extensions         description                                
#>   <chr>           <chr>              <chr>                                      
#> 1 c3d             "c3d"              C3D motion capture file (pure R reader)    
#> 2 vicon_csv       "csv"              Vicon Nexus CSV export                     
#> 3 trc             "trc"              OpenSim/OpenCap marker file                
#> 4 mot             "mot, sto"         OpenSim motion/storage file                
#> 5 bids_motion     ""                 One Motion-BIDS tracking system with expli…
#> 6 insole_gaitrite ""                 One raw-signal foot recording from Insole-…
#> 7 keypoints       "json, csv, <dir>" Pose estimation keypoints (MediaPipe, Open…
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

### Motion-BIDS: explicit channels and clocks

The installed CC0 example contains the first 20 rows of a PhaseSpace
recording from [OpenNeuro ds004460, version
1.1.0](https://doi.org/10.18112/openneuro.ds004460.v1.1.0). Its numeric
columns are described by matching sidecars following
[Motion-BIDS](https://bids-specification.readthedocs.io/en/stable/modality-specific-files/motion.html).
No download is needed to run this example:

``` r

bids_file <- system.file("extdata", "bids-motion", "sample_motion.tsv",
                         package = "gaitR")
bids <- gait_read_bids_motion(bids_file)
data.frame(recorded_rows = bids$meta$bids_motion$source_rows,
           grid_rows = gait_n_frames(bids),
           missing_grid_rows = bids$meta$bids_motion$inserted_missing_frames,
           first_timestamp = bids$start_time)
#>   recorded_rows grid_rows missing_grid_rows first_timestamp
#> 1            20        24                 4         19698.3
```

The latency channel retains a nonzero device-clock origin. Omitted
samples become missing grid rows; the reader neither compresses time nor
interpolates over those gaps. Genuinely irregular clocks require
explicit preprocessing. The figure shows one source coordinate on time
relative to that first sample:

``` r

library(ggplot2)
clock_data <- data.frame(
  time = gait_time(bids) - bids$start_time,
  value = bids$signals[, "Rigid1_cart_x"])
clock_data$present <- is.finite(clock_data$value)
clock_data$run <- cumsum(c(TRUE, diff(clock_data$present) != 0))
ggplot(clock_data, aes(time, value)) +
  geom_rect(data = clock_data[!clock_data$present, ],
    aes(xmin = time - 0.5 / bids$rate, xmax = time + 0.5 / bids$rate,
        ymin = -Inf, ymax = Inf), inherit.aes = FALSE,
    fill = "#E6E0D9", colour = NA) +
  geom_line(data = clock_data[clock_data$present, ], aes(group = run),
            linewidth = 0.8, colour = "#365B75") +
  geom_point(data = clock_data[clock_data$present, ], size = 1.9,
             colour = "#365B75") +
  labs(title = "Missing samples remain missing",
       subtitle = "20 recorded rows on their original clock; shaded slots contain no observations",
       x = "Time from first sample (s)", y = "Source x position (m)",
       caption = "OpenNeuro ds004460 v1.1.0; CC0. Coordinates and timing are preserved from the export.") +
  .article_theme(12)
```

![A tracked rigid body's source x coordinate with a shaded interval of
missing sample slots. The line stops at the gap and resumes without
interpolation.](data-sources_files/figure-html/bids-clock-gap-1.png)

All channels remain scalar signals with their source units. Complete
metric `POS` triplets can additionally be imported with
`positions = TRUE`; the source axes remain unchanged. This excerpt has
four tracked rigid bodies, not an anatomical marker set. The reader does
not infer a body skeleton, convert quaternions to joint angles, resolve
BIDS inheritance or merge tracking systems. Pass resolved sidecar paths
explicitly when they live elsewhere in a dataset.

### Raw insole signals with a separate walkway reference

A small paired clip from [Insole-GAITRite release
1](https://doi.org/10.5281/zenodo.19662017) is also installed (CC BY
4.0; attribution and unchanged-file hashes accompany it). Each foot has
249 rows and 41 channels: 32 pressure-channel values, six inertial
channels, two COP channels and a supplied total.

``` r

clip <- system.file("extdata", "insole-gaitrite", package = "gaitR")
insole <- gait_read_insole_gaitrite(clip, side = "left")
insole$signal_info[c(1, 32, 33, 36, 39, 41), ]
#> # A tibble: 6 × 4
#>   name              unit  group         side 
#>   <chr>             <chr> <chr>         <chr>
#> 1 PressureSensor 0  raw   pressure      left 
#> 2 PressureSensor 31 raw   pressure      left 
#> 3 AccelerometerX    raw   accelerometer left 
#> 4 GyroscopeX        raw   gyroscope     left 
#> 5 copX              raw   cop           left 
#> 6 sumP              raw   total         left
```

These files supply **raw values without calibration or sample
timestamps**. The default 64 Hz is the release’s nominal rate. The
heatmap uses channel indices, not an invented foot surface or physical
pressure unit:

``` r

pressure_names <- paste("PressureSensor", 0:31)
heat <- expand.grid(sample = seq_len(gait_n_frames(insole)), channel = 0:31)
heat$time <- (heat$sample - 1) / insole$rate
heat$value <- as.vector(insole$signals[, pressure_names])
ggplot(heat, aes(time, channel, fill = value)) +
  geom_raster() +
  scale_y_reverse(breaks = c(0, 7, 15, 23, 31), expand = c(0, 0)) +
  scale_x_continuous(expand = c(0, 0)) +
  scale_fill_viridis_c(option = "C", name = "Raw value") +
  labs(title = "One foot, 32 recorded pressure channels",
       subtitle = "P1 / normal pace / clip 1 | no force calibration or anatomical remapping",
       x = "Nominal time from first sample (s)", y = "Pressure-channel index",
       caption = "Dobrescu et al. (2026), Insole-GAITRite v1; CC BY 4.0. Nominal sampling: 64 Hz.") +
  .article_theme(12) + theme(panel.grid = element_blank())
```

![A heatmap of 32 left-insole pressure-channel values over nominal
sample time. Rows are channel indices, with no anatomical mapping, and
the colour scale is raw recorded
value.](data-sources_files/figure-html/insole-channel-heatmap-1.png)

The walkway contacts keep their original clock and remain outside the
trial’s event table:

``` r

insole$meta$insole_gaitrite$reference_contacts
#> # A tibble: 6 × 5
#>   event side  FirstContact FootFlat LastContact
#>   <dbl> <chr>        <dbl>    <dbl>       <dbl>
#> 1     1 left          88.3     88.8        89.0
#> 2     2 right         88.9     89.3        89.5
#> 3     3 left          89.4     89.8        90.1
#> 4     4 right         89.9     90.3        90.6
#> 5     5 left          90.4     90.9        91.1
#> 6     6 right         91.0     91.4        91.6
insole$meta$insole_gaitrite$reference_clock
#> [1] "original GAITRite clock; unaligned"
nrow(insole$events)
#> [1] 0
```

The auxiliary synchronization JSON is retained. Its offsets are not
applied, as the full clock-transform convention is undocumented in this
release. Import the right foot in a separate call, and establish common
clocks before comparing feet or reference contacts. Raw values must not
be interpreted as newtons, kilopascals or laboratory COP coordinates.
This is a demonstrated reader for one published layout, not a wearable
agreement study or universal GAITRite import. Auxiliary metadata may
contain free text or paths and should be reviewed before sharing.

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
[`gait_angle_2d()`](https://cttir.github.io/gaitR/reference/gait_angle_2d.md):

``` r

kp <- gait_angle_2d(kp, "hip_left", "knee_left", "ankle_left", name = "knee_left_2d")
summary(kp$signals[, "knee_left_2d"])
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#> 0.09769 1.73632 2.87598 2.88125 3.90005 7.84640
```

## One geometry, two image projections

``` r

.article_projection()
#> Coordinate system already present.
#> ℹ Adding new coordinate system, which will replace the existing one.
#> Coordinate system already present.
#> ℹ Adding new coordinate system, which will replace the existing one.
```

![The same simulated pose in three dimensions and in sagittal and
frontal image projections; depth information is lost in each
image.](data-sources_files/figure-html/projection-1.png)

These are projections of **known simulated 3D positions**, not
reconstructions from ordinary video. The orthographic model omits
perspective and occlusion. One camera translation is shared by all
landmarks, preserving relative positions; missing intervals remain
missing. Anatomical side labels remain left/right even when the camera
view changes.

## File-format fidelity

``` r

.article_fidelity()
```

![Overlaid heel-height trajectories from C3D, TRC and Nexus exports of
the same simulated
recording.](data-sources_files/figure-html/format-overlay-1.png)

``` r

formats <- list(C3D = c3d, TRC = trc, Nexus = nexus)
base <- gait_point(c3d, "LHEE")
data.frame(format = names(formats), maximum_difference_mm = vapply(formats,
  function(x) {
    p <- gait_point(x, "LHEE")
    if (identical(x$meta$system, "OpenSim TRC")) {
      # This bundled export uses (x, y, z) = (forward, up, right).
      p <- cbind(x = p[, "x"], y = -p[, "z"], z = p[, "y"])
    }
    max(abs(p - base), na.rm = TRUE)
  }, numeric(1)))
#>       format maximum_difference_mm
#> C3D      C3D          0.0000000000
#> TRC      TRC          0.0007148437
#> Nexus  Nexus          0.0007148437
```

The overlay uses each recording’s vertical axis. The table explicitly
maps this bundled TRC’s forward/up/right axes to the C3D forward/left/up
axes; readers preserve source axes rather than silently rotating
recordings. This checks exported representations of one simulation. It
does not measure agreement between different acquisition systems. C3D
floating-point storage and rounded text exports can introduce small
numerical differences.

## Comparing systems

Because all sources share one structure, a comparison reduces to running
the same chain on both trials. In this example, the same simulated walk
is “measured” using a marker system and a 30 Hz video:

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

A 30 Hz recording samples every 33 ms. Sampling, viewing angle, tracking
error and event definition all affect timing; one frame is not an
accuracy guarantee. Image-space distances remain pixels until
independently calibrated.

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

[`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md)
replaces the subject identifier with a keyed pseudonym (HMAC-SHA-256)
and removes dates, source paths and the file hash. Use the same secret
`salt` for all trials of a study and keep it separate from the data. The
C3D reader removes known person-name fields and marker prefixes by
default. It does not guarantee that arbitrary free text is
identifier-free. If no subject identifier remains, give the study
identifier as `id`, or set it first and derive the pseudonym from it.
Review custom metadata and free text before sharing; pseudonymisation is
not a guarantee of anonymous data.

``` r

d <- gait_deidentify(c3d, id = "P017")
d$meta$subject_id
#> [1] "P017"
c3d$meta$subject_id <- "hospital-number-12345"
gait_deidentify(c3d, salt = "study-secret")$meta$subject_id
#> [1] "Sda384acf95c03b5a"
```
