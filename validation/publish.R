# Publish small aggregate evidence tables after reviewing a completed run.
# GAITR_VALIDATION_OUTPUT=/path/to/run \
# GAITR_FORCE_AUDIT_OUTPUT=/path/to/independent Rscript validation/publish.R
# Event-level data and raw recordings stay outside the package.
source(file.path("validation", "R", "runtime.R"))
out <- validation_output()
configuration <- jsonlite::read_json(file.path(out, "run-configuration.json"), simplifyVector = TRUE)
if (!identical(configuration$sampling_limit, "none")) stop("A smoke subset cannot be published as a full run.")
summary <- utils::read.csv(file.path(out, "summary_all.csv"))
status <- utils::read.csv(file.path(out, "run_status.csv"))
if (any(status$status != "completed")) stop("Review and resolve failed or missing dataset runs before publishing.")
required <- utils::read.csv(file.path("validation", "registry.csv"))
if (!all(required$id[required$run_default] %in% status$dataset)) stop("Publication requires the full registered suite.")
utils::write.csv(summary, file.path("vignettes", "validation-data.csv"), row.names = FALSE)
subgroups <- utils::read.csv(file.path(out, "summary_subgroups.csv"))
utils::write.csv(subgroups, file.path("vignettes", "validation-subgroups.csv"), row.names = FALSE)
force_dir <- Sys.getenv("GAITR_FORCE_AUDIT_OUTPUT", out)
f <- file.path(force_dir, "fukuchi_ezc3d.csv")
if (file.exists(f)) {
  force <- utils::read.csv(f)
  trials <- do.call(rbind, lapply(split(force, force$file), function(d) {
    near_rounding <- max(d$force_reference_median_N) < 0.02
    double <- all(abs(d$reference_scale - 2) < 0.01)
    data.frame(file = d$file[1], subject = d$subject[1],
      classification = if (near_rounding) "Text rounding" else if (double) "Twofold scaling" else "Other discrepancy",
      max_plate_median_error_N = max(d$force_reference_median_N),
      min_scale = min(d$reference_scale), max_scale = max(d$reference_scale),
      ezc3d_mean_bodyweight = d$ezc3d_mean_bodyweight[1],
      reference_mean_bodyweight = d$reference_mean_bodyweight[1],
      handrail = d$handrail[1], source_sha256 = d$source_sha256[1])
  }))
  utils::write.csv(trials, file.path("vignettes", "force-validation.csv"), row.names = FALSE)
}
manifest_paths <- list.files(out, "_manifest[.]json$", full.names = TRUE)
read_manifest <- function(path) {
  rds <- sub("[.]json$", ".rds", path)
  # The RDS also preserves names in earlier receipts whose JSON vectors did not.
  m <- if (file.exists(rds)) readRDS(rds) else jsonlite::read_json(path, simplifyVector = TRUE)
  m$files <- as.list(m$files)
  names(m$outputs_sha256) <- basename(names(m$outputs_sha256))
  m$outputs_sha256 <- as.list(m$outputs_sha256)
  m$dependencies <- lapply(m$dependencies, function(p)
    if (is.list(p) && !is.null(p$Version)) p$Version else as.character(p))
  if (is.null(m$runtime)) {
    m$source_fingerprint_recorded_utc <- m$started_utc
    m$started_utc <- NULL
  }
  m
}
provenance <- list(
  generated_utc = format(Sys.time(), tz = "UTC", usetz = TRUE),
  configuration = configuration,
  summary_sha256 = digest::digest(file = file.path(out, "summary_all.csv"), algo = "sha256"),
  subgroup_summary_sha256 = digest::digest(file = file.path(out, "summary_subgroups.csv"), algo = "sha256"),
  matching = "Maximum cardinality, then minimum total absolute timing error; one to one; 0.15 s tolerance",
  uncertainty = "Equal participant weights; 2000 participant bootstrap replicates; seed 20261210",
  extra_scope = "Only detections in reference-annotated side/type groups are assessed; unannotated-group detections were not saved by this frozen benchmark.",
  reporting_source = as.list(vapply(c("validation/summary.R", "validation/subgroups.R",
    "validation/R/reporting.R", "validation/publish.R"), digest::digest, "", file = TRUE, algo = "sha256")),
  datasets = utils::read.csv(file.path(out, "datasets.csv")),
  status = status,
  manifests = stats::setNames(lapply(manifest_paths, read_manifest), basename(manifest_paths)))
