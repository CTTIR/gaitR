insole_fixture <- function() system.file("extdata", "insole-gaitrite", package = "gaitR")

insole_copy <- function() {
  p <- tempfile("insole-"); dir.create(p)
  for (n in c("L.csv", "R.csv", "gaitrite_test.csv", "sync_auto.json"))
    file.copy(file.path(insole_fixture(), n), file.path(p, n))
  p
}

insole_reference <- function(path) {
  text <- rawToChar(readBin(path, "raw", n = file.info(path)$size))
  utils::read.delim(text = text, sep = ";", check.names = FALSE)
}

test_that("released insole samples keep exact raw values and nominal clock", {
  left <- gait_read_insole_gaitrite(insole_fixture(), "left")
  right <- gait_read_insole_gaitrite(insole_fixture(), "right")
  expect_equal(dim(left$signals), c(249L, 41L))
  expect_equal(dim(right$signals), c(249L, 41L))
  expect_equal(left$signals[1, c("PressureSensor 0", "PressureSensor 10", "sumP")],
    c(32, 68, 1059), ignore_attr = TRUE)
  expect_equal(right$signals[1, c("PressureSensor 0", "sumP")], c(781, 28349), ignore_attr = TRUE)
  expect_equal(left$signals[249, "sumP"], 24069, ignore_attr = TRUE)
  expect_equal(right$signals[249, "sumP"], 1926, ignore_attr = TRUE)
  expect_equal(left$signals[1, c("AccelerometerX", "GyroscopeX", "copX")],
    c(-5530, 729, 82.68649669499528), ignore_attr = TRUE)
  expect_equal(rowSums(left$signals[, 1:32]), left$signals[, "sumP"], ignore_attr = TRUE)
  expect_equal(left$rate, 64)
  expect_equal(range(gait_time(left)), c(0, 3.875))
  expect_true(all(left$signal_info$unit == "raw"))
  expect_true(all(left$signal_info$side == "left"))
  expect_true(all(right$signal_info$side == "right"))
  expect_equal(sum(left$signal_info$group == "pressure"), 32)
  expect_equal(dim(left$points), c(249L, 0L, 3L))
  expect_null(left$analogs)
  expect_match(left$meta$insole_gaitrite$rate_basis, "nominal")
})

test_that("reference clocks stay separate and source foot coding is preserved", {
  x <- gait_read_insole_gaitrite(insole_fixture())
  info <- x$meta$insole_gaitrite
  expect_equal(nrow(x$events), 0L)
  expect_equal(nrow(info$reference_contacts), 6L)
  expect_equal(info$reference_contacts$side, rep(c("left", "right"), 3))
  expect_equal(info$reference_contacts$FirstContact[1], 88.34500122070312)
  expect_equal(info$reference_contacts$LastContact[6], 91.61199951171876)
  expect_equal(info$sync_metadata$L$offset_seconds, -88.046875)
  expect_equal(info$sync_metadata$R$offset_seconds, -88.0625)
  expect_false(info$sync_applied)
  expect_match(info$reference_clock, "unaligned")
  expect_false(any(c("Time", "backup_date", "Pt_id", "PT_Code") %in% names(info$reference_contacts)))
  expect_equal(x$provenance$source, "L.csv")
  expect_false(grepl(insole_fixture(), jsonlite::toJSON(x$meta, auto_unbox = TRUE), fixed = TRUE))
})

test_that("quoted control bytes do not truncate walkway contact records", {
  p <- insole_copy()
  reference <- paste0(
    'Event;Foot;FirstContact;FootFlat;LastContact;PressureData\r\n',
    '1;0;1.25;1.5;2;"before\032after"\r\n',
    '2;1;2.25;2.5;3;"plain"\r\n',
    '3;0;3.25;3.5;4;"last"\r\n')
  writeBin(charToRaw(reference), file.path(p, "gaitrite_test.csv"))
  expect_no_warning(x <- gait_read_insole_gaitrite(p))
  contacts <- x$meta$insole_gaitrite$reference_contacts
  expect_equal(contacts$event, 1:3)
  expect_equal(contacts$side, c("left", "right", "left"))
  expect_equal(contacts$LastContact, c(2, 3, 4))
})

