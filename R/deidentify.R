#' Remove personal identifiers from a trial
#'
#' Replaces the subject identifier by a pseudonym, removes names and dates from
#' the metadata and from stored C3D parameters, and drops the source path. Use
#' this before sharing processed trials. Readers already drop names from C3D
#' files by default.
#'
#' Pseudonyms are derived from the original identifier with a keyed hash
#' (`salt`), so the same person gets the same pseudonym across trials as long
#' as the same `salt` is used. Keep the salt secret and separate from the data.
#'
#' @param x A `gait_trial`.
#' @param id New subject identifier. If `NULL`, a pseudonym is derived from
#'   the current identifier and `salt`.
#' @param salt Secret text used to derive pseudonyms.
#' @param keep_anthropometry Keep height, body mass and segment lengths.
#' @return The de-identified `gait_trial`.
#' @export
#' @examples
#' tr <- gait_simulate(n_strides = 2)
#' tr$meta$subject_id <- "Jane Doe"
#' gait_deidentify(tr, salt = "keep-this-secret")$meta$subject_id
gait_deidentify <- function(x, id = NULL, salt = NULL, keep_anthropometry = TRUE) {
  if (is.null(id)) {
    if (is.null(salt) || !nzchar(salt)) {
      cli::cli_abort("Give a new {.arg id} or a secret {.arg salt} to derive one.")
    }
    src <- paste0(salt, "::", x$meta$subject_id %||% "")
    f <- tempfile()
    on.exit(unlink(f), add = TRUE)
    writeLines(src, f, useBytes = TRUE)
    id <- paste0("S", substr(unname(tools::md5sum(f)), 1, 10))
  }
  x$meta$subject_id <- id
  x$meta$subject_name <- NULL
  x$meta$date <- NULL
  x$meta$birth_date <- NULL
  if (!keep_anthropometry) x$meta$anthropometry <- NULL
  if (!is.null(x$provenance$c3d_parameters)) {
    x$provenance$c3d_parameters <- .c3d_strip_identifiers(x$provenance$c3d_parameters)
    tr <- x$provenance$c3d_parameters$TRIAL
    if (!is.null(tr)) {
      tr$DATE <- NULL
      tr$TIME <- NULL
      x$provenance$c3d_parameters$TRIAL <- tr
    }
  }
  x$provenance$source <- "<removed>"
  x$provenance$file_name <- "<removed>"
  x$provenance$log$details <- gsub("source = [^,]*", "source = <removed>",
                                   x$provenance$log$details)
  .log_step(x, "deidentify", paste0("subject_id = ", id))
}
