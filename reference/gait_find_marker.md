# Find the point used for an anatomical role

gaitR finds heel, toe, pelvis and other landmarks automatically for
common marker sets ('Vicon' Plug-in Gait and CGM, 'OpenCap', IOR/CAST
style names) and keypoint skeletons. Use this function to check which
points are used, and the `markers` arguments of processing functions to
override them. Kuopio marker names are also recognised for the heel
(`Foot1`), lateral ankle (`Tibia6`), lateral knee (`Femur6`) and
forefoot (`Foot2`, then `Foot3`). This fallback requires all four
`Pelvis1`–`Pelvis4` cluster labels, and existing conventional marker
names take precedence. The dataset reports swapped forefoot labels in
some recordings; these are forefoot proxies, not a guaranteed hallux
location. Pelvis cluster markers are never relabelled as ASIS, PSIS or
anatomical hip centres.

## Usage

``` r
gait_find_marker(x, role, side = c("left", "right"))
```

## Arguments

- x:

  A `gait_trial`.

- role:

  One of `"heel"`, `"toe"`, `"ankle"`, `"asis"`, `"psis"`, `"hip"`,
  `"knee"`, `"shoulder"`, `"elbow"`, `"wrist"`, `"hand"`.

- side:

  `"left"` or `"right"`.

## Value

The point name, or `NA` if none of the known names is present.

## References

Kuopio gait dataset, version 1.0.0, marker-location table and labelling
caveats.
[doi:10.5281/zenodo.10559504](https://doi.org/10.5281/zenodo.10559504) .

## Examples

``` r
tr <- gait_simulate(n_strides = 2)
gait_find_marker(tr, "heel", "left")
#> [1] "LHEE"
```
