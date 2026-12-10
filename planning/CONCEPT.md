# gaitR: concept

Status: draft 0.1, 2026-12-10. Language of the package: en-GB.

`gaitR` is an R package for clinical gait analysis: it reads data from many acquisition systems into one
data model, processes it with documented and validated methods, computes clinical gait parameters and
reliability or agreement statistics, and produces publication and report graphics. It is aimed at clinical
research groups in orthopaedics, trauma surgery, sports medicine and rehabilitation that use more than one
gait system and need to compare them, follow patients over time or pool data across studies.

## 1. Problem and gap

- Gait data arrive in incompatible formats: marker-based motion capture (C3D, vendor CSV/TSV), musculoskeletal
  modelling files (OpenSim), surface topography systems, pressure walkways and treadmills, wearables (IMU)
  and, increasingly, markerless video pose estimation (2D/3D keypoints from tablet or smartphone video).
- The clinical evaluation chain (events, normalisation, parameters, normative comparison, reliability,
  agreement between systems) is re-implemented ad hoc in every project, often in Python or MATLAB scripts.
- R has building blocks (`c3dr` for C3D, `signal` for filtering, `fda` for functional data, `irr` for ICCs) but
  no package that covers the whole chain for clinical studies. Most mature open tools are Python (pyCGM2,
  gaitpy, spm1d, Mobilise-D pipelines) or MATLAB (biomechZoo, BTK).
- Method comparison between markerless video systems and the marker-based gold standard is a fast-growing
  question (validity, out-of-plane error such as limb rotation, event detection error). It needs reusable,
  transparent tooling that works on exported raw data and never on vendor code.

## 2. Goals and non-goals

Goals

1. One data model (`gait_trial`) for marker, model-output, keypoint, force/pressure, IMU and EMG data with
   explicit units, sampling rates, coordinate frame and provenance.
2. Readers for the systems that matter clinically (section 4), plus a reader registry so that other packages
   (including private, vendor-specific extensions) can add formats without changing `gaitR`.
3. A validated processing chain: gap filling, filtering, gait event detection, cycle segmentation, time
   normalisation.
4. Clinical outputs: spatiotemporal parameters, kinematic summaries, symmetry indices, gait deviation
   indices, comparison with normative references.
5. Statistics for gait studies: reliability (ICC, SEM, MDC), agreement (Bland-Altman including repeated
   measures, CMC), waveform statistics (1D SPM, functional data), longitudinal summaries.
6. Visualisation: gait-cycle curves with normative bands, spatiotemporal panels, symmetry, Bland-Altman,
   stick figures and animations, clinical one-page reports.
7. CRAN quality, en-GB documentation, CTTIR v5 design language, reproducible examples on synthetic or openly
   licensed data only.

Non-goals (v1)

- No re-implementation of proprietary biomechanical models (for example Plug-in Gait). `gaitR` uses the model
  outputs stored in the files and offers an optional bridge to open implementations (pyCGM2 via
  `reticulate`).
- No pose estimation from video inside the package. `gaitR` reads keypoints produced by external tools
  (MediaPipe, OpenPose, RTMPose/MMPose, OpenCap).
- No reverse engineering of vendor software and no vendor code. Vendor-specific readers ship only for
  documented or openly described export formats, or in separate extension packages.
- No medical device functionality (no automated diagnosis). Outputs are research measurements.

## 3. Users and use cases

