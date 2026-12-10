#' Remove personal identifiers from a trial
#'
#' Replaces the subject identifier by a pseudonym, removes names and dates from
#' the metadata and from stored C3D parameters, and drops the source path. Use
#' this before sharing processed trials. Readers already drop names from C3D
#' files by default.
#'
#' Pseudonyms are derived from the original identifier with a keyed hash
#' (HMAC-SHA-256 with `salt` as key, 16 hexadecimal digits), so the same person
#' gets the same pseudonym across trials as long as the same `salt` is used.
#' Keep the salt secret and separate from the data. When the trial carries no
#' identifier (C3D readers remove names by default), `id` must be given:
#' otherwise different people would get the same pseudonym.
#'
#' Known identifiers are also redacted from custom text metadata, processing
#' history and channel labels. Common contact and date fields are removed
#' recursively. Numerical measurements and processing parameters are retained.
#' This is pseudonymisation: arbitrary free text can still contain identifiers
#' that were never recorded in an identifier field. Review such text before
#' sharing, and do not treat a pseudonym as proof of anonymous data.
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
  orig <- c(x$meta$subject_id, x$meta$subject_name)
  orig <- as.character(orig[!is.na(orig) & nzchar(orig)])
  if (is.null(id)) {
    if (!is.character(salt) || length(salt) != 1L || is.na(salt) || !nzchar(salt)) {
      cli::cli_abort("Give a new {.arg id} or a secret {.arg salt} to derive one.")
    }
    if (!length(orig)) {
      cli::cli_abort(c("The trial has no subject identifier to derive a pseudonym from.",
                       i = "Give the new identifier with {.arg id}."))
    }
    id <- paste0("S", substr(.hmac_sha256(salt, orig[1]), 1, 16))
  }
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
    cli::cli_abort("{.arg id} must be a single nonempty pseudonym.")
  }
  private_field <- function(nm) grepl(
    "^(subject_name|patient(_.*)?|participant_name|name|email|address|phone|date|birth_date|date_of_birth|dob|source_path|file_path)$",
    nm, ignore.case = TRUE)
  collect <- function(z) {
    if (!is.list(z)) return(character(0))
    c(unlist(z[private_field(names(z))], use.names = FALSE),
      unlist(lapply(z[vapply(z, is.list, logical(1))], collect), use.names = FALSE))
  }
  terms <- unique(c(orig, collect(x$meta), x$provenance$source, x$provenance$file_name))
  terms <- as.character(terms[!is.na(terms) & nchar(terms) >= 3L])
  terms <- terms[order(-nchar(terms))]
  redact <- function(z) {
    if (is.character(z)) for (term in terms) z <- gsub(term, "<removed>", z, fixed = TRUE)
    if (is.list(z)) {
      if (!is.null(names(z))) z <- z[!private_field(names(z))]
      z[] <- lapply(z, redact)
      if (!is.null(names(z))) names(z) <- redact(names(z))
    }
    z
  }
  x$meta <- redact(x$meta)
  x$meta$subject_id <- id
  if (!keep_anthropometry) x$meta$anthropometry <- NULL
  if (!is.null(x$provenance$c3d_parameters)) {
    x$provenance$c3d_parameters <- .c3d_strip_identifiers(x$provenance$c3d_parameters, orig)
    tr <- x$provenance$c3d_parameters$TRIAL
    if (!is.null(tr)) {
      tr$DATE <- NULL
      tr$TIME <- NULL
      x$provenance$c3d_parameters$TRIAL <- tr
    }
  }
  x$provenance$md5 <- NULL
  x$provenance <- redact(x$provenance)
  x$provenance$source <- "<removed>"
  x$provenance$file_name <- "<removed>"
  # The create entry can contain commas in a source path. Replace its complete
  # details; retain source=algorithm/file in scientific cycle log entries.
  create <- x$provenance$log$step == "create"
  x$provenance$log$details[create] <- "source = <removed>"
  clean_labels <- function(nm) {
    for (term in orig) nm <- sub(paste0(term, ":"), "", nm, fixed = TRUE)
    make.unique(redact(nm), sep = "_")
  }
  if (length(gait_point_names(x))) {
    nm <- clean_labels(gait_point_names(x))
    dimnames(x$points)[[2]] <- nm
    x$point_info$name <- nm
    if (!is.null(x$confidence)) colnames(x$confidence) <- nm
  }
  for (stream in c("signals", "analogs")) {
    if (is.null(x[[stream]])) next
    nm <- clean_labels(colnames(x[[stream]]))
    colnames(x[[stream]]) <- nm
    info <- if (stream == "signals") "signal_info" else "analog_info"
    x[[info]]$name <- nm
  }
  x$events$method <- redact(x$events$method)
  .log_step(x, "deidentify", paste0("subject_id = ", id))
}

