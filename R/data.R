#' Example gait trials from an open dataset
#'
#' Six walking trials recorded with 'Vicon' and the 'Plug-in Gait' model: three
#' of an able-bodied adult (`healthy_1` to `healthy_3`) and three of a person
#' after stroke (`stroke_1` to `stroke_3`), from the open dataset of Van
#' Criekinge et al. (2023). Each element is a `gait_trial` read with
#' [gait_read_c3d()] and reduced to keep the package small:
#'
#' * the full-body 'Plug-in Gait' markers: head (`LFHD`, `RFHD`, `LBHD`,
#'   `RBHD`), trunk (`C7`, `T10`, `CLAV`, `STRN`), arms (per side `SHO`, `ELB`,
#'   `WRA`, `WRB`, `FIN`), pelvis (`LASI`, `RASI`, `LPSI`, `RPSI`, `SACR`) and
#'   legs (per side `THI`, `KNE`, `TIB`, `ANK`, `HEE`, `TOE`);
#' * the joint centres computed by the model, renamed from the segment origins
#'   of 'Plug-in Gait': hip `LHJC` (from `LFEP`), knee `LKJC` (`LFEO`), ankle
#'   `LAJC` (`LTIO`), shoulder `LSJC` (`LHUP`), elbow `LEJC` (`LHUO`) and wrist
#'   `LWJC` (`LRAO`), and the same for the right side, plus `CentreOfMass`;
#' * 'Plug-in Gait' joint angles (pelvis, hip, knee, ankle, foot progression),
#'   moments and powers (hip, knee, ankle) as computed by 'Vicon Nexus';
#' * the force plate channels at 1000 Hz with the `FORCE_PLATFORM` parameters,
#'   so [gait_events_forceplate()] works;
#' * the events stored in the files (force plates and markers, visually
#'   checked by the authors).
#'
#' Coordinates are rounded to 0.1 mm, model outputs and forces to 0.01. EMG,
#' the other model outputs and person identifiers are not included.
#'
#' @format A named list of six `gait_trial` objects.
#' @source Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans
#'   A (2023). A full-body motion capture gait dataset of 138 able-bodied
#'   adults across the life span and 50 stroke survivors. *Scientific Data*
#'   10:852. \doi{10.1038/s41597-023-02767-y}. Data: figshare collection
#'   6503791, released under CC0 1.0. Reduced with `data-raw/vancriekinge.R`.
#' @seealso [vancriekinge_reference]
#' @examples
#' names(vancriekinge_trials)
#' vancriekinge_trials$stroke_1
"vancriekinge_trials"

#' Normative gait curves of able-bodied adults
#'
#' Mean and standard deviation over the gait cycle of the 'Plug-in Gait'
#' angles, moments and powers of 138 able-bodied adults aged 21 to 86 years,
#' walking at self-selected speed (Van Criekinge et al. 2023). Cycles were
#' taken from the events in the files (force plates and markers, visually
#' checked by the authors); each person was averaged over their cycles and
#' both sides before pooling, so everyone counts once. Built with
#' [gait_reference()].
#'
#' @format A `gait_reference` tibble with columns `variable` (for example
#'   `"KneeAngles"`), `component` (`"x"`, `"y"`, `"z"`), `percent` (0 to 100),
#'   `mean`, `sd` and `n` (people). Angles in degrees, moments in N mm/kg,
#'   powers in W/kg, as exported by 'Vicon Nexus'.
#' @source Van Criekinge T, et al. (2023). *Scientific Data* 10:852.
#'   \doi{10.1038/s41597-023-02767-y}. Data: figshare collection 6503791,
#'   CC0 1.0. Built with `data-raw/vancriekinge.R`.
#' @examples
#' vancriekinge_reference
#' tr <- gait_cycles(vancriekinge_trials$stroke_1, source = "file")
#' nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
#' plot_gait_curves(nd, reference = vancriekinge_reference, x = tr)
"vancriekinge_reference"
