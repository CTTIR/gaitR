test_that("mirroring uses the actual width and preserves anatomical labels", {
  d <- data.frame(frame = c(0, 0), landmark = c("hip_left", "hip_right"),
    x = c(.25, .75), y = .5, confidence = c(.9, .8))
  x <- gait_keypoints_from_table(d, 30, image_size = c(640, 480), mirror = TRUE)
  expect_equal(unname(gait_point(x, "hip_right")[1, 1:2]), c(480, 240))
  expect_equal(unname(gait_point(x, "hip_left")[1, 1:2]), c(160, 240))
  expect_equal(unname(x$confidence[1, "hip_right"]), .9)
  expect_error(gait_keypoints_from_table(d, 30, mirror = TRUE), "image_size")
  expect_error(gait_keypoints_from_table(d, 30, image_size = c(640, -1)), "positive")
  expect_error(gait_keypoints_from_table(d, 30, min_confidence = 1.1), "zero and one")
  expect_error(gait_keypoints_from_table(d[0, ], 30), "no rows")
  d$x <- d$y <- NA_real_
  expect_no_error(x <- gait_keypoints_from_table(d, 30, image_size = c(640, 480)))
  expect_true(all(is.na(x$points)))
  d$frame[1] <- Inf
  expect_error(gait_keypoints_from_table(d, 30), "whole frame")
  d$frame <- factor(c("0", "2"))
  expect_equal(gait_n_frames(gait_keypoints_from_table(d, 30)), 3L)
})

test_that("JSON selection respects confidence aliases and empty boundary frames", {
  f <- withr::local_tempfile(fileext = ".json")
  person <- function(x, conf) list(list(x = x, y = 100, confidence = conf),
                                  list(x = x + 1, y = 101, confidence = conf))
  j <- list(frames = list(
    list(frame = 0, landmarks = list(person(10, .1), person(20, .9))),
    list(frame = 1, landmarks = list()), list(frame = 2, landmarks = list())))
  jsonlite::write_json(j, f, auto_unbox = TRUE)
  tr <- gait_read_keypoints(f, rate = 25, skeleton = "coco17")
  expect_equal(gait_n_frames(tr), 3L)
  expect_equal(unname(gait_point(tr, "nose")[1, 1]), 20)
  expect_true(all(is.na(tr$points[2:3, , ])))
  expect_equal(gait_time(tr), c(0, .04, .08))
  expect_equal(.best_person(list(person(1, NA_real_), person(2, NA_real_))), 1L)
  expect_equal(.best_person(list(list(list(presence = .2)), list(list(presence = .8)))), 2L)
})

test_that("OpenPose preserves empty frames and chooses one complete skeleton", {
  dir <- withr::local_tempdir()
  pose <- function(x, confidence) list(pose_keypoints_2d =
    as.vector(rbind(rep(x, 25), seq_len(25), rep(confidence, 25))))
  jsonlite::write_json(list(people = list()), file.path(dir, "0000.json"), auto_unbox = TRUE)
  jsonlite::write_json(list(people = list(pose(100, .1), pose(200, .9))),
    file.path(dir, "0001.json"), auto_unbox = TRUE)
  jsonlite::write_json(list(people = list()), file.path(dir, "0002.json"), auto_unbox = TRUE)
  tr <- gait_read_keypoints(dir, rate = 50)
  expect_equal(gait_n_frames(tr), 3L)
  expect_equal(unname(gait_point(tr, "heel_left")[2, 1]), 200)
  expect_true(all(is.na(tr$points[c(1, 3), , ])))
  expect_error(gait_read_keypoints(dir, rate = 50, skeleton = "coco17"), "landmark count")
})
