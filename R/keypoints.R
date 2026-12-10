#' Keypoint skeletons
#'
#' Landmark names of common pose estimation models, mapped to gaitR's
#' anatomical names (`<part>_<side>`, side from the participant's view).
#'
#' * `mediapipe33`: 'MediaPipe' Pose (BlazePose), 33 landmarks.
#' * `body25`: 'OpenPose' BODY_25.
#' * `coco17`: COCO 17 keypoints (used by many models, for example RTMPose,
#'   YOLO pose, MMPose).
#' * `halpe26`: Halpe 26 keypoints (COCO plus head, neck, hip centre and
#'   feet).
#'
#' @param skeleton Name of the skeleton.
#' @return A character vector of landmark names in model order (index 1 is
#'   the model's index 0).
#' @export
#' @examples
#' gait_skeleton("coco17")
gait_skeleton <- function(skeleton = c("mediapipe33", "body25", "coco17", "halpe26")) {
  skeleton <- match.arg(skeleton)
  switch(skeleton,
    mediapipe33 = c("nose", "eye_inner_left", "eye_left", "eye_outer_left",
                    "eye_inner_right", "eye_right", "eye_outer_right", "ear_left",
                    "ear_right", "mouth_left", "mouth_right", "shoulder_left",
                    "shoulder_right", "elbow_left", "elbow_right", "wrist_left",
                    "wrist_right", "pinky_left", "pinky_right", "index_left",
                    "index_right", "thumb_left", "thumb_right", "hip_left", "hip_right",
                    "knee_left", "knee_right", "ankle_left", "ankle_right", "heel_left",
                    "heel_right", "foot_index_left", "foot_index_right"),
    body25 = c("nose", "neck", "shoulder_right", "elbow_right", "wrist_right",
               "shoulder_left", "elbow_left", "wrist_left", "mid_hip", "hip_right",
               "knee_right", "ankle_right", "hip_left", "knee_left", "ankle_left",
               "eye_right", "eye_left", "ear_right", "ear_left", "big_toe_left",
               "small_toe_left", "heel_left", "big_toe_right", "small_toe_right",
               "heel_right"),
    coco17 = c("nose", "eye_left", "eye_right", "ear_left", "ear_right",
               "shoulder_left", "shoulder_right", "elbow_left", "elbow_right",
               "wrist_left", "wrist_right", "hip_left", "hip_right", "knee_left",
               "knee_right", "ankle_left", "ankle_right"),
    halpe26 = c("nose", "eye_left", "eye_right", "ear_left", "ear_right",
                "shoulder_left", "shoulder_right", "elbow_left", "elbow_right",
                "wrist_left", "wrist_right", "hip_left", "hip_right", "knee_left",
                "knee_right", "ankle_left", "ankle_right", "head", "neck", "mid_hip",
                "big_toe_left", "big_toe_right", "small_toe_left", "small_toe_right",
                "heel_left", "heel_right")
  )
}

