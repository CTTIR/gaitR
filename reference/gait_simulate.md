# Simulate a gait trial with known ground truth

Generates marker trajectories of a lower-body 'Plug-in Gait' style
marker set and sagittal joint angles for steady walking with known gait
events, speed, cadence, stride length and step width. Several passes
with standing and turning between them can be simulated, as in
laboratory recordings where participants walk back and forth. The
simulation is kinematically simple but has the timing structure of
normal gait, which makes it useful for testing processing chains and for
examples without participant data.

## Usage

``` r
gait_simulate(
  n_strides = 6,
  speed = 1.3,
  cadence = 110,
  rate = 100,
  stance = 0.6,
  step_width = 0.12,
  passes = 1L,
  asymmetry = 0,
  noise = 0,
  seed = NULL
)
```

## Arguments

- n_strides:

  Strides per pass and side.

- speed:

  Walking speed in m/s.

- cadence:

  Cadence in steps/min.

- rate:

  Sampling rate in Hz.

- stance:

  Stance phase as fraction of the cycle.

- step_width:

  Step width in m.

- passes:

  Number of walking passes (alternating direction).

- asymmetry:

  Relative lengthening of right stance (0 = symmetric), for testing
  symmetry measures.

- noise:

  Standard deviation of white measurement noise in mm.

- seed:

  Optional random seed for the noise.

## Value

A `gait_trial` in `"lab"` space (x = progression, z = vertical,
millimetres).

## Details

The ground truth is stored in `x$truth` (`events` and `parameters`) and
is not used by any processing function.

## Examples

``` r
tr <- gait_simulate(n_strides = 4, passes = 2)
tr
#> <gait_trial> lab space, 1084 frames at 100 Hz (10.84 s)
#> Points: angle 6, marker 12
#> Meta: subject_id = sim01; system = gaitR simulation
tr$truth$parameters
#> $speed
#> [1] 1.3
#> 
#> $cadence
#> [1] 110
#> 
#> $stride_time
#> [1] 1.090909
#> 
#> $stride_length
#> [1] 1.418182
#> 
#> $step_width
#> [1] 0.12
#> 
#> $stance_pct
#> [1] 60
#> 
#> $double_support_pct
#> [1] 20
#> 
```
