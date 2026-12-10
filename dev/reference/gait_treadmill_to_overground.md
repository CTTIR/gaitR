# Treadmill walking as overground walking

On a treadmill the person stays in place and the stance foot moves
backwards with the belt. `gait_treadmill_to_overground()` adds the
movement of the belt back to all marker and keypoint positions, so that
the stance foot rests on the ground and the body moves forwards, as in
overground walking. Methods that rely on a foot at rest (the
`"velocity"` method of
[`gait_detect_events()`](https://cttir.github.io/gaitR/dev/reference/gait_detect_events.md),
stride and step lengths of
[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md))
then work unchanged.

## Usage

``` r
gait_treadmill_to_overground(x, speed = NULL)
```

## Arguments

- x:

  A `gait_trial` in laboratory space.

- speed:

  Belt speed in m/s, or `NULL` to estimate it.

## Value

The `gait_trial` with shifted positions; the belt speed in m/s is stored
in `meta$treadmill_speed`.

## Details

The belt speed is estimated from the heel and toe markers: the most
frequent speed along the direction of walking while they are within 30
mm of their lowest level (stance), over both sides. On 304 of 305
treadmill trials of van der Zee et al. (2022) at 0.7 to 2.0 m/s the
median estimate was 0.4 to 1.5 percent above the set speed, never more
than 2.5 percent off (one trial gave no estimate; see the validation
folder of the package source). Joint angles, forces and moments are not
changed. A changing belt speed is not followed; give `speed` when it is
known.

## See also

[`gait_axes()`](https://cttir.github.io/gaitR/dev/reference/gait_axes.md),
which tells whether a trial was recorded on a treadmill.

## Examples

``` r
tr <- gait_simulate(n_strides = 6, seed = 5)
# the same walk on a treadmill at 1.3 m/s
mk <- tr$point_info$type == "marker"
tt <- gait_time(tr)
tm <- tr
tm$points[, mk, "x"] <- tm$points[, mk, "x"] - 1300 * (tt - tt[1])
gait_axes(tm)$treadmill
#> [1] TRUE
back <- gait_treadmill_to_overground(tm)
back$meta$treadmill_speed
#> [1] 1.299898
```