| Use case | What `gaitR` delivers |
|---|---|
| Lab gait analysis (Vicon, Qualisys, Motion Analysis, OptiTrack) | C3D import with model outputs and analog channels, events, cycles, kinematic curves, GDI/GPS/MAP, report |
| Markerless vs marker-based validation | Synchronisation, spatial alignment, projection of 3D markers into the camera plane, per-joint and per-phase error, effect of limb rotation on frontal-plane angles, Bland-Altman, ICC, SPM |
| Test-retest reliability of any system | ICC(2,1)/(3,1) with CIs, SEM, MDC95, sample size (Bonett 2002), reliability tables |
| Agreement between two clinical systems (for example video app vs surface topography) | Method comparison without assuming either system is the gold standard (Bland-Altman, Deming/Passing-Bablok, ICC(A,1)) |
| Prospective clinical cohorts (ACL, osteotomy, arthroplasty, fractures) | Longitudinal storage of sessions, change scores against MDC, link to PROMs (IKDC, KOOS, SF-36), trajectories |
| Symmetry after unilateral surgery | Limb symmetry index and alternatives (symmetry index, ratio, log ratio, symmetry angle), with warnings about the contralateral reference |
| Surface topography / spine and pelvis in motion | Readers for DIERS 4D motion exports with QC of invalid frames, pelvis and trunk parameters, standing vs walking |
| Wearables in the field (soldier or athlete cohorts) | IMU readers, gait bouts, cadence, stride time variability, Mobilise-D style digital mobility outcomes |
| Pressure walkways and treadmills | Spatiotemporal parameters, foot pressure, centre of pressure, step maps |
| Normative reference building | Collect healthy-volunteer sessions into a versioned reference (mean ± SD curves, percentiles, age/speed stratification) |

## 4. Data sources (readers)

Priority: P1 = v0.1–0.2, P2 = v0.3–0.4, P3 = later or extension package.

| System / format | Typical content | File types | Route | Priority |
|---|---|---|---|---|
| C3D (Vicon Nexus, Qualisys, Motion Analysis, OptiTrack, Theia3D export) | markers, model outputs (Plug-in Gait/CGM angles, moments, powers), analogs (force plates, EMG), events, subject parameters | `.c3d` | `c3dr` (MIT, CRAN) plus own parameter-group parsing | P1 |
| Vicon Nexus ASCII export | trajectories, model outputs, devices | `.csv` | own reader | P1 |
| OpenSim / OpenCap | markers, inverse kinematics, inverse dynamics, muscle analysis | `.trc`, `.mot`, `.sto`, OpenCap session zip | own reader | P1 |
| 2D/3D pose keypoints | MediaPipe Pose (33 landmarks), OpenPose BODY_25, COCO-17, Halpe-26, RTMPose | `.json`, `.csv`, `.npy` via `reticulate` optional | keypoint schema mapping to a common skeleton | P1 |
| DIERS 4D motion / formetric (Dicam export) | spine and pelvis surface parameters, standing and walking, treadmill pressure (pedogait) | UTF-16LE tab text | own reader, known quirks handled | P1 |
| Qualisys Track Manager | markers, 6DOF, analogs | `.tsv` | own reader | P2 |
| Pressure walkway / treadmill (GAITRite, Zebris FDM/FDM-T, h/p/cosmos, OptoGait) | footfalls, spatiotemporal parameters, pressure | `.csv`, `.txt`, `.xml` exports | own readers | P2 |
| Plantar pressure insoles / plates (Novel pedar/emed, Tekscan) | pressure frames, CoP | ASCII export | own readers | P3 |
| IMU suits and sensors (Xsens MVN, APDM Opal/Mobility Lab, Noraxon, Axivity, ActiGraph) | orientation, acceleration, gyroscope, segment kinematics | `.mvnx`, `.h5`, `.csv`, `.cwa`, `.gt3x` | own readers, `read.gt3x` optional, `hdf5r` optional | P2 |
| EMG (Delsys, Noraxon, Cometa, via C3D analog channels) | raw EMG | `.c3d`, `.csv` | analog channel interface | P2 |
| BIDS motion (BIDS 1.9) | standardised motion datasets | `*_motion.tsv`, `channels.tsv` | reader and writer | P2 |
| Commercial markerless apps (tablet/smartphone gait apps) | keypoints, summary reports | vendor JSON/PDF | only with written approval of the vendor, as an extension package; generic keypoint readers cover the open part | P3 |

Reader contract: every reader returns a validated `gait_trial`, records the source file hash and reader
version in `provenance`, converts to SI-based internal units (mm, degrees, seconds, newtons), keeps the
original coordinate frame and stores the transform to the `gaitR` lab frame.

`gait_read()` dispatches on extension and sniffed content; `gait_register_reader()` lets other packages add
formats (`gaitR.<vendor>` extension packages).

## 5. Data model

S3 classes with a validator (`vctrs`-style checks), arrays for speed, long tibbles for users.

