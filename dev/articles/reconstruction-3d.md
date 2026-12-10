# Three-dimensional reconstruction and animation

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

This article builds a three-dimensional picture of walking in stages:
one instant, several points of view, a whole gait cycle, the forces
under the feet and finally an animation. It uses the trials of the open
dataset of Van Criekinge et al. (2023, CC0) that ship with the package:
an able-bodied adult (`healthy_*`) and a person after stroke
(`stroke_*`), recorded with ‘Vicon Nexus’, the full-body ‘Plug-in Gait’
model and force plates.

``` r

library(gaitR)
healthy <- gait_events_forceplate(vancriekinge_trials$healthy_1)
stroke <- gait_events_forceplate(vancriekinge_trials$stroke_2)
```

[`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
adds foot strike and foot off from clean contacts on the force plates;
the reconstruction itself needs only the positions.

## Stage 1: one instant

[`plot_skeleton_3d()`](https://cttir.github.io/gaitR/dev/reference/plot_skeleton_3d.md)
finds the body points by their role, whatever the marker set calls them:
hip, knee and ankle joint centres (`LHJC`, `LKJC`, `LAJC`), shoulder,
elbow and wrist (`LSJC`, `LEJC`, `LWJC`), heel and toe, pelvis, trunk
and head markers. ‘Plug-in Gait’, ISB names such as `L_FLE`, OpenCap
markers and pose estimation keypoints all work. The figure shows the
left side in brown and the right side in blue, the trunk as a grey
surface, the floor with the force plates (shaded while loaded), shadows,
the recent path of the heels and the ground reaction force as an arrow
from the centre of pressure.

``` r

plot_skeleton_3d(healthy, time = 3.3)
```

![](reconstruction-3d_files/figure-html/one-1.png)

Without `time`, the most complete frame near the middle of the trial is
drawn.

## Stage 2: points of view

The camera is set by `azimuth` (0 looks at the right side of the person,
90 at the front, -90 from behind) and `elevation` (degrees above the
floor). The same instant from the side shows the sagittal plane (flexion
and extension), from the front the frontal plane (pelvic obliquity, knee
varus or valgus, step width):

``` r

library(patchwork)
plot_skeleton_3d(healthy, time = 3.3, azimuth = -30, elevation = 12) +
  plot_skeleton_3d(healthy, time = 3.3, azimuth = 0, elevation = 4) +
  plot_skeleton_3d(healthy, time = 3.3, azimuth = 90, elevation = 6)
```

![](reconstruction-3d_files/figure-html/views-1.png)

## Stage 3: a gait cycle at a glance

Several instants in one picture give a stroboscopic view, from light to
dark. Between two foot strikes of the right foot, the able-bodied adult
covers more ground than the person after stroke, and in the stroke trial
the right arm swings much less than the left:

``` r

plot_skeleton_3d(healthy, time = seq(2.76, 3.75, length.out = 6), azimuth = -10)
```

![](reconstruction-3d_files/figure-html/strobe-1.png)

``` r

plot_skeleton_3d(stroke, time = seq(3.64, 4.88, length.out = 6), azimuth = -10)
```

![](reconstruction-3d_files/figure-html/strobe-2.png)

How much less? The swing of the wrist relative to the pelvis along the
walking direction, in millimetres:

``` r

arm_swing <- function(x, side) {
  ax <- gait_axes(x)
  wrist <- gait_point(x, if (side == "left") "LWJC" else "RWJC")[, ax$progression]
  pelvis <- rowMeans(cbind(gait_point(x, "LASI")[, ax$progression],
                           gait_point(x, "RASI")[, ax$progression]))
  round(diff(range(wrist - pelvis, na.rm = TRUE)))
}
data.frame(trial = c("able-bodied", "after stroke"),
           left = c(arm_swing(healthy, "left"), arm_swing(stroke, "left")),
           right = c(arm_swing(healthy, "right"), arm_swing(stroke, "right")))
#>          trial left right
#> 1  able-bodied  421   412
#> 2 after stroke  357   137
```

## Stage 4: the forces under the feet

[`gait_forceplates()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
turns the analog signals into the ground reaction force, the centre of
pressure and the free moment of each plate, for all C3D plate types (1
to 4; see
[`vignette("validation", package = "gaitR")`](https://cttir.github.io/gaitR/dev/articles/validation.md)
for the check against ‘Visual3D’). The path of the centre of pressure
runs under the foot, from the heel at the start of the contact to the
forefoot at its end:

``` r

plates <- gait_forceplates(healthy)
p <- plates[[which.max(vapply(plates, function(p) max(p$fz), numeric(1)))]]
ax <- gait_axes(healthy)
h <- c(ax$progression, ax$mediolateral)
loaded <- which(p$fz > 50)
cop <- data.frame(walk = p$cop[loaded, h[1]], side = p$cop[loaded, h[2]], force = p$fz[loaded])
# the foot on the plate: heel at the first loaded frame, toe at the last
k <- healthy$analog_rate / healthy$rate
f0 <- ceiling(min(loaded) / k)
f1 <- floor(max(loaded) / k)
side <- if (abs(gait_point(healthy, "LHEE")[f0, h[2]] - cop$side[1]) <
            abs(gait_point(healthy, "RHEE")[f0, h[2]] - cop$side[1])) "L" else "R"
foot <- data.frame(walk = c(gait_point(healthy, paste0(side, "HEE"))[f0, h[1]],
                            gait_point(healthy, paste0(side, "TOE"))[f1, h[1]]),
                   side = c(gait_point(healthy, paste0(side, "HEE"))[f0, h[2]],
                            gait_point(healthy, paste0(side, "TOE"))[f1, h[2]]),
                   label = c("heel at\nfoot strike", "toe at\nfoot off"))
outline <- data.frame(walk = p$corners[, h[1]], side = p$corners[, h[2]])
library(ggplot2)
ggplot(cop, aes(walk, side)) +
  geom_polygon(data = outline, fill = "grey96", colour = "grey60") +
  geom_path(aes(colour = force), linewidth = 1.4) +
  geom_point(data = foot, size = 2.5, colour = "grey20") +
  geom_text(data = foot, aes(label = label), size = 3, vjust = -0.6, lineheight = 0.9) +
  scale_colour_gradient(low = "#E8C4B8", high = "#A4583A", name = "Vertical\nforce (N)") +
  coord_equal() +
  labs(x = "Along the walkway (mm)", y = "Across (mm)") +
  theme_gait() +
  theme(legend.position = "right")
```

![](reconstruction-3d_files/figure-html/cop-1.png)

The butterfly diagram (Pedotti 1977) draws the force vectors in the
sagittal plane every 10 ms. Each fan starts leaning backwards (braking)
and ends leaning forwards (push-off). The able-bodied adult repeats the
same shape at every step; after stroke the fans differ from step to
step:

``` r

plot_butterfly(healthy)
```

![](reconstruction-3d_files/figure-html/butterfly-1.png)

``` r

plot_butterfly(stroke)
```

![](reconstruction-3d_files/figure-html/butterfly-2.png)

## Stage 5: animation

[`gait_animate()`](https://cttir.github.io/gaitR/dev/reference/gait_animate.md)
writes the reconstruction as an animated GIF. With `views = "standard"`
it shows the same movement from three points of view at once (oblique,
side and front) above the knee angles and the vertical force, with a
cursor that follows the movement. One stride of the able-bodied adult,
slowed down to 40 % (made with `tools/animation.R` in the source
repository):

``` r

gait_animate(healthy, "walk.gif", from = 2.76, to = 3.74, fps = 12, speed = 0.4,
             views = "standard", width = 960, height = 600)
```

![Animated three-dimensional skeleton of an able-bodied adult walking
over force plates, shown at the same time from an oblique, a side and a
front view, with the ground reaction force vector; below, the knee
angles of both sides and the vertical force with a moving time
cursor](figures/walk.gif)

Other views are named pairs of azimuth and elevation, for example
`views = list(Behind = c(-90, 8), Above = c(-30, 60))`. The `variables`
argument chooses the curves below the figure.

## Other data

The same functions work on the lower-body marker set of simulated
trials, on pose estimation keypoints in 3D and on treadmill trials,
where
[`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/dev/reference/gait_treadmill_to_overground.md)
adds the belt movement back so the figure walks forwards:

``` r

plot_skeleton_3d(gait_simulate(n_strides = 4, seed = 3), time = seq(1, 2, length.out = 6),
                 azimuth = -10)
```

![](reconstruction-3d_files/figure-html/sim-1.png)

## References

Pedotti A (1977). A study of motor coordination and neuromuscular
activities in human locomotion. *Biological Cybernetics* 26:53-62.
<https://doi.org/10.1007/BF00363992>.

Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A
(2023). A full-body motion capture gait dataset of 138 able-bodied
adults across the life span and 50 stroke survivors. *Scientific Data*
10:852. <https://doi.org/10.1038/s41597-023-02767-y>.
