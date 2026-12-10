# Motion-BIDS recording excerpt

Source: Gramann, K., Hohlefeld, F. U., Gehrke, L., and Klug, M. (2021),
*Human cortical dynamics during full-body heading changes*, Scientific Reports
11, 18186. https://doi.org/10.1038/s41598-021-97749-8.
Dataset: https://doi.org/10.18112/openneuro.ds004460.v1.1.0, **CC0**.
The included, unchanged `dataset_description.json` records that license.

The numeric fixture contains the **first 20 original rows** of
`sub-01/ses-body/motion/sub-01_ses-body_task-Rotation_tracksys-PhaseSpace_motion.tsv`.
The three matching sidecars are unchanged. Local basenames are shortened to
`sample_motion.tsv`, `sample_motion.json`, `sample_channels.tsv` and
`sample_channels.json` to keep package archive paths portable; their contents
are unchanged. Metadata came from the OpenNeuro
Git mirror tag `1.1.0` (tree `d35d0a4fe71cbe4aca9dec77dbb16e714bbb0d20`):
https://github.com/OpenNeuroDatasets/ds004460/tree/1.1.0.
A byte-range request to the public object supplied the recording excerpt:
https://s3.amazonaws.com/openneuro.org/ds004460/sub-01/ses-body/motion/sub-01_ses-body_task-Rotation_tracksys-PhaseSpace_motion.tsv.
Retrieved 10 December 2026. SHA-256 of the included excerpt:
`c09fc8e9d977ccc5502c50f4e5c676532adf9d719979dbb240a4daca9ce7809f`.

This is a brief rotation recording, not a gait reference population. It tests
numeric column ordering, source units, a nonzero device clock and omitted
samples. It does not validate the source coordinate-frame description, device
accuracy, or walking-event detection. Quaternion units are retained as supplied
in this historical export (its sidecar labels them `rad`); they are not treated
as Euler angles or changed into joint angles. Full-recording duration and count
metadata are intentionally unchanged and describe the original recording.

The official BIDS examples repository only supplies empty motion tables; those
files alone would not test a numerical reader. These tests use actual samples
plus separate synthetic edge cases. No participant demographics or EEG data
are included.
