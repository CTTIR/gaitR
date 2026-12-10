# Portable, bounded execution. Set a new output directory for each run; reuse
# it only to resume with the same source, inputs and parameters.
validation_workers <- function() {
  raw <- Sys.getenv("GAITR_VALIDATION_WORKERS", "1")
  n <- suppressWarnings(as.integer(raw))
  if (length(n) != 1L || is.na(n) || n < 1L || as.character(n) != raw)
    stop("GAITR_VALIDATION_WORKERS must be a positive integer.")
  if (.Platform$OS.type == "windows") return(1L)
  n
}

validation_data_dir <- function(dataset = NULL) {
  root <- Sys.getenv("GAITR_VALIDATION_DATA", file.path("validation", "data"))
  if (is.null(dataset)) root else file.path(root, dataset)
}

.validation_state <- new.env(parent = emptyenv())
.validation_state$started_utc <- format(Sys.time(), tz = "UTC", usetz = TRUE)
validation_output <- function() {
  if (is.null(.validation_state$output)) {
    out <- Sys.getenv("GAITR_VALIDATION_OUTPUT", "")
    if (!nzchar(out)) out <- file.path("validation", "output", "runs",
      paste0(format(Sys.time(), "%Y%m%dT%H%M%S", tz = "UTC"), "-", Sys.getpid()))
    dir.create(out, recursive = TRUE, showWarnings = FALSE)
    .validation_state$output <- out
  }
  .validation_state$output
}

validation_environment <- function() {
  desc <- read.dcf("DESCRIPTION")
  fields <- intersect(c("Imports", "Suggests"), colnames(desc))
  dependencies <- trimws(strsplit(gsub("\\([^)]*\\)", "", paste(desc[1, fields], collapse = ",")), ",")[[1]])
  packages <- sort(unique(c(dependencies, loadedNamespaces(), "devtools", "digest", "dplyr", "readxl")))
  packages <- packages[nzchar(packages)]
  versions <- stats::setNames(lapply(packages, function(p)
    tryCatch(as.character(utils::packageVersion(p)), error = function(e) NA_character_)), packages)
  list(R = R.version.string, platform = R.version$platform, packages = versions)
}

validation_source <- function() {
  if (is.null(.validation_state$source)) {
    files <- sort(c("DESCRIPTION", "NAMESPACE", list.files("R", "[.]R$", full.names = TRUE),
                    list.files("validation", "[.]R$", full.names = TRUE, recursive = TRUE)))
    hashes <- vapply(files, digest::digest, "", file = TRUE, algo = "sha256")
    environment <- validation_environment()
    git_sha <- Sys.getenv("GAITR_VALIDATION_GIT_SHA", "")
    if (!nzchar(git_sha)) {
      git_sha <- suppressWarnings(tryCatch(system2("git", c("rev-parse", "HEAD"),
        stdout = TRUE, stderr = FALSE), error = function(e) NA_character_))
      if (length(git_sha) != 1L || is.na(git_sha) || !grepl("^[[:xdigit:]]{40}$", git_sha))
        git_sha <- NA_character_
    }
    .validation_state$source <- list(
      git_sha = git_sha,
      sha256 = digest::digest(hashes, algo = "sha256"), files = hashes,
      R = R.version.string, package = as.character(utils::packageVersion("gaitR")),
      dependencies = environment$packages, runtime = digest::digest(environment, algo = "sha256"),
      platform = environment$platform,
      workers = validation_workers(), sampling_limit = Sys.getenv("GAITR_VALIDATION_LIMIT", "none"), started_utc = .validation_state$started_utc)
  }
  .validation_state$source
}

validation_trial_id <- function(file) {
  # Do not resolve symlinks: the logical dataset path is the portable identity.
  root <- sub("/+$", "", validation_data_dir())
  path <- gsub("\\\\", "/", file)
  ifelse(startsWith(path, paste0(root, "/")), substring(path, nchar(root) + 2L), path)
}

validation_lapply <- function(X, FUN, ..., mc.cores = validation_workers(), mc.preschedule = FALSE) {
  raw_limit <- Sys.getenv("GAITR_VALIDATION_LIMIT", "")
  limit <- suppressWarnings(as.integer(raw_limit))
  if (nzchar(raw_limit) && (is.na(limit) || limit < 1L || as.character(limit) != raw_limit))
    stop("GAITR_VALIDATION_LIMIT must be a positive integer when set.")
  if (is.finite(limit) && length(X) > limit) X <- X[seq_len(limit)]
  n <- min(validation_workers(), mc.cores)
  # Freeze the source/runtime fingerprint once in the parent, so short-lived
  # fork workers inherit it instead of rehashing the code for every recording.
  if (n > 1L && .Platform$OS.type != "windows") loadNamespace("parallel")
  invisible(validation_source())
  cat(sprintf("Processing %d inputs with %d worker(s)\n", length(X), n))
  if (n <= 1L || .Platform$OS.type == "windows") lapply(X, FUN, ...) else
    parallel::mclapply(X, FUN, ..., mc.cores = n, mc.preschedule = mc.preschedule)
}

validation_checkpoint <- function(file, parameters, fun) {
  source <- validation_source()
  sha <- digest::digest(file = file, algo = "sha256")
  id <- validation_trial_id(file)
  key <- digest::digest(list(id, sha, parameters, source$sha256, source$runtime), algo = "sha256")
  folder <- file.path(validation_output(), "checkpoints")
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  path <- file.path(folder, paste0(key, ".rds"))
  if (file.exists(path)) return(readRDS(path)$result)
  started <- proc.time()[["elapsed"]]
  result <- fun()
  receipt <- list(trial_id = id, file_sha256 = sha, source_sha256 = source$sha256,
                   parameters = parameters, runtime_sha256 = source$runtime, workers = source$workers, elapsed_s = proc.time()[["elapsed"]] - started,
                   result = result)
  tmp <- paste0(path, ".", Sys.getpid(), ".tmp")
  saveRDS(receipt, tmp, version = 3)
  if (!file.rename(tmp, path)) stop("Could not save checkpoint: ", path)
  result
}

validation_finish <- function() {
  out <- validation_output()
  ff <- list.files(out, "[.]csv$", full.names = TRUE)
  hashes <- vapply(ff, digest::digest, "", file = TRUE, algo = "sha256")
  manifest <- c(validation_source(), list(completed_utc = format(Sys.time(), tz = "UTC", usetz = TRUE),
                                          outputs_sha256 = hashes))
  saveRDS(manifest, file.path(out, paste0(Sys.getenv("GAITR_VALIDATION_DATASET", "run"), "_manifest.rds")))
  # Lists retain names in JSON; named atomic vectors would lose file labels.
  manifest$files <- as.list(manifest$files)
  manifest$outputs_sha256 <- as.list(manifest$outputs_sha256)
  jsonlite::write_json(manifest, file.path(out, paste0(Sys.getenv("GAITR_VALIDATION_DATASET", "run"), "_manifest.json")), pretty = TRUE, auto_unbox = TRUE)
  invisible(manifest)
}
