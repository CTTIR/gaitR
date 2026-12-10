# Read one Motion-BIDS tracking system

Reads the headerless numeric motion table and its explicit sidecars
following Motion-BIDS (BIDS 1.11.2). Each channel remains available in
`signals`, with its original name and unit. Complete metric `POS`
triplets may additionally become marker points in millimetres. Axes and
reference-frame origins are preserved, not reoriented. Quaternion and
Euler channels remain scalar signals; no joint angles, anatomical
landmarks or camera calibration are inferred. A full marker set is still
needed for gait processing.

## Usage

``` r
gait_read_bids_motion(
  path,
  channels = sub("_motion\\.tsv$", "_channels.tsv", path),
  metadata = sub("\\.tsv$", ".json", path),
  frames = sub("_motion\\.tsv$", "_channels.json", path),
  positions = FALSE,
  vertical = NULL,
  rate = NULL,
  mask_bad = TRUE,
  max_frames = 1000000L
)
```

## Arguments

- path:

  Path to one `*_motion.tsv` (no header).

- channels:

  Path to its `*_channels.tsv` table.

- metadata:

  Path to its resolved `*_motion.json` metadata.

- frames:

  Path to its resolved `*_channels.json` frame definitions, or `NULL`.
  An absent adjacent file is allowed for signals-only import.

- positions:

  Explicitly include complete `POS` x/y/z triplets as points. Requires
  metric units and one named reference frame shared by those channels.

- vertical:

  Positive-up axis (`"x"`, `"y"`, `"z"`), or `NULL` to use the single
  `S` axis in the frame's declared `SpatialAxes`. Required explicitly
  when the declaration is missing or does not define a positive-up axis.

- rate:

  Optional positive grid rate in Hz. With latency data, timestamps must
  agree with this grid; without it, overrides the metadata rate.

- mask_bad:

  Replace channels marked `status = "bad"` with missing values.

- max_frames:

  Maximum output grid size; guards against accidental clock
  discontinuities and unexpectedly large allocations.

## Value

A `gait_trial`. Signal units and coordinates retain their source
conventions; point positions alone are converted to millimetres.

## Details

A single `LATENCY` channel, in seconds, takes precedence over metadata
rates. Its finite, increasing timestamps must lie on a uniform grid.
Missing grid rows become `NA` without interpolation. The grid interval
is the median timestamp difference unless `rate` is supplied; this
assumes most adjacent rows are consecutive samples. The original first
timestamp is retained as `start_time`, including a nonzero device-clock
offset. Without a latency channel, effective sampling frequency takes
precedence over nominal frequency and the first sample is at zero. A
common channel-specific rate that differs from both metadata rates takes
precedence when every channel declares it; a partial conflicting
declaration is rejected. Use
[`gait_synchronise()`](https://cttir.github.io/gaitR/reference/gait_synchronise.md)
for an explicit clock change. Irregular timestamps require a separate,
documented preprocessing decision and are rejected here.

This is a recording reader, not a BIDS validator. Resolve BIDS
inheritance before calling it: the default paths refer only to adjacent
matching files. It does not merge tracking systems, interpret
`scans.tsv`, import task events, or decode physiological sidecars.
Missing-value codes are applied literally when declared; bad channels
are masked by default. Raw channel descriptions, clock decisions and
sidecar basenames are retained in `meta$bids_motion`. Absolute source
directories are not stored. Sidecar text may still contain identifiers;
review it and use
[`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md)
before sharing.

## References

Jeung S et al. (2024). Motion-BIDS: an extension to the brain imaging
data structure to organize motion data for reproducible research.
[doi:10.1038/s41597-024-03559-8](https://doi.org/10.1038/s41597-024-03559-8)
.

## Examples

``` r
f <- system.file("extdata", "bids-motion", "sample_motion.tsv", package = "gaitR")
tr <- gait_read_bids_motion(f)
head(gait_time(tr))  # original nonzero device clock
#> [1] 19698.30 19698.31 19698.32 19698.34 19698.35 19698.36
tr$meta$bids_motion$inserted_missing_frames
#> [1] 4
# This excerpt has four tracked rigid bodies, not an anatomical skeleton.
xyz <- gait_read_bids_motion(f, positions = TRUE)
gait_point_names(xyz)
#> [1] "Rigid1" "Rigid2" "Rigid3" "Rigid4"
```