```
gait_trial
├── meta        subject_id (pseudonymised), session, trial, condition, system, device, date (optional)
├── frame       sampling rates per stream, n_frames, start time, lab coordinate frame, units
├── points      array [frame × point × xyz] for markers and model outputs (with point type: marker/angle/moment/power/virtual)
├── keypoints   array [frame × landmark × (x, y, [z], confidence)], skeleton schema, camera (intrinsics/extrinsics if known)
├── analogs     matrix [sample × channel] (force plates, EMG, IMU), channel table
├── events      tibble: side, type (foot_strike, foot_off, ...), time, frame, source (file/algorithm/manual), method
├── cycles      tibble of cycles: side, start, end, valid flag, reason
├── params      tibble of derived parameters (name, side, value, unit, method, cycle)
├── qc          tibble of quality flags (gaps, invalid frames, detection confidence, outliers)
└── provenance  file, sha256, reader + version, processing log (every step with arguments)
```

Containers

- `gait_session` (several trials of one subject and visit) and `gait_study` (many sessions, with a subject and
  visit table) with `bind`, `filter`, `summarise` methods.
- Long-format accessors: `gait_points_long()`, `gait_cycles_long()` (0–100 % normalised curves),
  `gait_params()`.
- Storage: `gait_write()` / `gait_read_store()` to a folder layout (Parquet via `arrow` if installed, else
  RDS) that mirrors BIDS motion, so large studies stay on disk and are queryable.

Conventions

- Side is always anatomical (`left`/`right`), never image side. Keypoint readers convert image-side labels.
- Joint angle naming follows ISB recommendations; mapping tables for Plug-in Gait/CGM, OpenSim and keypoint
  skeletons are exported data (`gait_mappings`).
- Pseudonymisation: `gait_deidentify()` removes names and dates from C3D `SUBJECTS`/`PROCESSING` groups and
  file names and records a salted hash. Readers warn when a file contains a person name.

## 6. Processing chain

| Step | Functions | Methods |
|---|---|---|
| Gap filling | `gait_fill_gaps()` | linear, cubic spline, pattern fill (rigid cluster), max gap length |
| Filtering | `gait_filter()` | zero-lag Butterworth; cut-off via Winter residual analysis (`gait_residual_cutoff()`) |
| Resampling and synchronisation | `gait_resample()`, `gait_sync()` | resample streams to common rate; cross-correlation of band-passed signals around the expected cadence, event-based alignment, manual offsets; reports lag and correlation |
| Coordinate frames | `gait_align_progression()` | detect walking direction and turns, rotate to progression frame, drop turnaround frames |
| Gait events | `gait_detect_events()` | force-plate threshold; Zeni et al. 2008 (coordinate-based); O'Connor et al. 2007 (foot velocity); Ghoussayni et al. 2004; IMU methods (shank gyroscope, Salarian 2004; Trojaniello 2014); keypoint variants of Zeni; pelvis-vertical rhythm as fallback; plausibility checks (stride time range, alternation) |
| Cycles | `gait_cycles()`, `gait_normalise()` | stride segmentation per side, validity rules, 0–100 % (101 points) time normalisation, optional amplitude normalisation |
| Kinematics from markers or keypoints | `gait_angle_2d()`, `gait_foot_progression()`, `gait_segment_angles()` | projected frontal/sagittal angles (FPPA, knee varus/valgus), foot progression from heel–toe vector, segment angles; full 3D model kinematics only from file outputs or the pyCGM2 bridge |
| Spatiotemporal parameters | `gait_spatiotemporal()` | speed, cadence, step and stride length, step width, stance/swing/double support %, walk ratio, variability (SD, CV), symmetry |
| Indices | `gait_gdi()`, `gait_gps()`, `gait_map()` | Gait Deviation Index (Schwartz & Rozumalski 2008), Gait Profile Score and Movement Analysis Profile (Baker et al. 2009) against a chosen reference |
| Symmetry | `gait_symmetry()` | LSI, symmetry index (Robinson), ratio, gait asymmetry (log ratio), symmetry angle (Zifchock), with reference choice (contralateral, pre-operative, normative) |
| Quality control | `gait_qc()` | gap share, residuals, invalid-frame sentinels, event plausibility, keypoint confidence, per-cycle flags; QC table and plot |

Every function appends to `provenance$log`, so a trial can print exactly what was done to it
(`gait_history()`), and `gait_pipeline()` runs a declared list of steps on a study.

