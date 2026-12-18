# Synchronise and compare measurement systems

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

Before two systems are compared statistically, correspondence in **time,
physical landmarks, coordinate frames and units** must be established.
This article uses known synthetic transformations, so the recovered
alignment can be checked against truth. These checks do not establish
clinical agreement between any particular systems.

## Align clocks with independent anchors

Three paired synchronisation pulses map the acquisition clock to the
reference clock. In this example, the offset amounts to 0.20 s and the
difference in rate to 0.2%. `drift = FALSE` fits only an offset; turn on
drift only when the acquisition protocol supports estimating it.

``` r

x <- gait_simulate(n_strides = 5, seed = 7)
anchors <- c(0, 2, 4)
aligned <- gait_synchronise(x, time = anchors,
                           reference_time = 0.2 + 1.002 * anchors,
                           drift = TRUE)
attr(aligned, "clock_fit")
#> $offset
#> [1] 0.2
#> 
#> $scale
#> [1] 1.002
#> 
#> $drift
#> [1] TRUE
#> 
#> $anchors
#>   time reference_time    residual_s
#> 1    0          0.200 -1.110223e-16
#> 2    2          2.204  0.000000e+00
#> 3    4          4.208  0.000000e+00
```

``` r

y <- gait_point(x, "LHEE")[, "z"]
d <- rbind(data.frame(time = gait_time(x), value = y, clock = "Acquisition clock"),
           data.frame(time = gait_time(aligned), value = y, clock = "Reference clock"))
ggplot(d[d$time >= 1 & d$time <= 3, ], aes(time, value, colour = clock, linetype = clock)) +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("#A4583A", "#0072B2")) +
  labs(x = "Time (s)", y = "Left heel height (mm)", colour = NULL, linetype = NULL) +
  .article_theme()
```

![The same recorded values drawn on two clocks. Known paired
synchronisation anchors shift and slightly stretch the acquisition time
axis.](method-comparison_files/figure-html/clock-figure-1.png)

Values are unchanged. Rates, start time and exact event times use the
fitted clock. Recompute cycles after alignment. Apply it **before
filtering and event detection**: a drift correction changes the
interpretation of hertz. Inspect anchor residuals and validate against
independent anchors; two points can always define a perfect line and
provide no residual check. Periodic gait curves alone can have several
plausible time offsets.

## Resample without inventing observations

``` r

resampled <- gait_resample(aligned, rate = 50)
c(acquisition = x$rate, aligned = aligned$rate, resampled = resampled$rate)
#> acquisition     aligned   resampled 
#>    100.0000     99.8004     50.0000
```

Downsampling uses a zero-lag low-pass filter at 0.4 times the new rate.
Filtering and interpolation stay inside valid runs. A gap shorter than
the new sample spacing still creates a break; upsampling never
extrapolates beyond the final measured sample. Very short runs that
cannot support the anti-alias filter become missing. Analog channels
keep their own clock and rate, and event times are not rounded to the
new grid.

## Match physical landmarks and fit a rigid transform

The fit below uses eight supplied marker correspondences. The remaining
landmarks check the transform independently. Both inputs must already be
in the same units. No scale factor or reflection is fitted.

``` r

markers <- gait_point_names(x, type = "marker")
reference <- x$points[201, markers, ]
# A second coordinate frame: 90 degrees about z plus a known translation.
moving <- cbind(-reference[, 2] + 700, reference[, 1] - 400, reference[, 3] + 200)
calibration <- 1:8
fit <- gait_align_landmarks(moving[calibration, ], reference[calibration, ])
recovered <- sweep(moving %*% fit$rotation, 2, fit$translation, "+")
held_out <- setdiff(seq_len(nrow(reference)), calibration)
data.frame(marker = markers[held_out],
           held_out_error_mm = sqrt(rowSums((recovered - reference)^2))[held_out])
#>      marker held_out_error_mm
#> LHEE   LHEE      5.977012e-13
#> RHEE   RHEE      7.608118e-13
#> LTOE   LTOE      1.607775e-13
#> RTOE   RTOE      5.362597e-13
```

``` r

points <- function(z, system, stage) data.frame(x = z[, 1], y = z[, 2],
                                               system = system, stage = stage)
d <- rbind(points(reference, "Reference", "Before"), points(moving, "Moving", "Before"),
           points(reference, "Reference", "After"), points(recovered, "Moving", "After"))
ggplot(d, aes(x, y, colour = system, shape = system)) + geom_point(size = 3) +
  facet_wrap(~stage, ncol = 1) + coord_equal() +
  scale_colour_manual(values = c(Moving = "#A4583A", Reference = "#0072B2")) +
  scale_shape_manual(values = c(Moving = 1, Reference = 3)) +
  labs(x = "Coordinate 1 (mm)", y = "Coordinate 2 (mm)", colour = NULL, shape = NULL) +
  .article_theme()
```

![Original and rotated/translated marker positions before alignment, and
aligned positions overlaid on the reference. Held-out landmarks test the
known
transform.](method-comparison_files/figure-html/landmark-figure-1.png)

The transform applies to these supplied coordinate matrices. It does not
silently rewrite model angles, analog calibrations or force-platform
metadata. An excellent fitted residual can coexist with poor held-out
agreement; marker placement and soft-tissue artefacts remain measurement
differences.

## Use an independently calibrated camera

For an undistorted pinhole camera, intrinsics specify focal lengths and
the principal point in pixels. Extrinsics map world coordinates into the
camera frame, whose positive z axis points in front of the camera.

``` r

K <- matrix(c(800, 0, 320, 0, 800, 240, 0, 0, 1), 3, byrow = TRUE)
world <- rbind(c(0, 0, 2), c(1, 0, 2), c(1, 0, 4), c(0, 0, -1))
gait_project_calibrated(world, intrinsics = K)
#>     x   y depth visible
#> 1 320 240     2    TRUE
#> 2 720 240     2    TRUE
#> 3 520 240     4    TRUE
#> 4  NA  NA    -1   FALSE
```

The same lateral displacement occupies half as many pixels at twice the
depth. Behind-camera and missing points have no image coordinates. The
model does not handle lens distortion, occlusion, image bounds or
unknown depth; `visible` means finite positive depth only. See the
[OpenCV camera
model](https://docs.opencv.org/4.x/d9/d0c/group__calib3d.html) for the
calibration convention.

Once clock, geometry and units are aligned, use
[`gait_compare_events()`](https://cttir.github.io/gaitR/reference/gait_compare_events.md)
for one-to-one event timing. Agreement and reliability estimates require
the appropriate participant/repeat design; repeated strides must not
become independent participant rows.

## References

Kabsch W (1976). A solution for the best rotation to relate two sets of
vectors. *Acta Crystallographica A* 32:922–923.
<https://doi.org/10.1107/S0567739476001873>.
