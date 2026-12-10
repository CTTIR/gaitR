# Example gait trials from an open dataset

Six walking trials recorded with 'Vicon' and the 'Plug-in Gait' model:
three of an able-bodied adult (`healthy_1` to `healthy_3`) and three of
a person after stroke (`stroke_1` to `stroke_3`), from the open dataset
of Van Criekinge et al. (2023). Each element is a `gait_trial` read with
[`gait_read_c3d()`](https://cttir.github.io/gaitR/dev/reference/gait_read_c3d.md)
and reduced to keep the package small:

## Usage

``` r
vancriekinge_trials
```

## Format

A named list of six `gait_trial` objects.

## Source

Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A
(2023). A full-body motion capture gait dataset of 138 able-bodied
adults across the life span and 50 stroke survivors. *Scientific Data*
10:852.
[doi:10.1038/s41597-023-02767-y](https://doi.org/10.1038/s41597-023-02767-y)
. Data: figshare collection 6503791, released under CC0 1.0. Reduced
with `data-raw/vancriekinge.R`.

## Details

- the full-body 'Plug-in Gait' markers: head (`LFHD`, `RFHD`, `LBHD`,
  `RBHD`), trunk (`C7`, `T10`, `CLAV`, `STRN`), arms (per side `SHO`,
  `ELB`, `WRA`, `WRB`, `FIN`), pelvis (`LASI`, `RASI`, `LPSI`, `RPSI`,
  `SACR`) and legs (per side `THI`, `KNE`, `TIB`, `ANK`, `HEE`, `TOE`);

- the joint centres computed by the model, renamed from the segment
  origins of 'Plug-in Gait': hip `LHJC` (from `LFEP`), knee `LKJC`
  (`LFEO`), ankle `LAJC` (`LTIO`), shoulder `LSJC` (`LHUP`), elbow
  `LEJC` (`LHUO`) and wrist `LWJC` (`LRAO`), and the same for the right
  side, plus `CentreOfMass`;

- 'Plug-in Gait' joint angles (pelvis, hip, knee, ankle, foot
  progression), moments and powers (hip, knee, ankle) as computed by
  'Vicon Nexus';

- the force plate channels at 1000 Hz with the `FORCE_PLATFORM`
  parameters, so
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
  works;

- the events stored in the files (force plates and markers, visually
  checked by the authors).

Coordinates are rounded to 0.1 mm, model outputs and forces to 0.01.
EMG, the other model outputs and person identifiers are not included.

## See also

[vancriekinge_reference](https://cttir.github.io/gaitR/dev/reference/vancriekinge_reference.md)

## Examples

``` r
names(vancriekinge_trials)
#> [1] "healthy_1" "healthy_2" "healthy_3" "stroke_1"  "stroke_2"  "stroke_3" 
vancriekinge_trials$stroke_1
#> <gait_trial> lab space, 397 frames at 100 Hz (3.97 s)
#> Points: angle 10, marker 47, moment 6, power 6
#> Analogs: 24 channels at 1000 Hz
#> Events: left foot_off 3, left foot_strike 4, right foot_off 4, right foot_strike 3
#> Meta: subject_id = stroke01; trial = 1; condition = stroke; system = Vicon Nexus 2.13.0.138379h; anthropometry = 80 1710
```
