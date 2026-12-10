# Read a clip from the published Insole-GAITRite release

Imports one foot's numeric signals from version 1 of the public
Insole-GAITRite dataset (Zenodo record 19662017). This reader is
specific to that release's 41-column `L.csv`/`R.csv` layout; it is not a
general vendor reader. It preserves 32 pressure-channel values, six
inertial-channel values, two centre-of-pressure channels and the
supplied total. No calibration or physical-unit conversion is applied:
their unit is `"raw"` because the CSV files do not declare sensor
scaling. COP values are not laboratory positions and the result contains
no 3D points or force plates.

## Usage

``` r
gait_read_insole_gaitrite(path, side = c("left", "right"), rate = 64)
```

## Arguments

- path:

  A clip directory containing `L.csv` and/or `R.csv`, with optional
  `gaitrite_test.csv` and `sync_auto.json` from the same published clip.

- side:

  Foot to import. Each call returns one recording.

- rate:

  Positive sample frequency. Defaults to the published nominal 64 Hz;
  supply another value only with an independently established clock.

## Value

A signals-only `gait_trial`. The `signal_info` table identifies each
channel's group and side. Raw reference contacts and synchronization
metadata remain separate under `meta$insole_gaitrite`.

## Details

The CSV files contain no timestamps. The default 64 Hz comes from the
release's nominal sampling frequency. Sample zero is placed at time
zero; lost samples or clock drift cannot be established from these
tables. Left and right recordings are imported separately, without
assuming that their first rows are synchronized.

If present, `gaitrite_test.csv` is read into
`meta$insole_gaitrite$reference_contacts`, retaining original
contact-time fields and the source clock. This table includes both feet
(`Foot` code 0 is left, 1 is right in the accompanying GaitScope
software). Optional `sync_auto.json` is retained as auxiliary metadata.
Its offsets are not applied: the release does not provide a complete
transformation contract. Reference contacts are deliberately absent from
`x$events` until a common clock has been established explicitly, for
example with
[`gait_synchronise()`](https://cttir.github.io/gaitR/reference/gait_synchronise.md).

This verifies a file format, not agreement between wearable and walkway
measurements. No subject names, acquisition dates or absolute
directories are extracted from the reference export. Input-file
provenance retains only basenames. Auxiliary synchronization metadata is
retained verbatim and may contain free text or paths; review it before
sharing and use
[`gait_deidentify()`](https://cttir.github.io/gaitR/reference/gait_deidentify.md)
where appropriate.

## References

Dobrescu CC et al. (2026). An Open Insole-Based Plantar Pressure Dataset
at Varying Cadences Compared Against GAITRite, version 1.
[doi:10.5281/zenodo.19662017](https://doi.org/10.5281/zenodo.19662017) .
CC BY 4.0.

## Examples

``` r
clip <- system.file("extdata", "insole-gaitrite", package = "gaitR")
tr <- gait_read_insole_gaitrite(clip, side = "left")
range(gait_time(tr))  # nominal sample clock, not the GAITRite clock
#> [1] 0.000 3.875
head(tr$signals[, c("PressureSensor 0", "PressureSensor 1", "sumP")])
#>      PressureSensor 0 PressureSensor 1 sumP
#> [1,]               32               34 1059
#> [2,]               31               34 1079
#> [3,]               32               33 1084
#> [4,]               32               34 1108
#> [5,]               31               33 1130
#> [6,]               32               34 1137
tr$meta$insole_gaitrite$reference_contacts
#> # A tibble: 6 × 5
#>   event side  FirstContact FootFlat LastContact
#>   <dbl> <chr>        <dbl>    <dbl>       <dbl>
#> 1     1 left          88.3     88.8        89.0
#> 2     2 right         88.9     89.3        89.5
#> 3     3 left          89.4     89.8        90.1
#> 4     4 right         89.9     90.3        90.6
#> 5     5 left          90.4     90.9        91.1
#> 6     6 right         91.0     91.4        91.6
```
