# gaitR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="gaitR hex logo" width="120" height="139" /></picture>

<!-- badges: start -->
[![R-CMD-check](https://github.com/CTTIR/gaitR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/gaitR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/gaitR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/gaitR/)
[![Licence: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

**gaitR** reads clinical gait data from marker-based motion capture,
musculoskeletal modelling and markerless pose estimation into one data model,
and analyses it with a documented, reproducible processing chain in pure R.
The same functions detect gait events, segment gait cycles and compute
spatiotemporal parameters whether the data come from a 'Vicon' laboratory, an
'OpenCap' session or a smartphone video processed with 'MediaPipe'. This makes
markerless and marker-based measurements directly comparable.

## Installation

Use R 4.1 or newer. Install the development source:

```r
install.packages("pak")
pak::pak("CTTIR/gaitR")
```

## Quick example

```r
library(gaitR)

trial <- gait_read(system.file("extdata", "walk_sim.c3d", package = "gaitR"))
trial <- trial |>
  gait_filter(cutoff = 6) |>
  gait_detect_events() |>
  gait_cycles()

gait_spatiotemporal(trial) |> gait_spatiotemporal_summary()

curves <- gait_normalise(trial, variables = c("LHipAngles", "RHipAngles",
                                              "LKneeAngles", "RKneeAngles",
                                              "LAnkleAngles", "RAnkleAngles"))
plot_gait_curves(curves, x = trial)
```

<img src="man/figures/README-curves.png" alt="Hip, knee and ankle angles over the gait cycle of a person after stroke, left and right side with their variability, against the grey normative band of 138 able-bodied adults" width="100%" />

The figure shows three walks of a person after stroke against the normative
band (mean ± SD) of 138 able-bodied adults. Both ship with the package
(`vancriekinge_trials`, `vancriekinge_reference`) from the open dataset of
Van Criekinge et al. (2023, *Scientific Data*, CC0). The article
"A tour of gaitR with open data" walks through all functions with these
data, including the Gait Profile Score and joint kinetics.

### Three-dimensional reconstruction

<img src="man/figures/README-walk.gif" alt="Animated three-dimensional skeleton of an able-bodied adult walking over force plates, shown at the same time from an oblique, a side and a front view, with the ground reaction force vector; below, the knee angles of both sides and the vertical force with a moving time cursor" width="100%" />

```r
x <- gait_events_forceplate(vancriekinge_trials$healthy_1)
plot_skeleton_3d(x, time = 3.3)          # one instant, any camera angle
plot_butterfly(x)                         # ground reaction force vectors
gait_animate(x, "walk.gif", from = 2.76, to = 3.74,
             views = "standard")          # the animation above, three views
```

One reconstruction, three points of view in step: oblique, side (sagittal
plane) and front (frontal plane). The skeleton comes from the full
'Plug-in Gait' marker set and joint centres, the force vector from the centre
of pressure computed from the force plates. Simulated trials and pose estimation keypoints work the same way.

## Interactive app

```r
gait_app()
```

opens a local app (it listens on 127.0.0.1 only, nothing leaves the
computer) for the example data, a simulated trial or your own C3D, CSV, TRC,
MOT or keypoint file: processing settings, detected events against the file
and force plates, curves with the normative band, Gait Profile Score,
spatiotemporal parameters, stick figures, residual analysis, downloads and an
R script that reproduces the result. It needs the suggested packages
**shiny** and **bslib**.

## Data sources

| Source | Function | Content |
|---|---|---|
| C3D (Vicon, Qualisys, Motion Analysis, BTS and others) | `gait_read_c3d()` | markers, model outputs, analog channels, events, anthropometry |
| 'Vicon Nexus' CSV export | `gait_read_vicon_csv()` | trajectories, model outputs, devices, events |
| 'OpenSim' and 'OpenCap' | `gait_read_trc()`, `gait_read_mot()` | marker trajectories, inverse kinematics |
| Pose estimation ('MediaPipe', 'OpenPose', COCO, Halpe) | `gait_read_keypoints()` | 2D or 3D keypoints with confidence |
| Your own format | `gait_register_reader()` | anything that returns a `gait_trial` |

`gait_read()` chooses the reader from the file. The C3D reader is written in R
(Intel, DEC and MIPS byte orders, integer and floating point storage, more than
65,535 frames). The R package **c3dr** and the Python library **ezc3d** can be
used as alternative engines for cross-checks: `gait_read_c3d(path, engine = "c3dr")`.

## Processing chain

* **Gap filling and filtering:** `gait_fill_gaps()`; zero-lag Butterworth
  filter with the Winter cutoff correction for dual-pass filtering,
  `gait_filter()`; residual analysis to choose the cutoff,
  `gait_residual_cutoff()`.
* **Walking direction and passes:** `gait_axes()` finds the vertical and
  progression axes; `gait_passes()` separates walking passes and removes turns;
  treadmill trials are recognised.
* **Gait events:** `gait_detect_events()`. The default method times foot
  strike from the heel velocity (after Ghoussayni et al. 2004) and foot off
  with the coordinate method of Zeni et al. (2008); Zeni and the foot velocity
  algorithm of O'Connor et al. (2007) are available as alternatives. Events
  stored in files are kept alongside, so detected and reference events can be
  compared. Checked on 9,400 trials of nine open datasets (healthy adults,
  stroke, Parkinson's disease, hip osteoarthritis, transtibial prosthesis,
  ramps, treadmill): against events set or corrected by hand (four
  datasets), foot strike bias was -5 to +8 ms; on GaitRec-VR (events
  corrected by two experts) 96 % of foot strikes and 98 % of foot offs were
  within 20 ms. Against force plates the kinematic foot strike lies -2 to
  +22 ms from the plate contact, depending on the laboratory. See `vignette("validation")` and
  [`validation/README.md`](validation/README.md).
* **Treadmill:** treadmill walking is recognised and
  `gait_treadmill_to_overground()` adds the belt movement back (belt speed
  estimated from the markers, at most 2.5 % off on 304 trials), so events and
  step lengths work as overground.
* **Force plates:** `gait_forceplates()` gives the ground reaction force,
  centre of pressure and free moment for C3D plate types 1 to 4 (agreement
  with 'Visual3D' within 1.6 N and 0.7 mm on 1,641 trials);
  `gait_events_forceplate()` derives reference events from clean single-foot
  plate contacts.
* **Cycles:** `gait_cycles()` segments strides and records why a cycle is
  rejected; `gait_normalise()` resamples to 0 to 100 % of the cycle.
* **Parameters:** `gait_spatiotemporal()` (speed, cadence, stride and step
  length, step width, stance, swing and double support) with
  `gait_spatiotemporal_summary()` (mean, SD, coefficient of variation,
  symmetry index); `gait_angle_2d()` for projected joint angles from video;
  `gait_foot_progression()`.
* **Graphics:** `plot_gait_curves()`, `plot_gait_events()`,
  `plot_spatiotemporal()`, `plot_stick()`, all in the CTTIR design with
  colours that remain distinguishable with colour vision deficiencies.
* **Sharing:** `gait_deidentify()` replaces subject identifiers with keyed
  pseudonyms; the C3D reader drops person names by default.

Every step is recorded in the trial (`gait_history()`), so the analysis can be
reported in full.

## Python

gaitR is pure R. `gait_to_python()` and `gait_from_python()` exchange trials
with Python tools (pose estimation, 'OpenSim' scripting) as dictionaries of
'NumPy' arrays through **reticulate**. See `vignette("python", package = "gaitR")`.

## Simulated gait with known truth

`gait_simulate()` generates walking trials with exact event times and
spatiotemporal parameters, and `gait_to_image()` projects them into a video
view. The tests use them to check event detection and parameters; you can use
them to test your own pipeline. The example files in `inst/extdata` are
simulated; the only recordings of people in gaitR are the published CC0 trials
of Van Criekinge et al. (2023) in `vancriekinge_trials`.

## Articles

Get started:

* `vignette("gaitR", package = "gaitR")`: from file to gait parameters
* `vignette("data-sources", package = "gaitR")`: readers, markerless data and checks

Deep dive:

* `vignette("showcase", package = "gaitR")`: worked example, walking after stroke
* `vignette("reconstruction-3d", package = "gaitR")`: three-dimensional
  reconstruction and animation, step by step
* `vignette("validation", package = "gaitR")`: how events and force plates
  are computed and how well they agree with reference data
* `vignette("python", package = "gaitR")`: working with Python tools

## Licence

MIT

## Citation

To cite gaitR in publications, please use `citation("gaitR")`. Record the
package version and source commit with each analysis.

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined, non-authorial tasks:
copyediting, prose refinement, Markdown/LaTeX formatting, boilerplate scaffolding
(such as CI configurations and build scripts), and code refactoring. Tools included
[Chat AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)** served through
a local **vLLM architecture** on an Ubuntu Linux workstation with Intel
processors and NVIDIA GPUs. Self-hosted use also includes models that were
further trained (fine-tuned) or weight-edited in-house for specific tasks.
All self-hosted models ran locally, with no data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations and
conclusions remain the authors' own. Where applicable, LLM-generated material
must be reviewed and revised before inclusion, and references must be verified
against their DOI, arXiv ID or ISBN.

