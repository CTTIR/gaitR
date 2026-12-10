bids_fixture <- function() {
  system.file("extdata", "bids-motion", "sample_motion.tsv", package = "gaitR")
}

bids_synthetic <- function(time = seq(0, .04, .01), latency = TRUE) {
  d <- tempfile("bids-"); dir.create(d)
  path <- file.path(d, "sub-test_task-walk_tracksys-test_motion.tsv")
  ch <- data.frame(name = c("heel_x", "heel_y", "heel_z", "accel_x", "latency"),
    component = c("x", "y", "z", "x", "n/a"), type = c(rep("POS", 3), "ACCEL", "LATENCY"),
    tracked_point = c(rep("LHEE", 4), "n/a"), units = c(rep("m", 3), "m/s^2", "s"),
    reference_frame = c(rep("global", 4), "n/a"), status = "good")
  m <- cbind(seq_along(time), time + 2, time + 3, 10 + time, time)
  if (!latency) { ch <- ch[-5, ]; m <- m[, -5] }
  utils::write.table(ch, sub("motion.tsv", "channels.tsv", path), sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(m, path, sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
  jsonlite::write_json(list(SamplingFrequency = 100, SamplingFrequencyEffective = 100,
    TaskName = "synthetic"), sub("tsv$", "json", path), auto_unbox = TRUE)
  jsonlite::write_json(list(reference_frame = list(Levels = list(global = list(SpatialAxes = "ARS")))),
    sub("motion.tsv", "channels.json", path), auto_unbox = TRUE)
  path
}

test_that("real CC0 Motion-BIDS samples preserve values, clock and omitted frames", {
  f <- bids_fixture()
  x <- gait_read_bids_motion(f, positions = TRUE)
  raw <- as.matrix(utils::read.delim(f, header = FALSE))
  ix <- round((raw[, 33] - raw[1, 33]) * x$rate) + 1
  expect_equal(x$start_time, 19698.3020002783)
  expect_equal(x$signals[ix, ], raw, ignore_attr = TRUE)
  expect_equal(x$points[ix, 1, ], raw[, 5:7] * 1000, ignore_attr = TRUE)
  expect_equal(x$points[ix, 4, ], raw[, 29:31] * 1000, ignore_attr = TRUE)
  expect_equal(dim(x$points)[2], 4L)
  expect_equal(x$vertical, "z")
  expect_true(x$meta$bids_motion$inserted_missing_frames > 0)
  expect_true(all(is.na(x$signals[-ix, ])))
  expect_true(all(is.na(x$points[-ix, , ])))
  expect_equal(x$meta$bids_motion$clock_source, "LATENCY")
  expect_equal(x$signal_info$unit[1], "rad")
  expect_equal(gait_time(x)[ix], raw[, 33], tolerance = 1e-8)
  expect_equal(dim(gait_read_bids_motion(f)$points)[2], 0L)
})

test_that("explicit position import uses components and metric units without reorienting", {
  f <- bids_synthetic()
  x <- gait_read_bids_motion(f, positions = TRUE)
  expect_equal(x$points[, 1, 1], seq_len(5) * 1000)
  expect_equal(x$rate, 100)
  expect_equal(x$point_info$unit, "mm")
  expect_equal(x$signal_info$unit, c("m", "m", "m", "m/s^2", "s"))
  expect_equal(x$meta$bids_motion$spatial_axes, "ARS")
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch[1:3, ] <- ch[c(3, 1, 2), ]
  m <- as.matrix(utils::read.delim(f, header = FALSE)); m[, 1:3] <- m[, c(3, 1, 2)]
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  utils::write.table(m, f, sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
  expect_equal(gait_read_bids_motion(f, positions = TRUE)$points, x$points)
})

test_that("gaps stay missing and irregular or discontinuous clocks fail", {
  f <- bids_synthetic(time = c(2, 2.01, 2.04, 2.05))
  x <- gait_read_bids_motion(f, positions = TRUE)
  expect_equal(nrow(x$signals), 6L)
  expect_true(all(is.na(x$signals[3:4, ])))
  expect_equal(x$start_time, 2)
  expect_error(gait_read_bids_motion(f, max_frames = 4), "exceeds")
  expect_error(gait_read_bids_motion(f, rate = 70), "Irregular")
  expect_error(gait_read_bids_motion(bids_synthetic(c(0, .01, .021, .03))), "Irregular")
  expect_error(gait_read_bids_motion(bids_synthetic(c(0, .01, .01))), "strictly increasing")
})

test_that("effective frequency and declared missing/bad channels are explicit", {
  f <- bids_synthetic(latency = FALSE)
  mf <- sub("tsv$", "json", f)
  jsonlite::write_json(list(SamplingFrequency = 100, SamplingFrequencyEffective = 99,
    MissingValues = "2"), mf, auto_unbox = TRUE)
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch$status[4] <- "bad"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  x <- gait_read_bids_motion(f)
  expect_equal(x$rate, 99)
  expect_true(is.na(x$signals[2, 1]))
  expect_true(all(is.na(x$signals[, 4])))
  expect_equal(x$meta$bids_motion$masked_channels, "accel_x")
  expect_true(all(is.finite(gait_read_bids_motion(f, mask_bad = FALSE)$signals[, 4])))
  expect_equal(gait_read_bids_motion(f, rate = 100)$rate, 100)
})

test_that("incomplete positions, frames and units cannot imply valid 3D points", {
  f <- bids_synthetic()
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch$units[1] <- "vm"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f, positions = TRUE), "Position units")
  expect_s3_class(gait_read_bids_motion(f), "gait_trial")
  ch$units[1] <- "m"; ch$reference_frame[2] <- "local"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f, positions = TRUE), "reference frame")
  ch$reference_frame[2] <- "global"; ch$component[2] <- "x"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f, positions = TRUE), "exactly one")
  f <- bids_synthetic()
  expect_error(gait_read_bids_motion(f, positions = TRUE, frames = NULL), "positive-up")
  expect_equal(gait_read_bids_motion(f, positions = TRUE, frames = NULL, vertical = "y")$vertical, "y")
})

