# Butterfly diagram of the ground reaction force

Draws the ground reaction force vectors in the sagittal plane at regular
intervals from the centre of pressure (Pedotti 1977), one fan per foot
contact on a force plate. The shape summarises loading, braking and
push-off of each step.

## Usage

``` r
plot_butterfly(x, every = 0.01, force_scale = 0.8, min_force = 50)
```

## Arguments

- x:

  A `gait_trial` read from a C3D file with type 2 force plates.

- every:

  Interval between vectors in seconds.

- force_scale:

  Length of the vectors in mm per newton.

- min_force:

  Vectors are drawn while the vertical force exceeds this value in
  newtons; near contact edges the centre of pressure is unreliable.

## Value

A 'ggplot2' object.

## References

Pedotti A (1977). A study of motor coordination and neuromuscular
activities in human locomotion. *Biological Cybernetics* 26:53-62.
[doi:10.1007/BF00363992](https://doi.org/10.1007/BF00363992)

## Examples

``` r
plot_butterfly(vancriekinge_trials$healthy_1)
```