#' Build a keypoint trial from a table
#'
#' Converts a long table of keypoints (one row per frame and landmark) into a
#' `gait_trial` in image space. This is the general entry point for output of
#' any pose estimation tool: export it as CSV, read it and pass it here.
#'
#' @param data Data frame with columns `frame` (integer, counted from 0 or
#'   1), `landmark`, `x`, `y` and optionally `z` and `confidence`.
#' @param rate Video frame rate in Hz.
#' @param image_size Optional `c(width, height)` in pixels. If given and the
#'   coordinates are normalised (nearly all within 0 to 1; pose estimators
#'   place occluded landmarks slightly outside), they are converted to pixels.
#' @param min_confidence Optional threshold: samples with a lower confidence
#'   are set to missing, so that gap filling and filtering bridge them.
#' @param mirror Set to `TRUE` for mirrored (selfie) videos: left and right
#'   labels are swapped and x is flipped about the supplied image width.
#'   Requires `image_size`; a landmark maximum is not an image boundary.
#' @param meta,source See [gait_trial()].
#' @return A `gait_trial` in `"image"` space with `"keypoint"` points.
#' @export
#' @examples
#' df <- data.frame(frame = rep(1:3, each = 2), landmark = rep(c("hip_left", "hip_right"), 3),
#'                  x = c(100, 140, 101, 141, 102, 142), y = 500, confidence = 0.9)
#' gait_keypoints_from_table(df, rate = 30)
gait_keypoints_from_table <- function(data, rate, image_size = NULL, mirror = FALSE,
                                      min_confidence = NULL, meta = list(),
                                      source = "table") {
  if (missing(rate) || !is.numeric(rate) || length(rate) != 1L || !is.finite(rate) || rate <= 0) {
    cli::cli_abort(c("{.arg rate} must be the video frame rate in Hz, for example {.code rate = 30}.",
                     i = "Keypoint files store frame numbers, not times."))
  }
  data <- as.data.frame(data)
  need <- c("frame", "landmark", "x", "y")
  if (!all(need %in% names(data))) cli::cli_abort("{.arg data} needs columns {.field {need}}.")
  if (!nrow(data)) cli::cli_abort("The keypoint table has no rows.")
  if (!is.logical(mirror) || length(mirror) != 1L || is.na(mirror))
    cli::cli_abort("mirror must be TRUE or FALSE.")
  if (!is.null(image_size) && (!is.numeric(image_size) || length(image_size) != 2L ||
      any(!is.finite(image_size)) || any(image_size <= 0) || any(image_size != round(image_size))))
    cli::cli_abort("image_size must contain positive whole-number width and height in pixels.")
  if (mirror && is.null(image_size)) cli::cli_abort("Mirroring requires image_size so the image boundary is known.")
  if (!is.null(min_confidence) && (!.finite_scalar(min_confidence) || min_confidence < 0 || min_confidence > 1))
    cli::cli_abort("min_confidence must be between zero and one.")
  if (anyNA(data$landmark) || any(!nzchar(trimws(as.character(data$landmark)))))
    cli::cli_abort("Landmark names must be non-missing and non-empty.")
  if (!"z" %in% names(data)) data$z <- NA_real_
  for (nm in intersect(c("x", "y", "z", "confidence"), names(data))) {
    if (!is.numeric(data[[nm]]) || is.complex(data[[nm]]) || any(is.infinite(data[[nm]])))
      cli::cli_abort("Column {.val {nm}} must contain real numeric values, with NA for unavailable samples.")
  }
  fr <- suppressWarnings(as.numeric(as.character(data$frame)))
  if (any(!is.finite(fr)) || any(fr != round(fr)) || any(fr < 0) || any(fr >= .Machine$integer.max)) {
    cli::cli_abort("{.field frame} must hold whole frame numbers counted from 0 or 1.")
  }
  if (anyDuplicated(data.frame(fr, data$landmark))) {
    cli::cli_abort("Each frame and landmark must occur once; is there more than one person?")
  }
  data$frame <- as.integer(fr) + if (min(fr) == 0) 1L else 0L
  lm <- unique(as.character(data$landmark))
  n <- max(data$frame)
  arr <- array(NA_real_, dim = c(n, length(lm), 3L), dimnames = list(NULL, lm, c("x", "y", "z")))
  idx <- cbind(as.integer(data$frame), match(data$landmark, lm))
  arr[cbind(idx, 1L)] <- data$x
  arr[cbind(idx, 2L)] <- data$y
  arr[cbind(idx, 3L)] <- data$z
  conf <- NULL
  if ("confidence" %in% names(data)) {
    conf <- matrix(NA_real_, n, length(lm), dimnames = list(NULL, lm))
    conf[idx] <- data$confidence
    if (!is.null(min_confidence)) {
      low <- !is.na(conf) & conf < min_confidence
      for (k in 1:3) arr[, , k][low] <- NA_real_
    }
  }
  if (!is.null(image_size)) {
    xy <- arr[, , 1:2]
    xy <- xy[is.finite(xy)]
    inside <- mean(xy >= 0 & xy <= 1)
    if (length(xy) && all(xy > -0.5 & xy < 1.5) && inside > 0.9) {
      arr[, , 1] <- arr[, , 1] * image_size[1]
      arr[, , 2] <- arr[, , 2] * image_size[2]
      arr[, , 3] <- arr[, , 3] * image_size[1]
    }
  }
  if (mirror) {
    w <- image_size[1]
    arr[, , 1] <- w - arr[, , 1]
    lm2 <- .swap_side_names(lm)
    dimnames(arr)[[2]] <- lm2
    if (!is.null(conf)) colnames(conf) <- lm2
  }
  meta$image_size <- image_size
  tr <- gait_trial(points = arr, rate = rate, point_type = "keypoint", point_unit = "px",
                   confidence = conf, space = "image", vertical = "y", meta = meta,
                   source = source)
  .log_step(tr, "keypoints_from_table",
            sprintf("landmarks = %d, frames = %d, mirror = %s, min_confidence = %s",
                    length(lm), n, mirror, format(min_confidence %||% "none")))
}

