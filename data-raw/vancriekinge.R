# Example trials and normative reference from an open (CC0) gait dataset
#
# Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A (2023).
# A full-body motion capture gait dataset of 138 able-bodied adults across the
# life span and 50 stroke survivors. Scientific Data 10:852.
# doi:10.1038/s41597-023-02767-y. Data: figshare collection 6503791, CC0 1.0.
#
# Run from the package root after validation/vancriekinge2023.R has downloaded
# the C3D files:  Rscript data-raw/vancriekinge.R
devtools::load_all(".", quiet = TRUE)
dir <- file.path("validation", "data", "vancriekinge2023")
src <- paste("Van Criekinge et al. (2023) Sci Data 10:852,",
             "doi:10.1038/s41597-023-02767-y; figshare 6503791 (CC0 1.0)")

sides <- function(v) c(paste0("L", v), paste0("R", v))
keep_markers <- c("LFHD", "RFHD", "LBHD", "RBHD", "C7", "T10", "CLAV", "STRN",
                  sides(c("SHO", "ELB", "WRA", "WRB", "FIN")),
                  "LASI", "RASI", "LPSI", "RPSI", "SACR",
                  sides(c("THI", "KNE", "TIB", "ANK", "HEE", "TOE")))
# 'Plug-in Gait' segment origins that are joint centres, renamed to the usual
# names: femur proximal = hip, femur origin = knee, tibia origin = ankle,
# humerus proximal = shoulder, humerus origin = elbow, radius origin = wrist.
joint_centres <- c(FEP = "HJC", FEO = "KJC", TIO = "AJC", HUP = "SJC", HUO = "EJC", RAO = "WJC")
jc_from <- sides(names(joint_centres))
jc_to <- sides(unname(joint_centres))
keep_model <- c(sides(c("PelvisAngles", "HipAngles", "KneeAngles", "AnkleAngles",
                        "FootProgressAngles", "HipMoment", "KneeMoment", "AnkleMoment",
                        "HipPower", "KneePower", "AnklePower")))

trim <- function(tr, id, trial) {
  nm <- dimnames(tr$points)[[2]]
  hit <- match(jc_from, nm)
  nm[hit[!is.na(hit)]] <- jc_to[!is.na(hit)]
  dimnames(tr$points)[[2]] <- nm
  tr$point_info$name <- nm
  keep <- intersect(c(keep_markers, jc_to, "CentreOfMass", keep_model), nm)
  tr$points <- tr$points[, keep, , drop = FALSE]
  tr$point_info <- tr$point_info[match(keep, tr$point_info$name), ]
  # force plate channels only (the FORCE_PLATFORM CHANNEL indices point here)
  fp <- tr$provenance$c3d_parameters$FORCE_PLATFORM
  nch <- max(fp$CHANNEL)
  tr$analogs <- tr$analogs[, seq_len(nch), drop = FALSE]
  tr$analog_info <- tr$analog_info[seq_len(nch), ]
  tr$provenance$c3d_parameters <- list(FORCE_PLATFORM = fp)
  tr$provenance$source <- src
  lg <- tr$provenance$log
  lg$details[lg$step == "create"] <- paste("source =", src)
  tr$provenance$log <- lg
  tr$provenance$file_name <- NULL
  tr$provenance$md5 <- NULL
  tr$meta$subject_id <- id
  tr$meta$trial <- trial
  tr$meta$condition <- if (startsWith(id, "stroke")) "stroke" else "healthy"
  tr$meta$anthropometry <- lapply(tr$meta$anthropometry, function(v) round(v, 1))
  # markers and joint centres to 0.1 mm, model outputs (angles, moments,
  # powers) to 0.01
  mk <- dimnames(tr$points)[[2]] %in% c(keep_markers, jc_to, "CentreOfMass")
  tr$points[, mk, ] <- round(tr$points[, mk, ], 1)
  tr$points[, !mk, ] <- round(tr$points[, !mk, ], 2)
  tr$analogs <- round(tr$analogs, 2)
  tr
}

pick <- list(
  healthy = list(dir = "healthy/138_HealthyPiG_10.05/SUBJ48",
                 files = c("SUBJ48 (1).c3d", "SUBJ48 (2).c3d", "SUBJ48 (3).c3d")),
  stroke = list(dir = "stroke/50_StrokePiG/TVC43",
                files = c("BWA 05.c3d", "BWA 06.c3d", "BWA 07.c3d"))
)
vancriekinge_trials <- list()
for (g in names(pick)) {
  for (k in seq_along(pick[[g]]$files)) {
    f <- file.path(dir, pick[[g]]$dir, pick[[g]]$files[k])
    tr <- gait_read_c3d(f)
    vancriekinge_trials[[paste0(g, "_", k)]] <- trim(tr, paste0(g, "01"), k)
  }
}

# Normative reference: all able-bodied adults, file events (force plates plus
# markers, visually checked by the authors), each person counted once.
vars <- keep_model
subj <- list.dirs(file.path(dir, "healthy", "138_HealthyPiG_10.05"), recursive = FALSE)
per_subject <- parallel::mclapply(subj, function(s) {
  fs <- list.files(s, "[.]c3d$", full.names = TRUE)
  out <- lapply(fs, function(f) tryCatch({
    tr <- suppressMessages(gait_read_c3d(f))
    tr <- tryCatch(suppressMessages(gait_events_forceplate(tr)), error = function(e) tr)
    tr <- gait_cycles(tr, source = "file")
    if (!any(tr$cycles$valid)) return(NULL)
    d <- gait_normalise(tr, variables = intersect(vars, gait_point_names(tr)))
    # 'Plug-in Gait' moments and powers are only meaningful while the foot is
    # on a force plate: keep kinetics of cycles that start with a clean plate
    # contact of the same foot.
    cy <- tr$cycles
    ok <- if (is.null(cy$force_plate)) character(0) else
      paste(cy$side, cy$cycle)[cy$force_plate]
    kin <- grepl("Moment|Power", d$variable)
    d[!kin | paste(d$side, d$cycle) %in% ok, ]
  }, error = function(e) NULL))
  out <- out[!vapply(out, is.null, logical(1))]
  if (!length(out)) return(NULL)
  d <- do.call(rbind, out)
  d$cycle <- paste(rep(seq_along(out), vapply(out, nrow, 1L)), d$cycle)
  d
}, mc.cores = max(1L, parallel::detectCores() - 2L))
names(per_subject) <- basename(subj)
per_subject <- per_subject[!vapply(per_subject, is.null, logical(1))]
vancriekinge_reference <- gait_reference(per_subject,
                                         label = "able-bodied adults (21-86 years)",
                                         source = src)
vancriekinge_reference$mean <- round(vancriekinge_reference$mean, 3)
vancriekinge_reference$sd <- round(vancriekinge_reference$sd, 3)
print(vancriekinge_reference)
usethis::use_data(vancriekinge_trials, vancriekinge_reference, overwrite = TRUE,
                  compress = "xz")
