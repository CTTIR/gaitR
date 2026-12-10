# Force plates and force-plate gait events

`gait_forceplates()` extracts the force plates described in a C3D file
(`FORCE_PLATFORM` group): corners in laboratory coordinates and the
vertical force over time. `gait_events_forceplate()` derives foot strike
and foot off from the vertical force, the usual reference for kinematic
event detection.

## Usage

``` r
gait_forceplates(x)

gait_events_forceplate(x, threshold = 20, min_contact = 0.15, margin = 30)
```

## Arguments

- x:

  A `gait_trial` read from a C3D file with `keep_parameters = TRUE` (the
  default) and analog channels. For plates of type 2 (six channels:
  forces and moments about the transducer origin) `gait_forceplates()`
  also returns the ground reaction force acting on the person and the
  centre of pressure, both in laboratory coordinates (corners define the
  plate axes as in the C3D standard; the centre of pressure follows from
  the moments and `FORCE_PLATFORM:ORIGIN`).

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
rate; `type`; for type 2 plates `force`, an n x 3 matrix in N, and
`cop`, an n x 3 matrix in mm, missing while the plate is unloaded).
`gait_events_forceplate()`: the `gait_trial` with events of source
`"forceplate"`.

## Details

A contact is a period in which the vertical force exceeds `threshold`
newtons for at least `min_contact` seconds. It is assigned to the foot
whose heel and toe are over the plate at mid-contact. A contact is used
only if it is clean: it starts and ends within the recording, and the
heel or toe of the other foot is not near the floor over the plate
during the contact (otherwise both feet may have loaded it), the heel
lies within the plate outline at contact onset and the toe at the end,
and the same foot does not load another plate at the same time. On Vicon
data of 138 adults (Van Criekinge et al. 2023) 97 % of these events
agreed within 20 ms with the labelled events of the dataset. Event times
are interpolated between analog samples.

## Examples

``` r
f <- system.file("extdata", "walk_sim.c3d", package = "gaitR")
length(gait_forceplates(gait_read_c3d(f)))
#> [1] 0
```