#' Read pose estimation keypoints
#'
#' Reads keypoints exported by pose estimation tools:
#'
#' * a JSON file with one entry per frame, each holding a list of landmarks
#'   with `x`, `y`, optional `z` and `visibility`/`score` (the usual way to dump
#'   'MediaPipe' Pose results; set `skeleton = "mediapipe33"`);
#' * a folder of 'OpenPose' JSON files (one per frame, `pose_keypoints_2d`);
#' * a CSV file in long format (`frame`, `landmark`, `x`, `y`, ...) or wide
#'   format (`frame`, `<landmark>_x`, `<landmark>_y`, ...).
#'
#' If several persons are detected in a frame, the one with the highest mean
#' finite confidence is kept (first in a tie or when none are available).
#' Selection is independent in every frame; it does not track person identity.
#' Empty frames remain missing samples, including at the recording boundaries.
#'
#' @param path File or folder.
#' @param rate Video frame rate in Hz.
#' @param skeleton Skeleton for index-based formats; see [gait_skeleton()].
#' @param image_size Optional `c(width, height)` to convert normalised
#'   coordinates (as written by 'MediaPipe') to pixels.
#' @param mirror Swap sides for mirrored videos; requires `image_size`.
#' @param min_confidence Optional threshold below which samples are set to
#'   missing; see [gait_keypoints_from_table()].
#' @return A `gait_trial` in `"image"` space.
#' @export
#' @examples
#' f <- system.file("extdata", "walk_sim_keypoints.csv", package = "gaitR")
#' gait_read_keypoints(f, rate = 30)
gait_read_keypoints <- function(path, rate, skeleton = c("mediapipe33", "body25", "coco17",
                                                         "halpe26"),
                                image_size = NULL, mirror = FALSE, min_confidence = NULL) {
  skeleton_given <- !missing(skeleton)
  skeleton <- match.arg(skeleton)
  if (dir.exists(path)) {
    df <- .read_openpose_dir(path, skeleton = if (skeleton_given) skeleton else "body25")
  } else if (grepl("\\.json$", path, ignore.case = TRUE)) {
    df <- .read_keypoint_json(path, skeleton)
  } else {
    df <- .read_keypoint_csv(path)
  }
  gait_keypoints_from_table(df, rate = rate, image_size = image_size, mirror = mirror,
                            min_confidence = min_confidence, meta = list(system = "pose estimation keypoints"),
                            source = .source_label(path))
}

.read_keypoint_csv <- function(path) {
  d <- utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  names(d) <- tolower(names(d))
  if (all(c("frame", "landmark", "x", "y") %in% names(d))) {
    names(d)[names(d) %in% c("visibility", "score", "likelihood")] <- "confidence"
    return(d)
  }
  xc <- grep("_x$", names(d), value = TRUE)
  if (!"frame" %in% names(d) || !length(xc)) {
    cli::cli_abort(c("{.file {basename(path)}} is neither a 'Vicon Nexus' export nor a keypoint table.",
                     i = paste("Keypoint tables need columns {.field frame}, {.field landmark},",
                               "{.field x}, {.field y} or {.field frame} and {.field <landmark>_x}."),
                     i = "Tables of results (angles, parameters) can be read with {.fn utils::read.csv}."))
  }
  lm <- sub("_x$", "", xc)
  out <- lapply(lm, function(l) {
    data.frame(frame = d$frame, landmark = l, x = d[[paste0(l, "_x")]],
               y = d[[paste0(l, "_y")]],
               z = if (paste0(l, "_z") %in% names(d)) d[[paste0(l, "_z")]] else NA_real_,
               confidence = .first_col(d, paste0(l, c("_confidence", "_visibility",
                                                      "_score", "_likelihood"))))
  })
  do.call(rbind, out)
}

.first_col <- function(d, cands) {
  for (c in cands) if (c %in% names(d)) return(d[[c]])
  NA_real_
}

