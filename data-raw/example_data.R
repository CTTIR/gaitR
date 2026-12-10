# Example files in inst/extdata. All are generated from gait_simulate(): no
# recording of a person is included in gaitR.
#
#   Rscript data-raw/example_data.R
devtools::load_all(".", quiet = TRUE)
out <- file.path("inst", "extdata")
dir.create(out, recursive = TRUE, showWarnings = FALSE)

tr <- gait_simulate(n_strides = 4, speed = 1.25, cadence = 108, rate = 100,
                    noise = 0.4, seed = 2026)
tr$meta$subject_id <- "sim01"

# C3D (Intel float, with gait events from the simulation truth).
tr_c3d <- tr
tr_c3d$events <- tibble::tibble(side = tr$truth$events$side, type = tr$truth$events$type,
                                time = tr$truth$events$time,
                                frame = .time_to_frame(tr, tr$truth$events$time),
                                source = "file", method = "simulation")
gait_write_c3d(tr_c3d, file.path(out, "walk_sim.c3d"))

# 'Vicon Nexus' CSV export: Events, Trajectories and Model Outputs sections.
fmt <- function(v) ifelse(is.na(v), "", formatC(v, format = "f", digits = 3))
section <- function(title, names, unit, type) {
  keep <- tr$point_info$name[tr$point_info$type == type]
  hdr_names <- c("", "", as.vector(rbind(paste0("sim01:", keep), "", "")))
  comp <- c("Frame", "Sub Frame", rep(c("X", "Y", "Z"), length(keep)))
  units <- c("", "", rep(unit, 3L * length(keep)))
  body <- vapply(seq_len(gait_n_frames(tr)), function(f) {
    vals <- as.vector(t(tr$points[f, keep, , drop = TRUE]))
    paste(c(f, 0, fmt(vals)), collapse = ",")
  }, character(1))
  c(title, tr$rate, paste(hdr_names, collapse = ","), paste(comp, collapse = ","),
    paste(units, collapse = ","), body, "")
}
ev <- tr$truth$events
side_name <- ifelse(ev$side == "left", "Left", "Right")
ev_name <- ifelse(ev$type == "foot_strike", "Foot Strike", "Foot Off")
events <- c("Events", "Subject,Context,Name,Time (s),Description",
            sprintf("sim01,%s,%s,%.3f,", side_name, ev_name, ev$time), "")
writeLines(c(events, section("Trajectories", NULL, "mm", "marker"),
             section("Model Outputs", NULL, "deg", "angle")),
           file.path(out, "walk_sim_nexus.csv"))

# 'OpenSim' TRC (metres, Y up, Z to the right) and a matching IK motion file.
markers <- tr$point_info$name[tr$point_info$type == "marker"]
n <- gait_n_frames(tr)
tm <- gait_time(tr)
trc_body <- vapply(seq_len(n), function(f) {
  p <- tr$points[f, markers, , drop = TRUE]
  xyz <- cbind(p[, "x"], p[, "z"], -p[, "y"]) / 1000
  paste(c(f, sprintf("%.4f", tm[f]), sprintf("%.6f", as.vector(t(xyz)))), collapse = "\t")
}, character(1))
writeLines(c(
  "PathFileType\t4\t(X/Y/Z)\twalk_sim.trc",
  "DataRate\tCameraRate\tNumFrames\tNumMarkers\tUnits\tOrigDataRate\tOrigDataStartFrame\tOrigNumFrames",
  paste(tr$rate, tr$rate, n, length(markers), "m", tr$rate, 1, n, sep = "\t"),
  paste(c("Frame#", "Time", as.vector(rbind(markers, "", ""))), collapse = "\t"),
  paste(c("", "", paste0(c("X", "Y", "Z"), rep(seq_along(markers), each = 3))),
        collapse = "\t"),
  "",
  trc_body), file.path(out, "walk_sim.trc"))

ang <- function(nm) tr$points[, nm, "x"]
mot <- cbind(time = tm, hip_flexion_r = ang("RHipAngles"), knee_angle_r = ang("RKneeAngles"),
             ankle_angle_r = ang("RAnkleAngles"), hip_flexion_l = ang("LHipAngles"),
             knee_angle_l = ang("LKneeAngles"), ankle_angle_l = ang("LAnkleAngles"))
writeLines(c("Coordinates", "version=1", sprintf("nRows=%d", n),
             sprintf("nColumns=%d", ncol(mot)), "inDegrees=yes", "endheader",
             paste(colnames(mot), collapse = "\t"),
             apply(mot, 1, function(r) paste(sprintf("%.5f", r), collapse = "\t"))),
           file.path(out, "walk_sim_ik.mot"))

# Markerless keypoints: a sagittal camera at 30 frames per second, long format.
kp <- gait_to_image(tr, view = "sagittal", rate = 30, noise = 1)
df <- gait_points_long(kp)
wide <- data.frame(frame = df$frame, landmark = df$point, x = df$x, y = df$y)
wide$confidence <- 0.95
wide <- wide[order(wide$frame, wide$landmark), ]
wide$x <- round(wide$x, 1)
wide$y <- round(wide$y, 1)
utils::write.csv(wide, file.path(out, "walk_sim_keypoints.csv"), row.names = FALSE)

print(file.info(list.files(out, full.names = TRUE))[, "size", drop = FALSE])
