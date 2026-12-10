test_that("3D skeleton draws simulated and full-body trials", {
  sim <- gait_simulate(n_strides = 3, seed = 1)
  expect_s3_class(plot_skeleton_3d(sim, time = 1.2), "ggplot")
  expect_s3_class(plot_skeleton_3d(sim, time = seq(1, 1.6, by = 0.2), azimuth = 0), "ggplot")
  full <- vancriekinge_trials$healthy_1
  sk <- .skeleton_points(full)
  expect_true(all(c("LHJC", "LKJC", "LAJC", "C7", "LSJC", "LEJC") %in% dimnames(sk$points)[[2]]))
  expect_true("trunk" %in% names(sk$polygons))
  expect_false(is.null(sk$head))
  p <- plot_skeleton_3d(full, time = 3.4)
  expect_s3_class(p, "ggplot")
  # a force vector is drawn while a foot is on a plate
  expect_true(any(vapply(p$layers, function(l) !is.null(l$geom_params$arrow), logical(1))))
  other <- sim
  other$space <- "pelvis"
  expect_error(plot_skeleton_3d(other), "lab")
})

test_that("butterfly diagram needs force plates with moments", {
  p <- plot_butterfly(vancriekinge_trials$healthy_1)
  expect_s3_class(p, "ggplot")
  expect_setequal(unique(p$data$side), c("left", "right"))
  expect_error(plot_butterfly(gait_simulate(n_strides = 2)), "force plates")
})

test_that("gait_animate writes a GIF", {
  skip_if_not_installed("gifski")
  skip_if_not_installed("patchwork")
  skip_on_cran()
  f <- withr::local_tempfile(fileext = ".gif")
  sim <- gait_simulate(n_strides = 2, seed = 1)
  out <- gait_animate(sim, f, from = 1, to = 1.3, fps = 10, speed = 1, width = 400, height = 200)
  expect_identical(out, f)
  expect_gt(file.size(f), 1000)
})

test_that("skeleton is built from ISB marker names", {
  tr <- gait_simulate(n_strides = 2, seed = 1)
  isb <- c(LASI = "L_IAS", RASI = "R_IAS", LPSI = "L_IPS", RPSI = "R_IPS", LKNE = "L_FLE",
           RKNE = "R_FLE", LANK = "L_FAL", RANK = "R_FAL", LHEE = "L_FCC", RHEE = "R_FCC",
           LTOE = "L_FM2", RTOE = "R_FM2")
  nm <- dimnames(tr$points)[[2]]
  hit <- match(names(isb), nm)
  nm[hit] <- unname(isb)
  dimnames(tr$points)[[2]] <- nm
  tr$point_info$name <- nm
  sk <- .skeleton_points(tr)
  expect_true(all(c("L_FLE", "L_FAL", "L_FCC", "L_FM2") %in% sk$segments$from |
                  c("L_FLE", "L_FAL", "L_FCC", "L_FM2") %in% sk$segments$to))
  expect_equal(unname(sk$side["L_FLE"]), "left")
  expect_s3_class(plot_skeleton_3d(tr, time = 1), "ggplot")
})

test_that("animation views are parsed and several views are written", {
  v <- .animation_views("standard")
  expect_equal(vapply(v, `[[`, "", "title"), c("Oblique", "Side", "Front"))
  expect_equal(.animation_views(list(Top = 80))[[1]]$elevation, 12)
  expect_error(.animation_views(list(c(0, 10))), "named list")
  skip_if_not_installed("gifski")
  skip_if_not_installed("patchwork")
  skip_on_cran()
  f <- withr::local_tempfile(fileext = ".gif")
  sim <- gait_simulate(n_strides = 2, seed = 1)
  gait_animate(sim, f, from = 1, to = 1.2, fps = 10, speed = 1, views = "standard",
               width = 600, height = 300)
  expect_gt(file.size(f), 1000)
})