.read_keypoint_json <- function(path, skeleton) {
  j <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  if (!is.null(j$frames)) j <- j$frames
  names_sk <- gait_skeleton(skeleton)
  rows <- vector("list", length(j))
  for (i in seq_along(j)) {
    fr <- j[[i]]
    lms <- fr$landmarks %||% fr$pose_landmarks %||% fr$keypoints %||% fr
    if (length(lms) && is.list(lms[[1]]) && !is.null(lms[[1]][[1]]) &&
        is.list(lms[[1]][[1]])) {
      lms <- lms[[.best_person(lms)]]
    }
    frame <- if (!is.null(fr$frame)) fr$frame else i
    if (!length(lms) || !is.list(lms[[1]])) {
      rows[[i]] <- .empty_keypoint_frame(frame, names_sk)
      next
    }
    get <- function(k, keys) vapply(lms, function(p) {
      for (kk in keys) if (!is.null(p[[kk]])) return(as.numeric(p[[kk]]))
      NA_real_
    }, numeric(1))
    nl <- length(lms)
    rows[[i]] <- data.frame(
      frame = frame,
      landmark = if (nl <= length(names_sk)) names_sk[seq_len(nl)] else
        paste0("kp", seq_len(nl) - 1L),
      x = get(1, "x"), y = get(1, "y"), z = get(1, "z"),
      confidence = get(1, c("visibility", "score", "confidence", "presence")))
  }
  df <- do.call(rbind, rows)
  if (is.null(df)) cli::cli_abort("No landmarks found in {.file {path}}.")
  if (min(df$frame) == 0L) df$frame <- df$frame + 1L
  df
}

.best_person <- function(persons) {
  sc <- vapply(persons, function(p) {
    scores <- vapply(p, function(k) as.numeric(k$visibility %||% k$score %||%
      k$confidence %||% k$presence %||% NA_real_), numeric(1))
    if (any(is.finite(scores))) mean(scores[is.finite(scores)]) else -Inf
  }, numeric(1))
  which.max(sc)
}

.empty_keypoint_frame <- function(frame, names) {
  data.frame(frame = frame, landmark = names, x = NA_real_, y = NA_real_,
             z = NA_real_, confidence = NA_real_)
}

.read_openpose_dir <- function(path, skeleton = "body25") {
  files <- sort(list.files(path, pattern = "\\.json$", full.names = TRUE))
  if (!length(files)) cli::cli_abort("No JSON files in {.file {path}}.")
  names_sk <- gait_skeleton(skeleton)
  rows <- lapply(seq_along(files), function(i) {
    j <- jsonlite::fromJSON(files[i], simplifyVector = FALSE)
    ppl <- j$people
    if (!length(ppl)) return(.empty_keypoint_frame(i, names_sk))
    kp <- lapply(ppl, function(p) {
      values <- as.numeric(unlist(p$pose_keypoints_2d))
      if (length(values) != 3L * length(names_sk))
        cli::cli_abort("OpenPose landmark count does not match the selected skeleton in {.file {basename(files[i])}}.")
      matrix(values, ncol = 3, byrow = TRUE)
    })
    best <- which.max(vapply(kp, function(m) {
      scores <- m[, 3]
      if (any(is.finite(scores))) mean(scores[is.finite(scores)]) else -Inf
    }, numeric(1)))
    m <- kp[[best]]
    m[is.na(m[, 3]) | m[, 3] == 0, 1:2] <- NA_real_
    data.frame(frame = i, landmark = names_sk[seq_len(nrow(m))], x = m[, 1], y = m[, 2],
               z = NA_real_, confidence = m[, 3])
  })
  do.call(rbind, rows)
}

.swap_side_names <- function(nm) {
  swap <- c(left = "right", right = "left", Left = "Right", Right = "Left", l = "r", r = "l",
            L = "R", R = "L")
  vapply(nm, function(v) {
    side <- .variable_side(v)
    if (is.na(side)) return(v)
    for (pat in .side_patterns[[side]]) {
      if (grepl(pat, v, perl = TRUE)) {
        m <- regmatches(v, regexpr(pat, v, perl = TRUE))
        core <- gsub("_", "", m)
        rep <- sub(core, swap[[core]], m, fixed = TRUE)
        return(sub(pat, rep, v, perl = TRUE))
      }
    }
    v
  }, character(1), USE.NAMES = FALSE)
}
