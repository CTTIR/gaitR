# gaitR 0.1.0

First release.

* One data model for gait trials (`gait_trial()`) with points, signals, analog
  channels, events, cycles, units, sampling rates and a processing log.
* Readers for C3D (pure R; optional engines **c3dr** and Python **ezc3d**),
  'Vicon Nexus' CSV exports, 'OpenSim' and 'OpenCap' TRC and MOT/STO files,
  and pose estimation keypoints ('MediaPipe', 'OpenPose', COCO, Halpe; JSON,
  directories, long and wide tables). Further readers can be registered with
  `gait_register_reader()`.
* C3D writer without personal identifiers (`gait_write_c3d()`).
* Gap filling, zero-lag Butterworth filtering with Winter's correction for
  dual-pass filtering, residual analysis, walking direction, pass and turn
  detection, treadmill recognition.
* Gait events after Zeni et al. (2008) and O'Connor et al. (2007), cycle
  segmentation with documented rejection reasons, time normalisation.
* Spatiotemporal parameters with summaries (mean, SD, coefficient of
  variation, symmetry index), projected 2D joint angles and foot progression.
* 'ggplot2' graphics in the CTTIR design with colour-vision-safe side colours.
* Simulated gait with known truth (`gait_simulate()`, `gait_to_image()`),
  de-identification (`gait_deidentify()`) and exchange with Python
  (`gait_to_python()`, `gait_from_python()`).
