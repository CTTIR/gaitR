# Changelog

## gaitR (development version)

- [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md)
  draws the reconstructed body in perspective from any camera angle, one
  instant or stroboscopic, with floor, force plates, shadows, heel paths
  and the ground reaction force vector;
  [`plot_butterfly()`](https://cttir.github.io/gaitR/dev/reference/plot_butterfly.md)
  draws the butterfly diagram of the ground reaction force;
  [`gait_animate()`](https://cttir.github.io/gaitR/dev/reference/gait_animate.md)
  writes an animated GIF of the skeleton next to joint angles and the
  vertical force (needs ‘gifski’).

- [`gait_forceplates()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
  returns the ground reaction force and the centre of pressure in the
  lab for type 2 plates.

- `vancriekinge_trials` keep the full-body markers and the ‘Plug-in
  Gait’ joint centres (`LHJC`, `LKJC`, `LAJC`, `LSJC`, `LEJC`, `LWJC`
  and right side) and `CentreOfMass`.

- [`gait_app()`](https://cttir.github.io/gaitR/dev/reference/gait_app.md)
  opens a local ‘shiny’ app (bound to 127.0.0.1) for the whole chain:
  example, simulated or uploaded trials, processing settings, events
  against file and force-plate references, curves with a normative band,
  Gait Profile Score, spatiotemporal parameters, stick figures, residual
  analysis, downloads and an R script that reproduces the settings.

- Example data from Van Criekinge et al. (2023), released under CC0:
  `vancriekinge_trials` (three trials of an able-bodied adult and of a
  person after stroke) and `vancriekinge_reference` (mean and SD of 138
  able-bodied adults, kinetics only from cycles on a force plate).

- [`gait_reference()`](https://cttir.github.io/gaitR/dev/reference/gait_reference.md)
  builds normative bands from several people, counting each person once;
  [`gait_profile_score()`](https://cttir.github.io/gaitR/dev/reference/gait_profile_score.md)
  computes Gait Variable Scores and the Gait Profile Score (Baker et
  al. 2009);
  [`plot_gait_profile()`](https://cttir.github.io/gaitR/dev/reference/plot_gait_profile.md)
  draws the Movement Analysis Profile.

- [`gait_compare_events()`](https://cttir.github.io/gaitR/dev/reference/gait_compare_events.md)
  matches detected events to a reference (file or force plates) and
  reports bias, SD and mean absolute error.

- [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)
  marks cycles that start on a force plate (`force_plate`), where joint
  moments and powers are valid.

- Graphics reworked: clinical panel names and units, mean ± SD bands,
  events drawn on the heel trajectories with reference tracks,
  stroboscopic stick figures in walking direction,
  [`plot_residual_cutoff()`](https://cttir.github.io/gaitR/dev/reference/plot_residual_cutoff.md),
  and group comparisons in
  [`plot_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/plot_spatiotemporal.md).
  Joint powers use the ‘Plug-in Gait’ total power component
  automatically.

- Readers keep only the file name as provenance, never the directory
  path.

- Anthropometry from C3D files is rounded to remove 32-bit float noise;
  keypoint tables without a valid `rate` give an informative error.

- [`gait_simulate()`](https://cttir.github.io/gaitR/dev/reference/gait_simulate.md)
  places the knee by two-segment inverse kinematics.

- New article “A tour of gaitR with open data”.

- New default event method `"velocity"`: foot strike from heel speed
  below 0.35 times the walking speed (after Ghoussayni et al. 2004),
  foot off after Zeni et al. (2008). Validated on Schreiber and
  Moissenet (2019), 50 adults at five speeds; the scripts and results
  are in `validation/`.

- [`gait_forceplates()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
  and
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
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
  ([`gait_trial()`](https://cttir.github.io/gaitR/dev/reference/gait_trial.md))
  with points, signals, analog channels, events, cycles, units, sampling
  rates and a processing log.
- Readers for C3D (pure R; optional engines **c3dr** and Python
  **ezc3d**), ‘Vicon Nexus’ CSV exports, ‘OpenSim’ and ‘OpenCap’ TRC and
  MOT/STO files, and pose estimation keypoints (‘MediaPipe’, ‘OpenPose’,
  COCO, Halpe; JSON, directories, long and wide tables). Further readers
  can be registered with
  [`gait_register_reader()`](https://cttir.github.io/gaitR/dev/reference/gait_register_reader.md).
- C3D writer without personal identifiers
  ([`gait_write_c3d()`](https://cttir.github.io/gaitR/dev/reference/gait_write_c3d.md)).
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
  ([`gait_simulate()`](https://cttir.github.io/gaitR/dev/reference/gait_simulate.md),
  [`gait_to_image()`](https://cttir.github.io/gaitR/dev/reference/gait_to_image.md)),
  de-identification
  ([`gait_deidentify()`](https://cttir.github.io/gaitR/dev/reference/gait_deidentify.md))
  and exchange with Python
  ([`gait_to_python()`](https://cttir.github.io/gaitR/dev/reference/gait_to_python.md),
  [`gait_from_python()`](https://cttir.github.io/gaitR/dev/reference/gait_to_python.md)).