## 7. Method comparison module (markerless vs marker-based, system A vs system B)

This is the module that gives `gaitR` its distinctive scientific use. It works only on exported coordinates and
parameters of both systems.

1. Temporal alignment: `gait_sync()` across different rates (for example 120 Hz markers vs 30 fps video).
2. Landmark correspondence: mapping table between marker sets and keypoint skeletons (joint centres from
   markers, for example hip joint centre per Harrington, knee and ankle midpoints).
3. Spatial alignment: Kabsch/Procrustes per frame or per trial; for 2D video, camera calibration (DLT from
   known markers) and projection of 3D markers into the image plane (`gait_project_to_camera()`).
4. Error decomposition: per joint, per gait phase and per condition; out-of-plane error model: how limb
   rotation (hip rotation, foot progression angle) distorts 2D-projected frontal-plane angles, with an
   analytic projection model and an empirical regression (`gait_rotation_error()`).
5. Event agreement: event timing differences between systems in ms and % cycle.
6. Statistics: Bland-Altman with repeated measures (Bland & Altman 2007), ICC(A,1)/(C,1), CMC, RMSE/MAE,
   Deming and Passing-Bablok regression, 1D SPM on waveform differences.
7. Correction models (exploratory): calibrated correction of 2D angles as a function of estimated rotation,
   validated with leave-one-subject-out cross-validation; reported as research tools, never as device
   corrections.

## 8. Statistics for gait studies

- Reliability: `gait_icc()` (Shrout-Fleiss and McGraw-Wong forms with CIs), `gait_sem()`, `gait_mdc()`,
  `gait_reliability_table()`; sample size for ICC studies (Bonett 2002; Zou 2012).
- Agreement: `gait_bland_altman()` (classic, proportional bias, repeated measures), `gait_cmc()`.
- Waveforms: `gait_spm()` (1D statistical parametric mapping, nonparametric permutation in pure R; optional
  bridge to Python `spm1d` for random field theory), functional data (`fda`) helpers.
- Longitudinal: change against MDC, responder classification, trajectory plots; modelling stays in standard
  tools (`lme4`, `glmmTMB`), `gaitR` prepares the data.
- Integration with the CTTIR `infer*` suite for tables and reporting.

## 9. Normative references

- `gait_reference` objects: mean and SD (or percentile) curves per variable and side, plus spatiotemporal
  norms, stratified by age, sex and speed where available; with source, licence and version.
- `gait_reference_build()` builds a reference from a local healthy-volunteer study.
- Bundled references only from openly licensed datasets after a licence check (candidates: Fukuchi et al.
  2018; Van Criekinge et al. 2023; Horst et al. 2019), shipped as a small companion data package
  (`gaitRdata`) to keep `gaitR` within CRAN size limits.
- Speed matching: references can be interpolated by walking speed (speed strongly changes kinematics).

## 10. Visualisation

Built on `ggplot2` with CTTIR v5 themes (`reflowR`/`themakR` tokens). Left/right colours follow an option:
CTTIR Okabe-Ito pair (default, colour-blind safe) or the clinical convention (left red, right green).

| Plot | Function |
|---|---|
| Kinematic/kinetic curves over the gait cycle with normative band, toe-off line, per side, overlay of sessions | `plot_gait_curves()` |
| Clinical kinematics grid (pelvis, hip, knee, ankle, foot in three planes) | `plot_gait_grid()` |
| Spatiotemporal panel and step map (footprints) | `plot_spatiotemporal()`, `plot_footsteps()` |
| Symmetry and LSI with thresholds | `plot_symmetry()` |
| GDI/GPS and Movement Analysis Profile bar chart | `plot_map()` |
| Bland-Altman, agreement scatter, ICC forest plot | `plot_bland_altman()`, `plot_agreement()`, `plot_reliability()` |
| SPM result (t-curve with threshold and clusters) | `plot_spm()` |
| Markerless vs marker overlay per frame, error by gait phase, error vs rotation | `plot_method_comparison()` |
| QC dashboard of a trial | `plot_qc()` |
| Stick figure (2D/3D), animation, video overlay of keypoints | `plot_stick()`, `gait_animate()` (`gganimate` optional), `gait_widget()` (HTML/three.js) |
| Longitudinal change of a patient against MDC | `plot_trajectory()` |

