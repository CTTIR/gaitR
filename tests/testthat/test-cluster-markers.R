# Synthetic trajectories only. Names follow the Kuopio v1.0.0 marker table
# (doi:10.5281/zenodo.10559504); no participant coordinates are copied.
kuopio_synthetic_trial <- function() {
  sim <- gait_simulate(n_strides = 3, seed = 41)
  mapping <- c(LHEE = "LFoot1", RHEE = "RFoot1", LTOE = "LFoot2", RTOE = "RFoot2",
               LKNE = "LFemur6", RKNE = "RFemur6", LANK = "LTibia6", RANK = "RTibia6")
  points <- sim$points[, names(mapping), , drop = FALSE]
  dimnames(points)[[2]] <- unname(mapping)
  tr <- gait_trial(points, rate = sim$rate)
  centre <- cbind(x = seq(0, by = 10, length.out = gait_n_frames(sim)), y = 0, z = 900)
  offsets <- rbind(c(-50, -30, -20), c(50, -30, 20),
                   c(-50, 30, 20), c(50, 30, -20))
  for (i in seq_len(4L))
    tr <- gait_set_point(tr, paste0("Pelvis", i), sweep(centre, 2L, offsets[i, ], "+"),
                         type = "marker")
  attr(tr, "expected_cluster_centre") <- centre
  tr
}

test_that("Kuopio roles identify measured landmarks without inventing hip centres", {
  tr <- kuopio_synthetic_trial()
  expect_equal(gait_find_marker(tr, "heel", "left"), "LFoot1")
  expect_equal(gait_find_marker(tr, "toe", "right"), "RFoot2")
  expect_equal(gait_find_marker(tr, "knee", "left"), "LFemur6")
  expect_equal(gait_find_marker(tr, "ankle", "right"), "RTibia6")
  expect_true(is.na(gait_find_marker(tr, "hip", "left")))
  expect_true(is.na(gait_find_marker(tr, "asis", "left")))
  centre <- .pelvis_centre(tr)
  expect_identical(attr(centre, "source"), "pelvis_cluster_centroid")
  attr(centre, "source") <- NULL
  expect_equal(centre, attr(tr, "expected_cluster_centre"))
  expect_equal(gait_axes(tr)$progression, "x")
  expect_equal(gait_axes(tr)$pelvis_source, "pelvis_cluster_centroid")
  tr <- gait_set_point(tr, "LHEE", gait_point(tr, "LFoot1"), type = "marker")
  expect_equal(gait_find_marker(tr, "heel", "left"), "LHEE")
})

test_that("a missing cluster marker cannot shift the tracked centroid", {
  tr <- kuopio_synthetic_trial()
  tr$points[10:20, "Pelvis1", ] <- NA_real_
  centre <- .pelvis_centre(tr)
  expect_true(all(is.na(centre[10:20, ])))
  expect_equal(unname(centre[21, ]), unname(attr(tr, "expected_cluster_centre")[21, ]))
  keep <- gait_point_names(tr) != "Pelvis4"
  tr$points <- tr$points[, keep, , drop = FALSE]
  tr$point_info <- tr$point_info[keep, ]
  expect_error(.pelvis_centre(tr), "complete Pelvis1-4 cluster")
  expect_true(is.na(gait_find_marker(tr, "heel", "left")))
})

test_that("cluster geometry uses measured points and survives absent foot samples", {
  tr <- kuopio_synthetic_trial()
  sk <- .skeleton_points(tr)
  cluster <- sk$segments[grepl("^Pelvis", sk$segments$from), ]
  expect_equal(nrow(cluster), 6L)
  expect_true(all(cluster$to %in% paste0("Pelvis", 1:4)))
  expect_false(any(grepl("HJC|hip", dimnames(sk$points)[[2]])))
  expect_s3_class(plot_skeleton_3d(tr), "ggplot")
  scene <- .widget_scene(tr, max_frames = 10L)
  expect_true(all(paste0("Pelvis", 1:4) %in% scene$names))
  feet <- grepl("Foot", gait_point_names(tr))
  tr$points[, feet, ] <- NA_real_
  expect_true(is.finite(.body_frame(tr)$floor))
  expect_s3_class(plot_skeleton_3d(tr), "ggplot")
})

test_that("entirely missing positions fail before projection with a clear message", {
  tr <- gait_simulate(n_strides = 2)
  tr$points[] <- NA_real_
  expect_error(.scene_centre(tr), "No finite marker or keypoint positions")
  expect_error(.body_frame(tr), "No finite marker or keypoint positions")
  expect_error(plot_skeleton_3d(tr), "No finite marker or keypoint positions")
  plates <- vancriekinge_trials$healthy_1
  plates$points[] <- NA_real_
  expect_error(plot_butterfly(plates), "No finite marker or keypoint positions")
})
