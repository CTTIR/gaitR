# Force plates and force-plate gait events

`gait_forceplates()` extracts the force plates described in a C3D file
(`FORCE_PLATFORM` group): corners in laboratory coordinates and the
vertical force over time. `gait_events_forceplate()` derives foot strike
and foot off from the vertical force, the usual reference for kinematic
event detection.

## Usage

``` r
gait_forceplates(x, zero = c("unloaded", "parameter", "none"))

gait_events_forceplate(x, threshold = 20, min_contact = 0.15, margin = 30)
```

## Arguments

- x:

  A `gait_trial` read from a C3D file with `keep_parameters = TRUE` (the
  default) and analog channels. For plates of C3D types 1 to 4
  `gait_forceplates()` also returns the ground reaction force acting on
  the person, the centre of pressure and the free moment, in laboratory
  coordinates: type 1 (forces and the centre of pressure stored
  directly), type 2 (forces and moments about the transducer origin, for
  example AMTI and Bertec), type 3 (Kistler, eight channels) and type 4
  (six channels in volts with `FORCE_PLATFORM:CAL_MATRIX`). The plate
  axes follow from the corners as in the C3D standard.
  `FORCE_PLATFORM:ORIGIN` is read in either sign convention: the
  standard stores the vector from the plate origin to the centre of the
  surface (z negative), older files the opposite vector (z positive). By
  default (`zero = "unloaded"`) the offset of the unloaded plate, the
  median of the samples below 20 N, is removed; `"parameter"` uses the
  frames given in `FORCE_PLATFORM:ZERO` instead and `"none"` keeps the
  signals as stored. On a treadmill the plates are rarely free of load,
  so the offset is less certain there. Force units N or kN and moment
  units N mm, N m or kN m are converted, in any spelling (`"N.m"`,
  `"Nm"`). Missing or unknown units trigger a warning and retain the
  numerical values without conversion. Such outputs have unverified
  dimensional scaling: confirm the acquisition calibration before
  interpreting forces, moments, COP or newton-based contact thresholds.
  A successful read alone does not establish that calibration. Legacy
  voltage-labelled channels outside type 4 retain their supplied
  scaling, assuming that analog scale factors already express physical
  forces and moments; verify this convention for the acquisition.

- zero:

  How the offset of the unloaded plate is removed: `"unloaded"` (median
  of the samples below 20 N), `"parameter"` (the frames in
  `FORCE_PLATFORM:ZERO`) or `"none"`.

- threshold:

  Vertical force in newtons that defines contact.

- min_contact:

  Shortest contact in seconds.

- margin:

  Distance in mm by which a foot may lie outside the plate outline and
  still count as over the plate.

## Value

`gait_forceplates()`: a list with one element per plate (`corners`, a 4
x 3 matrix in mm; `fz`, the vertical force magnitude in N at the analog
rate; `type`; for plates of types 1 to 4 `force`, an n x 3 matrix in N,
`cop`, an n x 3 matrix in mm, and `free_moment`, the moment about the
vertical axis through the centre of pressure in N mm, both missing while
the plate is unloaded). `gait_events_forceplate()`: the `gait_trial`
with events of source `"forceplate"`.

## Details

A contact is a period in which the vertical force exceeds `threshold`
newtons for at least `min_contact` seconds. It is assigned to the foot
whose heel and toe are over the plate at mid-contact. A contact is used
only if it is clean: it starts and ends within the recording, and the
heel or toe of the other foot is not near the floor over the plate
during the contact (otherwise both feet may have loaded it), the heel
lies within the plate outline at contact onset and the toe at the end,
and the same foot does not load another plate at the same time. Force
contacts and labelled kinematic events can follow different definitions;
their timing agreement is dataset specific. Event times are interpolated
between analog samples.

## References

Motion Lab Systems (2008). The C3D File Format User Guide, chapter on
the FORCE_PLATFORM group. <https://www.c3d.org/>

## Examples

``` r
f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
length(gait_forceplates(gait_read_c3d(f)))
#> [1] 0
```
