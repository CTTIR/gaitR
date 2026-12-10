# Validation and reproducibility

This suite separates event timing, force-plate processing, reader coverage and
the GPS numerical oracle. The [validation article](https://cttir.github.io/gaitR/articles/validation.html)
contains figures and tables generated from the saved summaries. Raw recordings
and trial-level outputs are not distributed with the package.

## Run the registered studies

The runner additionally uses `devtools`, `digest`, `dplyr` and `readxl`. Run
from the package root with the documented datasets available locally:

```sh
export GAITR_VALIDATION_DATA=/path/to/open-datasets
export GAITR_VALIDATION_WORKERS=2
Rscript validation/run.R /path/to/new-validation-run
export GAITR_VALIDATION_OUTPUT=/path/to/new-validation-run
Rscript validation/accounting.R
Rscript validation/disposition.R
Rscript validation/summary.R
Rscript validation/subgroups.R
```

The default is **one worker**. Set an explicit shared CPU and memory budget;
workers use processes, so large trials need memory per worker. On Windows the
runner uses serial execution. No script derives its budget from the host CPU
count. Keep BLAS and OpenMP threads at one when using multiple workers.

`run.R` records each dataset's exit status and returns a failing exit code for
missing datasets or failed scripts. It does not silently download missing
studies. Individual dataset scripts retain their documented download commands;
the download and storage requirement should be checked before invoking those.
Pass dataset IDs after the output directory to select a subset. For a small
smoke run, set `GAITR_VALIDATION_LIMIT` to a positive number of files per map;
never present that subset as a full run.

Use a new output directory for each evidence run. Reuse it to resume interrupted
work with the same inputs and source. Per-trial checkpoints are keyed by logical
relative path, input SHA-256, source-file hashes, R/dependency versions and analysis parameters. Changes
invalidate the corresponding cache. Earlier outputs and raw data remain intact.
Manifests record the Git baseline **and** source-file hashes, so uncommitted
refinements cannot be mistaken for an unchanged commit.

Outputs include:

* `input_inventory.csv`: dataset, relative identity, file size and SHA-256.
* `auxiliary_inputs.csv`: force-export and participant/trial metadata checksums.
* `datasets.csv`, `run_status.csv` and per-dataset `*_manifest.json`: provenance,
  versions, worker allocation, exit status and output hashes.
* `checkpoints/`: per-input results, warnings, exclusions, sampling units and
  parameters, with the input and source hashes.
* `trial_accounting.csv` and `accounting_summary.csv`: attempted, read, eligible,
  analysed and excluded counts, duplicate references and edge exclusions.
* `input_disposition.csv`: every inventoried input, including protocol exclusions,
  reader-only recordings and the calculator fixture.
* `*_events.csv`: each eligible reference and its unique matched detection,
  or an explicit missing match; detector failures remain misses.
* `summary_all.csv`: event-pooled descriptive statistics and separate
  participant-weighted estimates with bootstrap intervals.
* `summary_participants.csv`: participant-specific denominators and errors.
* `summary_subgroups.csv` and `subgroup_participants.csv`: speed, clinical group,
  ramp, environment, limb and overground/treadmill conditions, kept separate.

After reviewing a complete run and independent force audit, set
`GAITR_FORCE_AUDIT_OUTPUT` to the independent audit directory and run
`Rscript validation/publish.R` to refresh the article's small aggregate tables
and provenance. Set `GAITR_STRESS_OUTPUT` to the reviewed complete stress run
to include its compact accounting and classifications in the article.
After a targeted repeat, `validation/followup.R` compares saved results with
`GAITR_STRESS_BASELINE_OUTPUT`; `GAITR_FOLLOWUP_OUTPUT` adds this separate
denominator to publication. `validation/treadmill_override.R` accepts a reviewed
`GAITR_TREADMILL_FILES` CSV of dataset-relative paths independently known to be
treadmill recordings. It checks explicit coordinate conversion without changing
detector thresholds; `GAITR_TREADMILL_OUTPUT` publishes that separate result.
`Rscript validation/figure.R` rebuilds the README evidence panel
and its input/recipe/output checksum manifest. The publisher rejects smoke runs
and incomplete registered suites.

For a detector correction after a completed run, `velocity_followup.R` compares
the frozen `GAITR_LEGACY_EVENTS_SOURCE` with the current velocity detector on
every analysed identity in `GAITR_EVENT_BASELINE_OUTPUT`. It counts candidates
that previously interpolated without a threshold bracket or fell in observed
heel gaps. Changed trials must reproduce their saved legacy assignments before
being rematched to the same reference annotations. The original source tables
remain intact; updated tables and a method-specific manifest go to a new run.
Unchanged methods retain their original provenance. A partial smoke comparison
does not write complete event tables and cannot be published as a full replay.

## What the event comparison measures

The shared matcher is the same one used by `gait_compare_events()`. It maximises
valid one-to-one matches of the same side and event type within 150 ms, then
minimises total absolute timing error. Exact ties retain time/input order.
Repeated reference annotations are counted, rather than silently removed or
allowed to reuse a detection. Events within 0.1 s of the recording edges are
excluded consistently. The default processing fills short gaps and filters at
6 Hz before running velocity, Zeni and O'Connor methods.

Bias is detected minus reference time. Bias, SD, MAE and matched-only accuracy
are conditional on a successful match. `all_reference_within_20ms_pct` includes
misses in its denominator. Assessed extras count unused detections in
reference-annotated side/type groups within the labelled window, extended by
the matching tolerance. They are not false-positive rates when only a few
force-plate contacts are labelled. `gait_compare_events()` returns detections
from in-window groups without reference annotations separately as `unassessed`.
Side and event type remain part of the assessed-extra accounting.

Trial IDs preserve the dataset, participant/condition directories and relative
filename. For example, the same basename on two Vielemeyer ramps denotes two
trials. Participant summaries pool that participant's trials before averaging
people equally. The 95% percentile bootstrap intervals resample participants
2,000 times with seed 20261210. These are sample-specific estimates, not clinical
acceptance thresholds or evidence that every stride is independent.

Schreiber subjects 2014001–2014025 were used to choose the velocity threshold;
only subjects 2014026–2014050 enter the held-out summary. No other dataset is
used for tuning. The optional Fukuchi plausibility screen removes both events
of an alternating foot-strike/foot-off pair shorter than **0.25 seconds**, not
25% of a cycle; both the unscreened and screened results are retained.

## Dataset protocols

The machine-readable [registry](registry.csv) and [dataset survey](DATASETS.md)
record the source releases and scope. Dataset IDs below are also runner names.

| ID | Purpose and reference | Source |
|---|---|---|
| `schreiber2019` | Healthy walking at five speeds; manually labelled file events; held-out participants | [Schreiber and Moissenet, 2019](https://doi.org/10.1038/s41597-019-0124-4) |
| `vancriekinge2023` | Healthy and stroke examples; checked file events; subgroups retained | [Van Criekinge et al., 2023](https://doi.org/10.1038/s41597-023-02767-y) |
| `gaitrecvr2024` | Real and virtual environments; events corrected by two experts | [Simonlehner et al., 2024](https://doi.org/10.1038/s41597-024-03939-0) |
| `vielemeyer2026` | Level and ramp walking; force/video checked file events; condition included in trial identity | [Vielemeyer et al., 2026](https://doi.org/10.1038/s41597-025-06535-y) |
| `viglialoro2025` | Parkinson's disease; checked file events and clean force-plate contacts reported separately | [Viglialoro et al., 2025](https://doi.org/10.1038/s41597-025-06209-9) |
| `bertaux2022` | Hip osteoarthritis and controls; force-plate contacts primary, algorithmic file events secondary | [Bertaux et al., 2022](https://doi.org/10.1038/s41597-022-01483-3) |
| `samala2024` | Transtibial prosthesis; force-plate contacts, prosthetic and intact limbs separate | [Samala et al., 2024](https://doi.org/10.6084/m9.figshare.25698006) |
| `fukuchi2018` | Type-3/type-4 force and COP against Visual3D exports; file events and force-plate contacts | [Fukuchi et al., 2018](https://doi.org/10.7717/peerj.4640) |
| `vanderzee2022` | Treadmill force-plate events and estimated versus prescribed belt speed | [van der Zee et al., 2022](https://doi.org/10.1038/s41597-022-01817-1) |
| `gait120_2025` | TRC/MOT reader coverage; two of twelve archives, not an event-timing reference | [Koo et al., 2025](https://doi.org/10.6084/m9.figshare.27677016) |
| `baker2009_gps` | GPS/GVS against calculator workbook values; numerical oracle | [Baker et al., 2009](https://doi.org/10.1016/j.gaitpost.2009.05.020) |

Baker's workbook has no stated redistribution licence and remains outside the
package. The bundled Van Criekinge example trials are CC0; other external inputs
retain the licences described in `DATASETS.md`.

## Independent force-plate audit

The historical type-4 comparison had a zero median but a large upper tail. That
must not be described as identical agreement over all trials. The independent
check uses [ezc3d](https://github.com/pyomeca/ezc3d) to read and calibrate every
available Fukuchi treadmill trial, compares its forces with the published
Visual3D export, and exports 101 deterministic samples per plate for comparison
with gaitR. Neither reader applies an unloaded offset in this comparison. Published-export
error summaries use samples with absolute published vertical force above 200 N
and finite COP; the R/ezc3d sample comparison spans the full recording.

```sh
python validation/fukuchi_independent.py "$GAITR_VALIDATION_DATA/fukuchi2018" "$GAITR_VALIDATION_OUTPUT"
Rscript validation/fukuchi_independent.R
```

The Python script requires NumPy and ezc3d; the audit records their versions.
`fukuchi_ezc3d.csv` keeps every affected trial/plate, reference scaling ratio,
body mass, handrail condition and mean vertical force relative to body weight.
`fukuchi_independent_comparison.csv` records maximum sampled force and COP
differences between independent implementations. Body-weight consistency is a
plausibility check, not proof of the origin of a published processing error.

## Stress coverage and issue disposition

```sh
Rscript validation/stress.R              # every local C3D in the registry
Rscript validation/stress.R 10           # seeded subset per dataset
Rscript validation/stress_summary.R      # classify saved issues and file counts
```

Stress coverage describes the selected local C3D inventory across registered datasets and
[Kuopio C3D files](https://zenodo.org/records/10559504). The reported run
uses the first 17 participants (1,153 C3D members), not all 51 participants
of the full dataset. If Kuopio is still archived, extract only its C3D members to
a separate data directory; the source archive remains unchanged:

```sh
python validation/unpack_c3d.py /path/to/m1_17.zip /separate/data/kuopio2024
```

The extraction verifies each existing member's size and archive CRC, and the
stress checkpoints record its SHA-256. `stress_registry.csv` reports every
selected dataset, including those with no available C3D files. `GAITR_STRESS_DATASETS` can select comma-separated data-directory
IDs. Static/calibration recordings remain in the attempted denominator. The
runner retains original severity and adds a separate classification/disposition:
unsupported operations on known static trials and absence of clean plate
contacts are distinguished from unresolved walking-trial failures. Every
warning and numerical plausibility flag remains visible for review.
`stress_dispositions.csv`, `stress_issue_summary.csv` and
`stress_dataset_summary.csv` distinguish unverified force/moment units,
incomplete marker sets, numerical flags and unresolved failures. Original issue
severity is preserved; repeated warnings from different pipeline stages do not
inflate the reported number of affected files.
Dataset-specific static aliases are listed with their source DOI in
`static-protocols.csv`: Schreiber `_ST`, Van Criekinge `(0)`/`Cal`,
Viglialoro `_S`, and GaitRec-VR `Stand`/`ZS`. These labels are documented in
the respective data descriptors; filename ambiguity is not resolved by
silently assuming a recording is static.

The earlier 7,214-file stress result covered **four** datasets, not all studies.
It must not be used as evidence for the expanded registry. Review the current
`stress_files.csv` and `stress_issues.csv` before describing current coverage.

## Boundaries

Kuopio's markerless data were explored, but reliable video timing and
synchronisation with Vicon were not established from the available metadata.
No markerless event-accuracy claim is made from those trials. An import or
visualisation demonstration is not validation of monocular 3D reconstruction.

A small pooled bias does not establish accuracy for every person or condition.
Slow walking, stroke, ramps and prosthetic gait need subgroup inspection.
Calibration against a laboratory's force plates is separate from changing the
published default method. The article reports the source, denominator and
limitations beside the relevant figures.