test_that("standing clips can lack reference metadata and explicit rate is identified", {
  p <- insole_copy()
  unlink(file.path(p, c("gaitrite_test.csv", "sync_auto.json")))
  x <- gait_read_insole_gaitrite(p, rate = 80)
  expect_null(x$meta$insole_gaitrite$reference_contacts)
  expect_null(x$meta$insole_gaitrite$sync_metadata)
  expect_null(x$meta$insole_gaitrite$files$reference)
  expect_equal(x$rate, 80)
  expect_match(x$meta$insole_gaitrite$rate_basis, "caller")
  expect_equal(gait_time(x)[249], 248 / 80)
})

test_that("numeric missing values persist without filling or channel-order assumptions", {
  p <- insole_copy(); f <- file.path(p, "L.csv")
  raw <- utils::read.csv(f, check.names = FALSE)
  raw[10, 5] <- NA_real_
  utils::write.csv(raw[, rev(seq_len(41))], f, row.names = FALSE, na = "NA")
  x <- gait_read_insole_gaitrite(p)
  expect_true(is.na(x$signals[10, "PressureSensor 4"]))
  expect_equal(colnames(x$signals)[1:2], c("PressureSensor 0", "PressureSensor 1"))
  expect_equal(x$signals[1, "sumP"], 1059, ignore_attr = TRUE)
})

test_that("insole schema, side, rate and malformed samples fail explicitly", {
  expect_error(gait_read_insole_gaitrite(tempfile()), "clip directory")
  expect_error(gait_read_insole_gaitrite(insole_fixture(), "unknown"), "arg")
  expect_error(gait_read_insole_gaitrite(insole_fixture(), rate = 0), "positive")
  p <- insole_copy(); unlink(file.path(p, "R.csv"))
  expect_error(gait_read_insole_gaitrite(p, "right"), "missing")
  f <- file.path(p, "L.csv"); raw <- utils::read.csv(f, check.names = FALSE)
  utils::write.csv(raw[, -1], f, row.names = FALSE)
  expect_error(gait_read_insole_gaitrite(p), "41-column")
  raw[1, 1] <- Inf; utils::write.csv(raw, f, row.names = FALSE)
  expect_error(gait_read_insole_gaitrite(p), "Infinite")
  raw[1, 1] <- "broken"; utils::write.csv(raw, f, row.names = FALSE)
  expect_error(gait_read_insole_gaitrite(p), "numeric")
})

test_that("reference side and contact ordering cannot be silently misread", {
  p <- insole_copy(); f <- file.path(p, "gaitrite_test.csv")
  d <- insole_reference(f)
  d$Foot[1] <- 2
  utils::write.table(d, f, sep = ";", row.names = FALSE)
  expect_error(gait_read_insole_gaitrite(p), "Foot = 0")
  d$Foot[1] <- 0; d$FirstContact[1] <- 100
  utils::write.table(d, f, sep = ";", row.names = FALSE)
  expect_error(gait_read_insole_gaitrite(p), "must not follow")
})

test_that("release-specific registry selection leaves generic directory readers unchanged", {
  x <- gait_read(insole_fixture(), format = "insole_gaitrite", side = "right")
  expect_equal(x$provenance$source, "R.csv")
  r <- gait_readers()
  expect_equal(unname(r$extensions[r$name == "insole_gaitrite"]), "")
})

test_that("auxiliary JSON is an object and its verbatim-retention boundary is explicit", {
  p <- insole_copy(); f <- file.path(p, "sync_auto.json")
  writeLines("[1,2]", f)
  expect_error(gait_read_insole_gaitrite(p), "JSON object")
  writeLines("{}", f)
  expect_length(gait_read_insole_gaitrite(p)$meta$insole_gaitrite$sync_metadata, 0L)
  jsonlite::write_json(list(operator_note = "PRIVATE-SYNC-NOTE", source_path = "/private/source"),
    f, auto_unbox = TRUE)
  ref <- file.path(p, "gaitrite_test.csv")
  d <- insole_reference(ref)
  d$Name <- "PRIVATE-REFERENCE-PERSON"
  utils::write.table(d, ref, sep = ";", row.names = FALSE)
  x <- gait_read_insole_gaitrite(p)
  expect_equal(x$meta$insole_gaitrite$sync_metadata$operator_note, "PRIVATE-SYNC-NOTE")
  expect_equal(x$meta$insole_gaitrite$sync_metadata$source_path, "/private/source")
  expect_false(grepl("PRIVATE-REFERENCE-PERSON", jsonlite::toJSON(x$meta, auto_unbox = TRUE), fixed = TRUE))
  expect_null(gait_deidentify(x, id = "P001")$meta$insole_gaitrite$sync_metadata$source_path)
})