test_that("mismatched columns and mixed sample rates fail", {
  f <- bids_synthetic()
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch$sampling_frequency <- c(100, 100, 100, 50, 100)
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f), "different sampling frequencies")
  ch$sampling_frequency <- NULL
  utils::write.table(ch[-1, ], chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f), "columns must match")
})

test_that("channel-specific clocks and bad latency cannot silently alter time", {
  f <- bids_synthetic(latency = FALSE)
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch$sampling_frequency <- 50
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_equal(gait_read_bids_motion(f)$rate, 50)
  ch$sampling_frequency[2] <- "n/a"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f), "Partially supplied")
  expect_equal(gait_read_bids_motion(f, rate = 50)$rate, 50)
  f <- bids_synthetic()
  chf <- sub("motion.tsv", "channels.tsv", f)
  ch <- utils::read.delim(chf); ch$status[5] <- "bad"
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f), "LATENCY is marked bad")
  expect_equal(gait_read_bids_motion(f, mask_bad = FALSE)$rate, 100)
  ch$status[5] <- "good"; ch$reference_frame[1:3] <- " "
  utils::write.table(ch, chf, sep = "\t", quote = FALSE, row.names = FALSE)
  expect_error(gait_read_bids_motion(f, positions = TRUE, vertical = "z"), "named reference frame")
})

test_that("reader keeps basenames and deidentification removes planted filename identifiers", {
  f <- bids_synthetic()
  x <- gait_read_bids_motion(f)
  text <- jsonlite::toJSON(x$meta, auto_unbox = TRUE, na = "null")
  expect_false(grepl(dirname(f), text, fixed = TRUE))
  expect_equal(x$provenance$source, basename(f))
  expect_equal(x$meta$bids_motion$files$channels, basename(sub("motion.tsv", "channels.tsv", f)))
  expect_null(gait_read_bids_motion(f, frames = NULL)$meta$bids_motion$files$frames)
  planted <- file.path(dirname(f), "sub-PRIVATEPERSON_task-walk_tracksys-test_motion.tsv")
  file.copy(f, planted)
  tr <- gait_read_bids_motion(planted,
    channels = sub("motion.tsv", "channels.tsv", f), metadata = sub("tsv$", "json", f), frames = NULL)
  tr$meta$subject_id <- "PRIVATEPERSON"
  clean <- gait_deidentify(tr, id = "P001")
  expect_false(grepl("PRIVATEPERSON", jsonlite::toJSON(unclass(clean), auto_unbox = TRUE, na = "null"), fixed = TRUE))
})