Reports: `gait_report()` renders a Quarto clinical one-pager per session (identifier, parameters, curves
against reference, symmetry, QC, comments) and a study-level report; English and German labels.

Optional interactive app (later): Shiny viewer for a study folder (load, QC, events check, plots), via
`shinylaunchR`.

## 11. Package architecture

```
R/
  read_*.R          one file per format; reader registry (registry.R)
  trial.R           gait_trial class, validator, print/summary/format, accessors
  session.R study.R containers, store (arrow/RDS)
  process_*.R       gaps, filter, sync, frames, events, cycles, normalise
  params_*.R        spatiotemporal, angles, symmetry, indices
  compare_*.R       method comparison
  stats_*.R         icc, sem/mdc, bland-altman, cmc, spm
  reference.R       normative references
  plot_*.R report.R
  deidentify.R provenance.R mappings.R
inst/extdata/       small synthetic example files per format (generated by data-raw/)
data-raw/           scripts that simulate trials (no real participant data)
vignettes/          getting started; Vicon C3D pipeline; markerless vs marker comparison; reliability study;
                    longitudinal cohort; DIERS surface topography; wearables; building a reference
tests/testthat/     reader round trips, known-answer tests, snapshot tests for plots
```

Dependencies

- Imports (lean): `c3dr`, `cli`, `rlang`, `vctrs`, `tibble`, `dplyr`, `tidyr`, `ggplot2`, `jsonlite`,
  `signal`.
- Suggests (all guarded with `rlang::check_installed()`): `arrow`, `hdf5r`, `read.gt3x`, `fda`, `irr`,
  `gganimate`, `plotly`, `htmlwidgets`, `quarto`, `reticulate`, `xml2`, `readxl`, `patchwork`, `shiny`,
  `lme4`.

Quality gates

- Known-answer tests: event detection and spatiotemporal parameters on synthetic trials with known truth;
  ICC/SEM/MDC against published worked examples and `irr`; Bland-Altman against the 1986/2007 examples; GDI
  against the published algorithm on a reference dataset; filters against `signal::filtfilt`.
- Cross-validation against established tools on open datasets (pyCGM2/BTK event and parameter outputs,
  spm1d results) recorded as a validation report vignette.
- R CMD check clean (`--as-cran`), CI on Linux/macOS/Windows, pkgdown site in the CTTIR v5 design, `goodpractice`,
  coverage > 85 %.
- No real participant data in the repository or the built package; example files are simulated.

## 12. Roadmap

| Version | Content | Done when |
|---|---|---|
| 0.1 | data model, C3D (via `c3dr`), Vicon CSV, OpenSim/OpenCap, generic keypoint JSON/CSV, filtering, Zeni/O'Connor events, cycles, normalisation, spatiotemporal parameters, curve plots, deidentify | synthetic pipeline vignette runs end to end; known-answer tests pass |
| 0.2 | method comparison module (sync, correspondence, projection, rotation error, event agreement), Bland-Altman, ICC/SEM/MDC, reliability tables, DIERS reader with QC | comparison vignette on simulated rotated gait; reproduces a published agreement example |
| 0.3 | references (`gaitRdata`), GDI/GPS/MAP, symmetry indices, longitudinal helpers, Quarto report | clinical report for a simulated patient; GDI validated |
| 0.4 | Qualisys, pressure walkways/treadmills, IMU readers, BIDS motion read/write, store (arrow) | multi-system study vignette |
| 0.5 | 1D SPM (permutation), animations/widget, Shiny viewer | CRAN submission |
| later | EMG processing, pyCGM2 bridge, plantar pressure, vendor extension packages | as needed |

## 13. Open decisions

1. Data model backend: base arrays + S3 (proposed) vs `data.table`/`arrow` throughout.
2. Licence: MIT (CTTIR default; `c3dr` is MIT, so no conflict) vs GPL-3.
3. Bundled normative data: which open datasets, after licence review; separate `gaitRdata` package.
4. Python bridges (spm1d, pyCGM2): optional via `reticulate`, or pure R only.
5. Name check: `gaitR` is free on CRAN and on GitHub under CTTIR (checked 2026-12-10).
6. Default left/right colour convention.