reconciliation <- file.path(out, "execution-reconciliation.json")
if (file.exists(reconciliation)) provenance$execution <- jsonlite::read_json(reconciliation)
velocity_context <- file.path(out, "velocity_followup_context.json")
if (file.exists(velocity_context)) {
  velocity_summary <- utils::read.csv(file.path(out, "velocity_followup_summary.csv"))
  velocity_manifest <- read_manifest(file.path(out, "velocity_followup_manifest.json"))
  velocity_trials <- utils::read.csv(file.path(out, "velocity_followup_trials.csv"))
  inventory <- utils::read.csv(file.path(out, "input_inventory.csv"))
  idx <- match(velocity_trials$trial_id, inventory$trial_id)
  if (anyNA(idx) || any(velocity_trials$source_sha256 != inventory$sha256[idx]))
    stop("Velocity replay inputs must match the frozen benchmark checksums.")
  if (!identical(velocity_manifest$sampling_limit, "none"))
    stop("A partial velocity follow-up cannot replace the complete benchmark.")
  utils::write.csv(velocity_summary, file.path("vignettes", "velocity-followup.csv"), row.names = FALSE)
  provenance$velocity_revision <- list(context = jsonlite::read_json(velocity_context),
    manifest = velocity_manifest,
    summary = velocity_summary,
    input_checksums_verified = nrow(velocity_trials),
    legacy_manifest_note = "Per-dataset manifests identify the original run. Velocity event tables were subsequently revised under this separate manifest; other methods and reference annotations were retained.")
}
accounting <- file.path(out, "accounting_summary.csv")
if (file.exists(accounting)) provenance$accounting <- utils::read.csv(accounting)
disposition <- file.path(out, "input_disposition.csv")
if (file.exists(disposition)) {
  d <- utils::read.csv(disposition)
  provenance$input_disposition <- as.data.frame(with(d, table(dataset, disposition)))
  provenance$input_disposition <- provenance$input_disposition[provenance$input_disposition$Freq > 0, ]
}
inventories <- file.path(out, c("input_inventory.csv", "auxiliary_inputs.csv", "input_disposition.csv"))
inventories <- inventories[file.exists(inventories)]
provenance$inventory_sha256 <- as.list(stats::setNames(vapply(inventories, digest::digest,
  "", file = TRUE, algo = "sha256"), basename(inventories)))
