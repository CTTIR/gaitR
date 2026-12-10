# Changelog

## gaitR (development version)

- [`gait_widget()`](https://cttir.github.io/gaitR/reference/gait_widget.md)
  adds optional, offline-capable 3D inspection with linked curves, event
  navigation, camera presets, keyboard playback controls, static
  fallback and view/data export. The README uses four equal camera tiles
  above aligned angle and force traces. The static SVG preview does not
  require Cairo or a display server.
- Event comparison uses maximum-cardinality one-to-one matching before
  minimising timing error. Duplicate annotations cannot reuse
  detections; reports distinguish missed events from timing accuracy
  among matches.
- Velocity-event refinement interpolates only across a genuine threshold
  bracket and requires observed heel coordinates. Nearly equal
  subthreshold speeds no longer extrapolate event times outside the
  recording.
- Standard GPS requires complete variables; opt-in partial profiles
  carry explicit labels, counts and missing-variable columns.
- The app resolves its actual processing configuration before exporting
  scripts, includes keypoint frame rates, supports signal-only inputs
  and permits marker attachment when needed. Python interchange retains
  stream units/rates, missing character metadata and processing
  provenance.
- Image projection shares one camera translation across landmarks and
  preserves gaps and the recording clock. Stick figures retain
  recognised keypoint hips and break edges at missing landmarks.
- Mean gait curves retain phases missing from every cycle as visible
  gaps; anatomical sides use line styles as well as colours.
- Keypoint import preserves empty boundary frames, handles confidence
  aliases when selecting a person, validates conversion settings and
  requires an explicit image width for mirroring. Per-frame person
  selection does not establish identity tracking.
- Figures share reproducible recipes and accessible descriptions; the
  unreleased documentation lives at the website root with
  development-link redirects. Author names use initials consistently.
- Explicit clock synchronisation, drift fitting, gap-aware resampling,
  orientation-preserving landmark alignment and calibrated pinhole
  projection support measurement-comparison workflows.
- Reliability reports specify the ICC model, definition and unit, with
  confidence intervals, SEM and MDC. Agreement supports independent
  pairs and repeated paired measurements with participant-level
  resampling.
- Study containers retain participant, visit and trial identity. Paired
  changes use equal trial weighting; stratified references retain equal
  participant weighting and explicit total/finite contributor counts.
- Motion-BIDS import reads one tracking system with explicit sidecars,
  preserves scalar units and device clocks, and inserts missing grid
  rows without interpolation. Metric position triplets require explicit
  opt-in.
- The release-specific Insole-GAITRite reader imports one foot’s raw
  scalar channels at an explicitly nominal clock. Reference contacts and
  auxiliary synchronization metadata remain separate until clocks are
  established. Quoted control bytes in reference files no longer
  truncate contacts on Windows.
- Aligned waveform comparisons report bias, MAE, RMSE, maximum error,
  correlation and missingness without hidden temporal alignment. Scalar
  symmetry reports fixed left-minus-right conventions and explicit zero
  or missing-value statuses.
- The original Gait Deviation Index calculation is available with a
  supplied, independently verified original feature basis and control
  reference. Inputs require the complete labelled 51-phase grid in
  degrees. No coefficients or control data are bundled, and a fitted PCA
  basis is not substituted.
- Lab-space constructors and point setters convert recognised metres and
  centimetres to millimetres. Unsupported spatial units fail before
  metrics; model angles and other non-spatial point units retain their
  meaning.
- C3D writing rejects analog sampling rates that are not positive
  integer multiples of the point rate, preventing silent changes to
  analog duration.
- Event-frame validation accepts either nearest sample at exact
  half-frame ties, avoiding platform-dependent rounding failures without
  changing times.
- The documented Kuopio marker set has a gated role fallback and
  measured cluster views. Its complete pelvis-cluster centroid tracks
  progression; it is not presented as an anatomical hip centre.
  Recordings without usable geometry now stop with a clear message
  instead of internal plotting errors.

### Validation across open datasets and a published calculator

- [`gait_read_c3d()`](https://cttir.github.io/gaitR/reference/gait_read_c3d.md)
  typed all model outputs as markers (point type labels were read with
  length 0); angles, moments and powers now get their type and unit
  again. Positions stored in m or cm are converted to mm on reading (C3D
  and ‘Vicon Nexus’ CSV). Events without a context take the side from
  the label (`LHS`, `RTO`). Analog offsets of unsigned data are read
  unsigned.

- [`gait_profile_score()`](https://cttir.github.io/gaitR/reference/gait_profile_score.md):
  the overall score counts the pelvis once (15 Gait Variable Scores, as
  in Baker et al. 2009); before, it averaged 18. Checked against the
  GDI-GPS calculator of Baker (2009): identical to 1e-14 degrees.

- [`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
  marks cycles that span more than one stride (`opposite_events`) or are
  more than 1.5 times as long as the median cycle (`long`) as invalid.

- [`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md)
  no longer bridges gaps of more than `max_gap` frames (default 5); such
  curves become `NA` with a message.

- [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
  does not interpolate heel positions across marker gaps.

- [`gait_write_c3d()`](https://cttir.github.io/gaitR/reference/gait_write_c3d.md)
  writes the force platform parameters and the units of angles, forces,
  moments and powers.

- Side names are parsed the same way everywhere (`L_IAS`,
  `hip_flexion_l`, `knee_left_angle`, `LeftKnee`); more marker names are
  recognised (`ASIS_R`, `HEEL_L`, `MTH1_L`, `L.MT1`, `LCAL`, `L5TH`).

- [`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md)
  accepts trials with analog data only.

- [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/reference/plot_skeleton_3d.md)
  draws the reconstructed body in perspective from any camera angle, one
  instant or stroboscopic, with floor, force plates, shadows, heel paths
  and the ground reaction force vector;
  [`plot_butterfly()`](https://cttir.github.io/gaitR/reference/plot_butterfly.md)
  draws the butterfly diagram of the ground reaction force;
  [`gait_animate()`](https://cttir.github.io/gaitR/reference/gait_animate.md)
  writes an animated GIF of the skeleton next to joint angles and the
  vertical force (needs ‘gifski’).

- [`gait_forceplates()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  returns the ground reaction force, the centre of pressure and the free
  moment in the lab for C3D plate types 1 to 4 (type 3 Kistler, type 4
  with calibration matrix). `FORCE_PLATFORM:ORIGIN` is read in both sign
  conventions, the plate axes are re-orthogonalised, force and moment
  units are converted in any spelling (`"N.m"`, `"Nm"`, `"kN"`), and
  `zero` chooses how the unloaded offset is removed. Checked against
  ‘Visual3D’ on 1,969 trials of Fukuchi et al. (2018): type 3 within 1.6
  N and 0.7 mm (median). Type 4 has a zero median difference but a large
  discrepancy in an affected subset; see the validation article for the
  separate independent-reader investigation.

- [`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/reference/gait_treadmill_to_overground.md)
  adds the belt movement back to treadmill trials (belt speed on 304 of
  305 trials at most 2.52 % off the set speed, median 0.4 to 1.5 %
  high). The `"velocity"` event method and the stride and step lengths
  of
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
  use it automatically on a treadmill;
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  finds contacts on instrumented treadmills.

- `gait_animate(views = "standard")` shows the same reconstruction from
  three points of view at once (oblique, side, front); custom views
  support the README’s four-view layout with common physical scale.

- [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/reference/plot_skeleton_3d.md)
  and
  [`plot_butterfly()`](https://cttir.github.io/gaitR/reference/plot_butterfly.md)
  build the skeleton from marker roles, so ISB, Plug-in Gait, OpenCap
  and keypoint names all work, and cope with trials without a pelvis or
  heel marker.

- `vancriekinge_trials` keep the full-body markers and the ‘Plug-in
  Gait’ joint centres (`LHJC`, `LKJC`, `LAJC`, `LSJC`, `LEJC`, `LWJC`
  and right side) and `CentreOfMass`.

- [`gait_app()`](https://cttir.github.io/gaitR/reference/gait_app.md)
  opens a local ‘shiny’ app (bound to 127.0.0.1) for the whole chain:
  example, simulated or uploaded trials, processing settings, events
  against file and force-plate references, curves with a normative band,
  Gait Profile Score, spatiotemporal parameters, stick figures, residual
  analysis, downloads and an R script that reproduces the settings.

- Example data from Van Criekinge et al. (2023), released under CC0:
  `vancriekinge_trials` (three trials of an able-bodied adult and of a
  person after stroke) and `vancriekinge_reference` (mean and SD of 138
  able-bodied adults, kinetics only from cycles on a force plate).

- [`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md)
  builds normative bands from several people, counting each person once;
  [`gait_profile_score()`](https://cttir.github.io/gaitR/reference/gait_profile_score.md)
  computes Gait Variable Scores and the Gait Profile Score (Baker et
  al. 2009);
  [`plot_gait_profile()`](https://cttir.github.io/gaitR/reference/plot_gait_profile.md)
  draws the Movement Analysis Profile.

- [`gait_compare_events()`](https://cttir.github.io/gaitR/reference/gait_compare_events.md)
  matches detected events to a reference (file or force plates) and
  reports bias, SD and mean absolute error.

- [`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
  marks cycles that start on a force plate (`force_plate`), where joint
  moments and powers are valid.

- Graphics reworked: clinical panel names and units, mean ± SD bands,
  events drawn on the heel trajectories with reference tracks,
  stroboscopic stick figures in walking direction,
  [`plot_residual_cutoff()`](https://cttir.github.io/gaitR/reference/plot_residual_cutoff.md),
  and group comparisons in
  [`plot_spatiotemporal()`](https://cttir.github.io/gaitR/reference/plot_spatiotemporal.md).
  Joint powers use the ‘Plug-in Gait’ total power component
  automatically.

- Readers keep only the file name as provenance, never the directory
  path.

- Anthropometry from C3D files is rounded to remove 32-bit float noise;
  keypoint tables without a valid `rate` give an informative error.

- [`gait_simulate()`](https://cttir.github.io/gaitR/reference/gait_simulate.md)
  places the knee by two-segment inverse kinematics.

- New article “A tour of gaitR with open data”.

- New default event method `"velocity"`: foot strike from heel speed
  below 0.35 times the walking speed (after Ghoussayni et al. 2004),
  foot off after Zeni et al. (2008). Validated on Schreiber and
  Moissenet (2019), 50 adults at five speeds; the scripts and results
  are in `validation/`.

- [`gait_forceplates()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  and
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  derive reference foot strike and foot off from force plates in C3D
  files, using only clean single-foot contacts.

- TRC files without a `PathFileType` line (Vicon Nexus exports) are
  read, and the vertical axis of TRC files is detected instead of
  assumed.

- Validation in Parkinson’s disease (Viglialoro et al. 2025) and in hip
  osteoarthritis before and after arthroplasty (Bertaux et al. 2022).

- C3D events without a time are dropped; the default event method no
  longer fails on trials in which no foot strike can be refined.

- ISB and CAST marker names (`FCC`, `FM1`, `FM2`, `FAL`, `FLE`, `IAS`,
  `IPS`) are recognised.

- Event names from different systems (`Foot Strike1`, `Heel Strike`,
  `Initial Contact`, `Toe Off`) are harmonised to `foot_strike` and
  `foot_off`.

- C3D labels with several subject prefixes: the prefix of the measured
  subject is removed, further subjects or props get `S2:`, `S3:` (found
  on the Van Criekinge et al. 2023 data).

- Validation on Van Criekinge et al. (2023), Vicon ‘Plug-in Gait’, 138
  able-bodied adults and 50 people after stroke, as an independent test.

- Reading C3D with `engine = "c3dr"` uses the frame rate and residuals
  stored by ‘c3dr’.

## gaitR 0.1.0

First release.

- One data model for gait trials
  ([`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md))
  with points, signals, analog channels, events, cycles, units, sampling
  rates and a processing log.
- Readers for C3D (pure R; optional engines **c3dr** and Python
  **ezc3d**), ‘Vicon Nexus’ CSV exports, ‘OpenSim’ and ‘OpenCap’ TRC and
  MOT/STO files, and pose estimation keypoints (‘MediaPipe’, ‘OpenPose’,
  COCO, Halpe; JSON, directories, long and wide tables). Further readers
  can be registered with
  [`gait_register_reader()`](https://cttir.github.io/gaitR/reference/gait_register_reader.md).
- C3D writer that omits person metadata
  ([`gait_write_c3d()`](https://cttir.github.io/gaitR/reference/gait_write_c3d.md));
  marker and analog channel labels are retained and need review before
  sharing.
- Gap filling, zero-lag Butterworth filtering with Winter’s correction
  for dual-pass filtering, residual analysis, walking direction, pass
  and turn detection, treadmill recognition.
- Gait events after Zeni et al. (2008) and O’Connor et al. (2007), cycle
  segmentation with documented rejection reasons, time normalisation.
- Spatiotemporal parameters with summaries (mean, SD, coefficient of
  variation, symmetry index), projected 2D joint angles and foot
  progression.
- ‘ggplot2’ graphics in the CTTIR design with colour-vision-safe side
  colours.
- Simulated gait with known truth
  ([`gait_simulate()`](https://cttir.github.io/gaitR/reference/gait_simulate.md),
  [`gait_to_image()`](https://cttir.github.io/gaitR/reference/gait_to_image.md)),
  de-identification
  ([`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md))
  and exchange with Python
  ([`gait_to_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md),
  [`gait_from_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md)).
