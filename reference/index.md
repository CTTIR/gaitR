# Package index

## Reading data

Read gait data from motion capture, modelling and pose estimation

- [`gait_read()`](https://cttir.github.io/gaitR/reference/gait_read.md)
  : Read gait data from any supported format
- [`gait_read_c3d()`](https://cttir.github.io/gaitR/reference/gait_read_c3d.md)
  : Read a C3D file
- [`gait_read_vicon_csv()`](https://cttir.github.io/gaitR/reference/gait_read_vicon_csv.md)
  : Read a 'Vicon Nexus' CSV export
- [`gait_read_trc()`](https://cttir.github.io/gaitR/reference/gait_read_trc.md)
  [`gait_read_mot()`](https://cttir.github.io/gaitR/reference/gait_read_trc.md)
  : Read 'OpenSim' and 'OpenCap' files
- [`gait_read_keypoints()`](https://cttir.github.io/gaitR/reference/gait_read_keypoints.md)
  : Read pose estimation keypoints
- [`gait_read_bids_motion()`](https://cttir.github.io/gaitR/reference/gait_read_bids_motion.md)
  : Read one Motion-BIDS tracking system
- [`gait_read_insole_gaitrite()`](https://cttir.github.io/gaitR/reference/gait_read_insole_gaitrite.md)
  : Read a clip from the published Insole-GAITRite release
- [`gait_keypoints_from_table()`](https://cttir.github.io/gaitR/reference/gait_keypoints_from_table.md)
  : Build a keypoint trial from a table
- [`gait_skeleton()`](https://cttir.github.io/gaitR/reference/gait_skeleton.md)
  : Keypoint skeletons
- [`gait_register_reader()`](https://cttir.github.io/gaitR/reference/gait_register_reader.md)
  [`gait_readers()`](https://cttir.github.io/gaitR/reference/gait_register_reader.md)
  : Register a reader for an additional format
- [`gait_add_signals()`](https://cttir.github.io/gaitR/reference/gait_add_signals.md)
  : Add scalar signals to a trial

## Data model

The gait_trial structure and access to its contents

- [`gait_trial()`](https://cttir.github.io/gaitR/reference/gait_trial.md)
  : Create a gait trial
- [`validate_gait_trial()`](https://cttir.github.io/gaitR/reference/validate_gait_trial.md)
  : Check a gait trial
- [`gait_n_frames()`](https://cttir.github.io/gaitR/reference/gait_properties.md)
  [`gait_time()`](https://cttir.github.io/gaitR/reference/gait_properties.md)
  [`gait_point_names()`](https://cttir.github.io/gaitR/reference/gait_properties.md)
  : Basic properties of a gait trial
- [`gait_point()`](https://cttir.github.io/gaitR/reference/gait_point.md)
  [`gait_points_long()`](https://cttir.github.io/gaitR/reference/gait_point.md)
  : Extract point trajectories
- [`gait_set_point()`](https://cttir.github.io/gaitR/reference/gait_set_point.md)
  : Add or replace points in a trial
- [`gait_window()`](https://cttir.github.io/gaitR/reference/gait_window.md)
  : Keep a time window of a trial
- [`gait_history()`](https://cttir.github.io/gaitR/reference/gait_history.md)
  : Processing history of a trial

## Processing

Gap filling, filtering, walking direction, passes and treadmill walking

- [`gait_fill_gaps()`](https://cttir.github.io/gaitR/reference/gait_fill_gaps.md)
  : Fill gaps in point trajectories
- [`gait_filter()`](https://cttir.github.io/gaitR/reference/gait_filter.md)
  : Low-pass filter trajectories without phase shift
- [`gait_residual_cutoff()`](https://cttir.github.io/gaitR/reference/gait_residual_cutoff.md)
  : Choose a filter cut-off by residual analysis
- [`gait_axes()`](https://cttir.github.io/gaitR/reference/gait_axes.md)
  : Laboratory axes of a trial
- [`gait_passes()`](https://cttir.github.io/gaitR/reference/gait_passes.md)
  : Detect straight walking passes
- [`gait_find_marker()`](https://cttir.github.io/gaitR/reference/gait_find_marker.md)
  : Find the point used for an anatomical role
- [`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/reference/gait_treadmill_to_overground.md)
  : Treadmill walking as overground walking

## Events and cycles

- [`gait_detect_events()`](https://cttir.github.io/gaitR/reference/gait_detect_events.md)
  : Detect gait events from kinematics
- [`gait_forceplates()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  : Force plates and force-plate gait events
- [`gait_compare_events()`](https://cttir.github.io/gaitR/reference/gait_compare_events.md)
  : Compare detected gait events with reference events
- [`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
  : Segment gait cycles
- [`gait_normalise()`](https://cttir.github.io/gaitR/reference/gait_normalise.md)
  : Time-normalise variables over gait cycles

## Parameters

- [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
  : Spatiotemporal gait parameters
- [`gait_spatiotemporal_summary()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal_summary.md)
  : Summarise spatiotemporal parameters
- [`gait_angle_2d()`](https://cttir.github.io/gaitR/reference/gait_angle_2d.md)
  [`gait_foot_progression()`](https://cttir.github.io/gaitR/reference/gait_angle_2d.md)
  : Projected joint angles and foot progression

## Measurement comparison

- [`gait_synchronise()`](https://cttir.github.io/gaitR/reference/gait_synchronise.md)
  : Align an acquisition clock using paired synchronisation anchors
- [`gait_resample()`](https://cttir.github.io/gaitR/reference/gait_resample.md)
  : Resample point-rate streams without bridging missing intervals
- [`gait_align_landmarks()`](https://cttir.github.io/gaitR/reference/gait_align_landmarks.md)
  : Fit an orientation-preserving rigid transform between landmarks
- [`gait_project_calibrated()`](https://cttir.github.io/gaitR/reference/gait_project_calibrated.md)
  : Project calibrated three-dimensional coordinates into an image
- [`gait_reliability()`](https://cttir.github.io/gaitR/reference/gait_reliability.md)
  : Reliability of repeated measurements
- [`gait_agreement()`](https://cttir.github.io/gaitR/reference/gait_agreement.md)
  : Agreement between paired measurements
- [`plot_gait_reliability()`](https://cttir.github.io/gaitR/reference/plot_gait_reliability.md)
  : Plot intraclass correlation estimates and uncertainty
- [`plot_gait_agreement()`](https://cttir.github.io/gaitR/reference/plot_gait_agreement.md)
  : Plot agreement and its estimated uncertainty
- [`gait_compare_waveforms()`](https://cttir.github.io/gaitR/reference/gait_compare_waveforms.md)
  : Compare two explicitly aligned gait waveforms
- [`plot_gait_waveforms()`](https://cttir.github.io/gaitR/reference/plot_gait_waveforms.md)
  : Plot aligned waveforms and their difference
- [`gait_symmetry()`](https://cttir.github.io/gaitR/reference/gait_symmetry.md)
  : Describe bilateral symmetry with explicit direction and domains

## Normative data and scores

- [`gait_reference()`](https://cttir.github.io/gaitR/reference/gait_reference.md)
  : Build a normative reference from gait curves
- [`gait_profile_score()`](https://cttir.github.io/gaitR/reference/gait_profile_score.md)
  : Gait Profile Score and Gait Variable Scores
- [`gait_reference_stratified()`](https://cttir.github.io/gaitR/reference/gait_reference_stratified.md)
  : Build references within prespecified participant strata
- [`gait_gdi_layout()`](https://cttir.github.io/gaitR/reference/gait_gdi_layout.md)
  : Ordered inputs for the original Gait Deviation Index
- [`gait_gdi_reference()`](https://cttir.github.io/gaitR/reference/gait_gdi_reference.md)
  : Register an externally supplied, numerically verified GDI reference
- [`gait_deviation_index()`](https://cttir.github.io/gaitR/reference/gait_deviation_index.md)
  : Compute the original GDI with a supplied verified reference

## Studies and visits

- [`gait_study()`](https://cttir.github.io/gaitR/reference/gait_study.md)
  : Organise trials by participant and visit
- [`gait_study_parameters()`](https://cttir.github.io/gaitR/reference/gait_study_parameters.md)
  : Extract study outcomes while retaining trial identity
- [`gait_longitudinal()`](https://cttir.github.io/gaitR/reference/gait_longitudinal.md)
  : Describe within-participant change between visits

## Example data

Open data (CC0) from Van Criekinge et al. (2023)

- [`vancriekinge_trials`](https://cttir.github.io/gaitR/reference/vancriekinge_trials.md)
  : Example gait trials from an open dataset
- [`vancriekinge_reference`](https://cttir.github.io/gaitR/reference/vancriekinge_reference.md)
  : Normative gait curves of able-bodied adults

## Graphics

- [`plot_gait_curves()`](https://cttir.github.io/gaitR/reference/plot_gait_curves.md)
  : Plot variables over the gait cycle
- [`plot_gait_events()`](https://cttir.github.io/gaitR/reference/plot_gait_events.md)
  : Plot trajectories with gait events
- [`plot_spatiotemporal()`](https://cttir.github.io/gaitR/reference/plot_spatiotemporal.md)
  : Plot spatiotemporal parameters
- [`plot_gait_profile()`](https://cttir.github.io/gaitR/reference/plot_gait_profile.md)
  : Plot the Movement Analysis Profile
- [`plot_stick()`](https://cttir.github.io/gaitR/reference/plot_stick.md)
  : Plot a stick figure
- [`plot_skeleton_3d()`](https://cttir.github.io/gaitR/reference/plot_skeleton_3d.md)
  : Three-dimensional skeleton of a trial
- [`plot_butterfly()`](https://cttir.github.io/gaitR/reference/plot_butterfly.md)
  : Butterfly diagram of the ground reaction force
- [`gait_animate()`](https://cttir.github.io/gaitR/reference/gait_animate.md)
  : Animate a trial
- [`plot_residual_cutoff()`](https://cttir.github.io/gaitR/reference/plot_residual_cutoff.md)
  : Plot a residual analysis for the filter cut-off
- [`gait_colours()`](https://cttir.github.io/gaitR/reference/gait_colours.md)
  [`theme_gait()`](https://cttir.github.io/gaitR/reference/gait_colours.md)
  : Colours and theme for gait graphics

## Interactive app

- [`gait_app()`](https://cttir.github.io/gaitR/reference/gait_app.md)
  [`gait_app_object()`](https://cttir.github.io/gaitR/reference/gait_app.md)
  : Interactive gait analysis app
- [`gait_widget()`](https://cttir.github.io/gaitR/reference/gait_widget.md)
  [`gait_widget_output()`](https://cttir.github.io/gaitR/reference/gait_widget.md)
  [`render_gait_widget()`](https://cttir.github.io/gaitR/reference/gait_widget.md)
  : Interactive three-dimensional gait inspection

## Simulation

- [`gait_simulate()`](https://cttir.github.io/gaitR/reference/gait_simulate.md)
  : Simulate a gait trial with known ground truth
- [`gait_to_image()`](https://cttir.github.io/gaitR/reference/gait_to_image.md)
  : Project a 3D trial into a video image

## Sharing and Python

- [`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md)
  : Remove personal identifiers from a trial
- [`gait_write_c3d()`](https://cttir.github.io/gaitR/reference/gait_write_c3d.md)
  : Write a gait trial to a C3D file
- [`gait_to_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md)
  [`gait_from_python()`](https://cttir.github.io/gaitR/reference/gait_to_python.md)
  : Exchange gait trials with Python

## Package

- [`gaitR`](https://cttir.github.io/gaitR/reference/gaitR-package.md)
  [`gaitR-package`](https://cttir.github.io/gaitR/reference/gaitR-package.md)
  : gaitR: Clinical Gait Analysis from Motion Capture, Markerless and
  Other Systems