if (file.exists(file.path(force_dir, "fukuchi_ezc3d_manifest.json"))) {
  provenance$independent_reader <- jsonlite::read_json(file.path(force_dir, "fukuchi_ezc3d_manifest.json"))
  comparison <- utils::read.csv(file.path(force_dir, "fukuchi_independent_comparison.csv"))
  provenance$independent_comparison <- list(trials = length(unique(comparison$file)),
    force_samples = sum(comparison$force_samples), cop_samples = sum(comparison$cop_samples),
    force_max_N = max(comparison$force_max_N), cop_max_mm = max(comparison$cop_max_mm, na.rm = TRUE))
}
stress_dir <- Sys.getenv("GAITR_STRESS_OUTPUT", "")
if (nzchar(stress_dir)) {
  stress <- utils::read.csv(file.path(stress_dir, "stress_dataset_summary.csv"))
  issues <- utils::read.csv(file.path(stress_dir, "stress_issue_summary.csv"))
  registry <- utils::read.csv(file.path(stress_dir, "stress_registry.csv"))
  if (any(registry$selected != registry$c3d_files) ||
      sum(stress$attempted_files) != sum(registry$selected))
    stop("Stress publication requires complete coverage of the available registry.")
  utils::write.csv(stress, file.path("vignettes", "stress-validation.csv"), row.names = FALSE)
  utils::write.csv(issues, file.path("vignettes", "stress-issues.csv"), row.names = FALSE)
  provenance$stress <- list(
    manifest = read_manifest(file.path(stress_dir, "stress_manifest.json")),
    registry = registry,
    units = utils::read.csv(file.path(stress_dir, "stress_unit_summary.csv")),
    task_protocol_sha256 = digest::digest(file = "validation/static-protocols.csv", algo = "sha256"),
    reporting_recipe_sha256 = digest::digest(file = "validation/stress_summary.R", algo = "sha256"))
  incident <- file.path(stress_dir, "execution-reconciliation.json")
  if (file.exists(incident)) provenance$stress$execution <- jsonlite::read_json(incident)
  scope <- file.path(stress_dir, "stress_scope.json")
  if (file.exists(scope)) provenance$stress$input_scope <- jsonlite::read_json(scope)
}
followup_dir <- Sys.getenv("GAITR_FOLLOWUP_OUTPUT", "")
if (nzchar(followup_dir)) {
  f <- file.path(followup_dir, "followup_summary.csv")
  utils::write.csv(utils::read.csv(f), file.path("vignettes", "stress-followup.csv"), row.names = FALSE)
  provenance$stress_followup <- list(
    scope = "Targeted follow-up of the datasets and files counted in the separate summary; not a new whole-registry run.",
    manifest = read_manifest(file.path(followup_dir, "followup_manifest.json")),
    summary_sha256 = digest::digest(file = f, algo = "sha256"),
    reporting_recipe_sha256 = digest::digest(file = "validation/followup.R", algo = "sha256"),
    git_note = "If the isolated snapshot has no Git metadata, its file hashes identify the tested source; the event-run baseline alone does not identify this follow-up implementation.")
}
manual_dir <- Sys.getenv("GAITR_TREADMILL_OUTPUT", "")
if (nzchar(manual_dir)) {
  f <- file.path(manual_dir, "manual_treadmill.csv")
  utils::write.csv(utils::read.csv(f), file.path("vignettes", "treadmill-override.csv"), row.names = FALSE)
  provenance$treadmill_override <- list(
    scope = "Reviewed known treadmill recordings; manual coordinate conversion only, no detector threshold tuning or new accuracy claim.",
    manifest = read_manifest(file.path(manual_dir, "manual_treadmill_manifest.json")),
    summary_sha256 = digest::digest(file = f, algo = "sha256"),
    axis_sources = c(
      fukuchi = "https://wiki.has-motion.com/doku.php?id=other:inspect3d:tutorials:treadmill_walking_in_healthy_individuals",
      vanderzee = "https://github.com/timvanderzee/human-walking-biomechanics/blob/main/2.%20Visualization/GRFplot.m"))
}
repair_dir <- Sys.getenv("GAITR_REPAIR_OUTPUT", "")
if (nzchar(repair_dir)) {
  counts <- utils::read.csv(file.path(repair_dir, "kuopio-two-file-replay-counts.csv"))
  utils::write.csv(counts, file.path("vignettes", "kuopio-repair.csv"), row.names = FALSE)
  repair <- jsonlite::read_json(file.path(repair_dir, "kuopio-two-file-replay-manifest.json"))
  repair$source$remaining_source_manifest <- NULL
  repair$source$remaining_source_note <- "The corrected event source also appears in the complete velocity revision manifest."
  provenance$kuopio_velocity_repair <- repair
}
jsonlite::write_json(provenance, file.path("vignettes", "validation-provenance.json"), pretty = TRUE, auto_unbox = TRUE)
