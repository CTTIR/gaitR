#' gaitR: Clinical Gait Analysis from Motion Capture, Markerless and Other Systems
#'
#' gaitR reads gait data from marker-based motion capture, musculoskeletal
#' modelling and markerless pose estimation into one data model
#' ([gait_trial()]) and provides a documented processing chain:
#'
#' * read: [gait_read()], [gait_read_c3d()], [gait_read_vicon_csv()],
#'   [gait_read_trc()], [gait_read_mot()], [gait_read_keypoints()];
#' * process: [gait_fill_gaps()], [gait_filter()], [gait_residual_cutoff()],
#'   [gait_passes()], [gait_detect_events()], [gait_cycles()],
#'   [gait_normalise()];
#' * describe: [gait_spatiotemporal()], [gait_angle_2d()],
#'   [gait_foot_progression()];
#' * show: [plot_gait_curves()], [plot_gait_events()],
#'   [plot_spatiotemporal()], [plot_stick()];
#' * share: [gait_deidentify()], [gait_write_c3d()], [gait_to_python()].
#'
#' @keywords internal
#' @importFrom rlang .data
"_PACKAGE"
