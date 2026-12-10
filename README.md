# gaitR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="gaitR hex logo" width="120" height="139" /></picture>

<!-- badges: start -->
[![R-CMD-check](https://github.com/CTTIR/gaitR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/gaitR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/gaitR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/gaitR/)
[![Licence: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

**Clinical gait analysis, from recorded movement to interpretable results.**
Read motion-capture, OpenSim and pose-estimation data; inspect trajectories,
events, gait cycles, joint curves and forces in one reproducible R workflow.

[![Four equally sized views of a recorded walk at 3.30 seconds, linked to knee angles and vertical force on the same clock. Anatomical left is terracotta, right is blue.](man/figures/showcase-hero.png)](https://cttir.github.io/gaitR/articles/reconstruction-3d.html#interactive-inspection)

**[Explore the interactive 3D player](https://cttir.github.io/gaitR/articles/reconstruction-3d.html#interactive-inspection)**
· [Worked clinical examples](https://cttir.github.io/gaitR/articles/showcase.html)
· [Validation evidence](https://cttir.github.io/gaitR/articles/validation.html)
· [Four-view animation](https://cttir.github.io/gaitR/reference/figures/README-walk.gif)
· [Full-size figure](https://cttir.github.io/gaitR/reference/figures/showcase-hero.svg)

The scene uses recorded markers, supplied model joint centres and force plates
from one able-bodied adult in Van Criekinge et al. (2023, CC0). It visualises
those measurements; it does not infer a full anatomical model from video.

## What you can do

| Question | Tools and examples |
|---|---|
| What happened during this step? | [Interactive 3D](https://cttir.github.io/gaitR/articles/reconstruction-3d.html), linked time series, event tracks, force vectors and COP |
| How do these curves compare with a reference? | [Clinical showcase](https://cttir.github.io/gaitR/articles/showcase.html), subject-weighted normal bands, complete Gait Profile Scores |
| Are the events and measurements trustworthy? | [Validation](https://cttir.github.io/gaitR/articles/validation.html), one-to-one event comparison, cycle QC and processing history |
| Can I use my own recording? | [C3D, Nexus CSV, TRC, MOT/STO and keypoints](https://cttir.github.io/gaitR/articles/data-sources.html), explicit clocks, units and confidence |
| Can I reproduce and share the analysis? | Local Shiny app, exported R scripts, publication figures, C3D and [Python interchange](https://cttir.github.io/gaitR/articles/python.html) |

## Install and try

Use R 4.1 or newer. This is an experimental development package, not yet on CRAN.

```r
install.packages("pak")
pak::pak("CTTIR/gaitR")
```

Start with the same recording shown above:

```r
library(gaitR)
x <- gait_events_forceplate(vancriekinge_trials$healthy_1)
plot_skeleton_3d(x, time = 3.3)

# Orbit, scrub time, inspect forces and follow the linked curves
# Optional packages: htmlwidgets, htmltools, plotly
gait_widget(x, from = 2.76, to = 3.74)

# File annotations and detected events remain separate
x <- x |> gait_filter(cutoff = 6) |> gait_detect_events() |> gait_cycles()
gait_compare_events(x, reference = "file")
gait_spatiotemporal(x) |> gait_spatiotemporal_summary()
```

For your own data, replace the first line with `x <- gait_read("trial.c3d")`.
The [getting-started article](https://cttir.github.io/gaitR/articles/gaitR.html)
explains the full processing chain, including gaps and rejected cycles.

## Clinical curves with context

![Hip, knee and ankle curves from three walks of one person after stroke. Left and right means and cycle variability are compared with the grey reference band of 138 adults.](man/figures/showcase-profile.png)

These are **individual worked examples**, not a comparison of clinical cohorts.
The grey reference band is mean ± SD across 138 able-bodied adults, with each
person counted once; it is not a confidence interval. Coloured bands describe
variation between the example person's cycles. Dashed vertical lines mark
mean foot off. The [showcase](https://cttir.github.io/gaitR/articles/showcase.html)
adds other planes, joint kinetics, GPS completeness and spatiotemporal results.

[Download SVG](https://cttir.github.io/gaitR/reference/figures/showcase-profile.svg) ·
[Underlying curve table](https://cttir.github.io/gaitR/reference/figures/showcase-profile-data.csv) ·
[Figure recipes](https://github.com/CTTIR/gaitR/blob/main/vignettes/figure-recipes.R)

## A complete local workflow

[![Local gaitR app: hip, knee and ankle curves with processing controls and a normative band](vignettes/figures/app-curves.png)](https://cttir.github.io/gaitR/articles/showcase.html#interactive-app)

```r
gait_app()
```

The app combines loading, processing, event inspection, curves, scores,
spatiotemporal measurements, 3D inspection and export. It listens on
`127.0.0.1`; uploaded recordings are processed locally. It needs **shiny**
and **bslib**; interactive 3D also uses the optional widget packages above.
Signal-only MOT/STO recordings can be inspected without marker trajectories;
attach a matching TRC when the analysis needs markers and gait events.

## Analysis capabilities

- **Processing:** bounded gap filling, zero-lag Butterworth filtering,
  residual cutoff analysis, walking passes and cycle rejection reasons.
- **Events:** heel velocity, Zeni and O'Connor methods, file annotations and
  force-plate contacts; deterministic one-to-one reference matching.
- **Treadmills:** belt-speed estimation and explicit speed overrides,
  transforming marker trajectories into overground coordinates.
- **Force plates:** C3D types 1–4, calibrated ground reaction force, centre
  of pressure, free moment and selectable zero correction.
- **Outcomes:** speed, cadence, step/stride length, width, stance, swing,
  double support, variability, symmetry and projected joint angles.
- **References:** subject-weighted curves, Gait Variable Scores and standard
  GPS with explicit completeness checks. Partial profiles are labelled separately.
  Original GDI calculation requires a caller-supplied, independently verified
  feature basis and control reference; no original coefficients are bundled.
- **Measurement comparison:** explicit clock anchors and drift, gap-aware
  resampling, rigid landmark alignment, calibrated camera projection,
  aligned waveform errors and explicitly defined symmetry measures.
- **Reliability and studies:** named ICC forms, SEM/MDC, participant-aware
  agreement, paired visit changes and prespecified reference strata.
- **Graphics:** publication plots, 3D skeletons, butterfly diagrams,
  animations and interactive linked inspection, with static alternatives.
- **Interchange:** pure-R C3D reader/writer, optional reader cross-checks,
  explicit Motion-BIDS tracking-system import, release-specific raw insole
  signals, Python dictionaries, simulation with known truth and keyed pseudonyms.

A common data model makes analyses consistent across sources. It does **not**
establish measurement equivalence between a laboratory and a video system:
that needs synchronised reference recordings and a suitable validation design.

## Evidence and limits

[![Default foot-strike detection across nine datasets: participant-weighted timing bias with bootstrap intervals, and the percentage of all reference events within 20 ms, including misses](man/figures/showcase-validation.png)](https://cttir.github.io/gaitR/articles/validation.html)

Bias summarises matched events with equal participant weights; bars are 95%
participant bootstrap intervals. The coverage panel includes missed events
in its denominator. Reference types remain separate; these are not universal
clinical acceptance thresholds.
[Download SVG](https://cttir.github.io/gaitR/reference/figures/showcase-validation.svg).

The [validation article](https://cttir.github.io/gaitR/articles/validation.html)
separates manual annotations from force-plate contacts, tuning from held-out
trials, timing errors among matched events from missed events, and pooled
results from difficult subgroups such as slow walking and ramps. It also
reports force-plate discrepancies and missing estimates instead of hiding
them behind an overall average. Reproducible runners and accounting live in
[`validation/`](https://github.com/CTTIR/gaitR/blob/main/validation/README.md).

The bundled example walking recordings and normative reference are CC0 data from
[Van Criekinge et al. (2023)](https://doi.org/10.1038/s41597-023-02767-y).
Installed import examples also include a short [Motion-BIDS recording (CC0)](https://github.com/CTTIR/gaitR/blob/main/inst/extdata/bids-motion/README.md)
and an [Insole-GAITRite clip (CC BY 4.0)](https://github.com/CTTIR/gaitR/blob/main/inst/extdata/insole-gaitrite/README.md),
with original values, attribution and provenance. The [data-sources article](https://cttir.github.io/gaitR/articles/data-sources.html)
shows their clocks, missing samples and raw sensor channels. Other format examples
are simulated; numerical method fixtures retain their own source records in
[`tests/testthat/fixtures/`](https://github.com/CTTIR/gaitR/tree/main/tests/testthat/fixtures). No proprietary recordings
are included. Each processing step is recorded in `gait_history()`.

## Learn more

- [Get started](https://cttir.github.io/gaitR/articles/gaitR.html): file to parameters, QC and figures.
- [Data sources](https://cttir.github.io/gaitR/articles/data-sources.html): formats, units, projection and confidence.
- [Clinical showcase](https://cttir.github.io/gaitR/articles/showcase.html): two worked examples and normative context.
- [3D reconstruction](https://cttir.github.io/gaitR/articles/reconstruction-3d.html): geometry, forces, animation and interactive inspection.
- [Validation](https://cttir.github.io/gaitR/articles/validation.html): reference definitions, denominators and limitations.
- [Measurement comparison](https://cttir.github.io/gaitR/articles/method-comparison.html): clocks, alignment and calibrated projection.
- [Reliability](https://cttir.github.io/gaitR/articles/reliability.html): ICC definitions, measurement error and agreement.
- [Waveforms and symmetry](https://cttir.github.io/gaitR/articles/waveform-comparison.html): amplitude, offset and phase differences.
- [Studies and visits](https://cttir.github.io/gaitR/articles/studies.html): trial identity, paired change and reference strata.
- [Gait Deviation Index](https://cttir.github.io/gaitR/articles/gait-deviation-index.html): original calculation with a supplied verified reference.
- [Python](https://cttir.github.io/gaitR/articles/python.html): round trips and preservation boundaries.

## Licence and citation

MIT. Use `citation("gaitR")` and record the package version and source commit
with each analysis. Showcase figures are regenerated with
`Rscript tools/showcase-figures.R`; source settings and hashes are in
[`tools/figure-manifest.csv`](https://github.com/CTTIR/gaitR/blob/main/tools/figure-manifest.csv). The validation panel
uses [`validation/figure.R`](https://github.com/CTTIR/gaitR/blob/main/validation/figure.R) and its separate
[`figure manifest`](https://github.com/CTTIR/gaitR/blob/main/validation/figure-manifest.csv).
