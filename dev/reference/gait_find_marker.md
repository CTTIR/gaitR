# Find the point used for an anatomical role

gaitR finds heel, toe, pelvis and other landmarks automatically for
common marker sets ('Vicon' Plug-in Gait and CGM, 'OpenCap', IOR/CAST
style names) and keypoint skeletons. Use this function to check which
points are used, and the `markers` arguments of processing functions to
override them.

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

## Examples

``` r
tr <- gait_simulate(n_strides = 2)
gait_find_marker(tr, "heel", "left")
#> [1] "LHEE"
```
