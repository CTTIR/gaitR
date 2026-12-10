# gaitR: Clinical Gait Analysis from Motion Capture, Markerless and Other Systems

gaitR reads gait data from marker-based motion capture, musculoskeletal
modelling and markerless pose estimation into one data model
([`gait_trial()`](https://cttir.github.io/gaitR/dev/reference/gait_trial.md))
and provides a documented processing chain:

## Details

- read:
  [`gait_read()`](https://cttir.github.io/gaitR/dev/reference/gait_read.md),
  [`gait_read_c3d()`](https://cttir.github.io/gaitR/dev/reference/gait_read_c3d.md),
  [`gait_read_vicon_csv()`](https://cttir.github.io/gaitR/dev/reference/gait_read_vicon_csv.md),
  [`gait_read_trc()`](https://cttir.github.io/gaitR/dev/reference/gait_read_trc.md),
  [`gait_read_mot()`](https://cttir.github.io/gaitR/dev/reference/gait_read_trc.md),
  [`gait_read_keypoints()`](https://cttir.github.io/gaitR/dev/reference/gait_read_keypoints.md);

- process:
  [`gait_fill_gaps()`](https://cttir.github.io/gaitR/dev/reference/gait_fill_gaps.md),
  [`gait_filter()`](https://cttir.github.io/gaitR/dev/reference/gait_filter.md),
  [`gait_residual_cutoff()`](https://cttir.github.io/gaitR/dev/reference/gait_residual_cutoff.md),
  [`gait_passes()`](https://cttir.github.io/gaitR/dev/reference/gait_passes.md),
  [`gait_detect_events()`](https://cttir.github.io/gaitR/dev/reference/gait_detect_events.md),
  [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md),
  [`gait_normalise()`](https://cttir.github.io/gaitR/dev/reference/gait_normalise.md);

- describe:
  [`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md),
  [`gait_angle_2d()`](https://cttir.github.io/gaitR/dev/reference/gait_angle_2d.md),
  [`gait_foot_progression()`](https://cttir.github.io/gaitR/dev/reference/gait_angle_2d.md);

- show:
  [`plot_gait_curves()`](https://cttir.github.io/gaitR/dev/reference/plot_gait_curves.md),
  [`plot_gait_events()`](https://cttir.github.io/gaitR/dev/reference/plot_gait_events.md),
  [`plot_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/plot_spatiotemporal.md),
  [`plot_stick()`](https://cttir.github.io/gaitR/dev/reference/plot_stick.md);

- share:
  [`gait_deidentify()`](https://cttir.github.io/gaitR/dev/reference/gait_deidentify.md),
  [`gait_write_c3d()`](https://cttir.github.io/gaitR/dev/reference/gait_write_c3d.md),
  [`gait_to_python()`](https://cttir.github.io/gaitR/dev/reference/gait_to_python.md).

## See also

Useful links:

- <https://cttir.github.io/gaitR/>

- <https://github.com/CTTIR/gaitR>

- Report bugs at <https://github.com/CTTIR/gaitR/issues>

## Author

**Maintainer**: R. Heller <raban.heller@uni-ulm.de> (affiliation: Ulm
University) \[copyright holder\]

Authors:

- R. Heller <raban.heller@uni-ulm.de> (affiliation: Ulm University)
  \[copyright holder\]

- Nils Kasselmann