# HMAC-SHA-256 (RFC 2104) with base R only: SHA-256 via a temporary file and
# tools::sha256sum() would need R >= 4.5, so the digest is computed here.
.hmac_sha256 <- function(key, msg) {
  block <- 64L
  k <- charToRaw(enc2utf8(key))
  if (length(k) > block) k <- .sha256(k)
  k <- c(k, raw(block - length(k)))
  ipad <- xor(k, as.raw(0x36))
  opad <- xor(k, as.raw(0x5c))
  inner <- .sha256(c(ipad, charToRaw(enc2utf8(msg))))
  paste(format(.sha256(c(opad, inner))), collapse = "")
}

.sha256 <- function(bytes) {
  K <- c(0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
         0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
         0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
         0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
         0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
         0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
         0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
         0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
         0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
         0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
         0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2)
  H <- c(0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c,
         0x1f83d9ab, 0x5be0cd19)
  M <- 2^32
  rotr <- function(x, n) (x %/% 2^n) + (x * 2^(32 - n)) %% M
  band <- function(a, b) .bitop(a, b, bitwAnd)
  bxor <- function(a, b) .bitop(a, b, bitwXor)
  bnot <- function(a) M - 1 - a
  n <- length(bytes)
  len_bits <- n * 8
  bytes <- c(bytes, as.raw(0x80))
  bytes <- c(bytes, raw((56 - length(bytes) %% 64) %% 64))
  lb <- numeric(8)
  for (i in 8:1) {
    lb[i] <- len_bits %% 256
    len_bits <- len_bits %/% 256
  }
  bytes <- c(bytes, as.raw(lb))
  v <- as.integer(bytes)
  for (b in seq(0, length(v) - 1, by = 64)) {
    w <- numeric(64)
    for (t in 1:16) {
      j <- b + (t - 1) * 4
      w[t] <- ((v[j + 1] * 256 + v[j + 2]) * 256 + v[j + 3]) * 256 + v[j + 4]
    }
    for (t in 17:64) {
      s0 <- bxor(bxor(rotr(w[t - 15], 7), rotr(w[t - 15], 18)), w[t - 15] %/% 8)
      s1 <- bxor(bxor(rotr(w[t - 2], 17), rotr(w[t - 2], 19)), w[t - 2] %/% 1024)
      w[t] <- (w[t - 16] + s0 + w[t - 7] + s1) %% M
    }
    a <- H
    for (t in 1:64) {
      S1 <- bxor(bxor(rotr(a[5], 6), rotr(a[5], 11)), rotr(a[5], 25))
      ch <- bxor(band(a[5], a[6]), band(bnot(a[5]), a[7]))
      t1 <- (a[8] + S1 + ch + K[t] + w[t]) %% M
      S0 <- bxor(bxor(rotr(a[1], 2), rotr(a[1], 13)), rotr(a[1], 22))
      mj <- bxor(bxor(band(a[1], a[2]), band(a[1], a[3])), band(a[2], a[3]))
      t2 <- (S0 + mj) %% M
      a <- c((t1 + t2) %% M, a[1:3], (a[4] + t1) %% M, a[5:7])
    }
    H <- (H + a) %% M
  }
  out <- raw(32)
  for (i in 1:8) {
    x <- H[i]
    for (k in 4:1) {
      out[(i - 1) * 4 + k] <- as.raw(x %% 256)
      x <- x %/% 256
    }
  }
  out
}

# Bitwise operations on unsigned 32-bit values held as doubles.
.bitop <- function(a, b, f) {
  hi <- f(as.integer(a %/% 65536), as.integer(b %/% 65536))
  lo <- f(as.integer(a %% 65536), as.integer(b %% 65536))
  hi * 65536 + lo
}
