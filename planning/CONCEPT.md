# gaitR: scope and scientific roadmap

Status: development version 0.1.0.9000. Package language: en-GB.
This document separates implemented capabilities from methods that still
need their own mathematical specification, fixtures and validation.

## Implemented foundation

- Base-R arrays in an S3 `gait_trial`, explicit point and analog clocks,
  units, anatomical sides, confidence and processing provenance.
- Pure-R C3D reading/writing; Nexus CSV, TRC, MOT/STO and generic keypoint
  readers. Optional c3dr/ezc3d cross-checks and real NumPy interchange.
- Gap filling, zero-lag filtering, cutoff analysis, walking passes,
  treadmill compensation, three kinematic event methods, force-plate
  events, cycle QC and time normalisation.
- Spatiotemporal outcomes, projected joint angles, subject-weighted
  normative curves, Gait Variable Scores and GPS completeness checks.
- Static clinical plots, 3D geometry from supplied markers/joint centres,
  force/COP views, animation, optional Plotly-based interactive inspection,
  and a local Shiny workflow with reproducible exports.
- One-to-one event comparison and reproducible external validation with
  trial identities, input checksums, exclusions and participant accounting.
- Explicit paired clock anchors, drift fitting, anti-aliased resampling,
  proper rigid landmark transforms and calibrated pinhole projection.
- Named two-way ICC forms with SEM/MDC and confidence-interval limits,
  independent and repeated-pair agreement with participant-aware uncertainty.
- Study/trial identity, equal-trial-weighted within-participant visit changes,
  and prespecified participant-weighted reference strata.
- One-system Motion-BIDS import with explicit sidecars, unit preservation,
  missing grid samples and opt-in common-frame metric positions.
- Release-specific Insole-GAITRite raw-channel import with nominal clock
  provenance and separately retained, unaligned reference contacts.
- Original GDI projection and score calculation with an explicitly supplied,
  independently verified feature basis and compatible control normalisation.
  No original coefficients or control data are bundled or estimated.

The README and reference index document the current API. The validation
article defines the scope and limits of the empirical evidence. A successful
reader or a shared data structure alone does not establish agreement between
measurement systems.

## Data and interpretation

Bundled walking trials and the normative reference are the CC0 releases
of Van Criekinge et al. (2023). Short Motion-BIDS (CC0) and Insole-GAITRite
(CC BY 4.0) import fixtures retain their original attribution and values;
other format examples are simulated. No proprietary participant data are
distributed. A common analysis interface
must preserve acquisition units, clocks, missingness and side labels.
De-identification is keyed pseudonymisation with documented free-text limits.

3D views display measured markers and supplied model joint centres. They do
not fit a new anatomical model or reconstruct 3D anatomy from a single video.
The orthographic simulation examples are teaching tools; they omit perspective
and occlusion. Calibrated pinhole projection uses supplied camera parameters
but does not model lens distortion or infer hidden anatomy. Individual
healthy/stroke examples are not cohort comparisons.

## Broader scientific milestone

Current methods have explicit mathematical scope and independent fixtures.
Their empirical application to new measurement systems still requires suitable
recordings. The following gates govern extension beyond the present scope:

| Work | Required evidence |
|---|---|
| Automatic synchronisation or landmark correspondence | Adequately synchronised recordings, ambiguity handling and held-out correspondences |
| Distorted-camera or multi-camera reconstruction | Calibrated camera fixtures, independent reprojection and reconstruction errors |
| Unbalanced or hierarchical reliability models | Separate mathematical specification and independent numerical oracles |
| Clinical longitudinal inference | Prespecified design, confounding/missingness model and participant-level validation |
| New normative populations | Representative sampling, adequate stratum sizes and reference versioning |
| Distributing original GDI reference coefficients | Explicit redistribution permission and source/version evidence; no unlicensed coefficients bundled |
| Additional DIERS, wearable and walkway layouts | Documented formats, licensing/provenance and representative numerical fixtures before advertising support |
| Wearable calibration and walkway agreement | Documented sensor scaling, explicit paired clocks and independent reference measurements |
| Full BIDS dataset inheritance and tracking-system fusion | Validator-compatible metadata resolution and independently aligned multi-system fixtures |
| Markerless measurement agreement | Adequately synchronised reference recordings, explicit calibration and subgroup analysis |

## Delivery gates

Risk-based regression tests, clean package checks, optional-integration
checks, cross-platform CI, readable static figures, keyboard and reduced-
motion controls, offline interactive exports and explicit limitations apply
throughout. Package minimum-R compatibility must be tested separately from
current-release CI. CRAN submission and new co-author approval are separate
release decisions.
