# Gait events and force plates: methods and validation

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

Every number that gaitR reports per gait cycle depends on two things:
when the foot strikes the ground and leaves it, and, for kinetics, the
force under the foot. This article explains how gaitR finds both and how
well that agrees with reference data. The checks use eleven open
datasets; the scripts and the full tables are in the `validation/`
folder of the source repository, and nothing in them is shipped with the
package.

``` r

library(gaitR)
```

## Four ways to find gait events

[`gait_detect_events()`](https://cttir.github.io/gaitR/dev/reference/gait_detect_events.md)
finds foot strike and foot off from the heel and toe markers:

- `"velocity"` (default): foot strike is the moment the heel slows below
  a threshold (0.35 times the walking speed) on its way to rest; foot
  off is taken from the method of Zeni et al. (2008). The threshold was
  chosen on half of one dataset (Schreiber and Moissenet 2019) and never
  changed.
- `"zeni"`: the heel and toe positions relative to the pelvis (Zeni et
  al. 2008): foot strike when the heel is furthest in front of the
  pelvis, foot off when the toe is furthest behind.
- `"oconnor"`: the vertical velocity of the midpoint between heel and
  toe (O’Connor et al. 2007).
- `"frontal"`: for video seen from the front or back, where the walking
  direction is not visible.

[`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
adds events from the force plates: the force crosses 20 N, and only
contacts where exactly one foot is on the plate count. These are the
reference where a dataset has no checked events.

``` r

x <- gait_filter(gait_fill_gaps(vancriekinge_trials$healthy_1), cutoff = 6)
x <- gait_events_forceplate(x)
cmp <- lapply(c("velocity", "zeni", "oconnor"), function(m) {
  d <- gait_compare_events(gait_detect_events(x, method = m), reference = "forceplate")
  data.frame(method = m, event = d$type, error_ms = round(1000 * d$error, 1))
})
cmp <- do.call(rbind, cmp)
aggregate(error_ms ~ method + event, data = cmp, FUN = mean)
#>     method       event   error_ms
#> 1  oconnor    foot_off -21.500000
#> 2 velocity    foot_off  -7.566667
#> 3     zeni    foot_off  -7.566667
#> 4  oconnor foot_strike  16.400000
#> 5 velocity foot_strike  17.066667
#> 6     zeni foot_strike -28.000000
```

On this trial (mean error against the plates, in ms) the methods agree
on foot off but differ by about 40 ms on foot strike: the method of Zeni
et al. detects it early, as in the original paper, the velocity methods
slightly late.

## Agreement with reference events

The table pools all conditions of each dataset for the default
`"velocity"` method. Bias is detected minus reference time (negative:
too early), MAE the mean absolute error. “Checked” events were set or
corrected by people; “algorithmic” events come from the software of the
authors and are only a comparison, not a truth.

| Dataset | Population | Reference | Event | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % |
|----|----|----|----|----|----|----|----|----|----|
| Schreiber 2019 | healthy, 5 speeds (test subjects) | file (manual) | foot strike | 982 | 98.3 | -4.8 | 22.8 | 16.4 | 69.9 |
| Schreiber 2019 |  |  | foot off | 1473 | 98.7 | -23.6 | 24.2 | 25.1 | 54.5 |
| Van Criekinge 2023 | healthy and stroke | file (checked) | foot strike | 3533 | 96.3 | -0.1 | 27.0 | 17.6 | 72.0 |
| Van Criekinge 2023 |  |  | foot off | 3520 | 96.0 | -5.1 | 22.1 | 15.8 | 73.5 |
| GaitRec-VR 2024 | healthy, real and VR | file (manual) | foot strike | 5333 | 99.6 | -0.7 | 9.5 | 7.4 | 96.2 |
| GaitRec-VR 2024 |  |  | foot off | 5308 | 99.9 | +5.9 | 6.0 | 6.8 | 97.9 |
| Vielemeyer 2026 | healthy, level and ramps | file (plates and video) | foot strike | 2109 | 97.7 | +22.8 | 16.9 | 23.8 | 46.2 |
| Vielemeyer 2026 |  |  | foot off | 2265 | 100.0 | -12.2 | 10.3 | 13.0 | 77.2 |
| Viglialoro 2025 | Parkinson’s disease | file (checked) | foot strike | 1126 | 94.9 | +8.0 | 25.3 | 20.2 | 58.8 |
| Viglialoro 2025 |  |  | foot off | 1042 | 97.9 | +1.2 | 23.0 | 17.7 | 67.0 |
| Viglialoro 2025 |  | force plates | foot strike | 88 | 100.0 | -1.5 | 15.1 | 10.2 | 89.8 |
| Viglialoro 2025 |  |  | foot off | 88 | 100.0 | -12.5 | 10.6 | 14.0 | 76.1 |
| Bertaux 2022 | hip osteoarthritis | force plates | foot strike | 4093 | 99.8 | +4.7 | 19.4 | 13.3 | 80.3 |
| Bertaux 2022 |  |  | foot off | 4081 | 99.6 | +1.0 | 14.6 | 9.7 | 90.9 |
| Bertaux 2022 |  | file (algorithmic) | foot strike | 36663 | 98.8 | +30.5 | 12.0 | 30.5 | 13.9 |
| Bertaux 2022 |  |  | foot off | 28466 | 99.7 | +18.3 | 14.3 | 19.6 | 56.5 |
| Samala 2024 | transtibial prosthesis | force plates | foot strike | 141 | 98.6 | +21.6 | 14.3 | 22.4 | 51.1 |
| Samala 2024 |  |  | foot off | 141 | 99.3 | +5.4 | 13.7 | 11.7 | 79.3 |
| Fukuchi 2018 | healthy, overground and treadmill | force plates | foot strike | 16528 | 99.6 | +15.0 | 11.1 | 16.4 | 65.5 |
| Fukuchi 2018 |  |  | foot off | 16513 | 99.4 | +12.3 | 11.4 | 14.0 | 81.3 |
| van der Zee 2022 | healthy, treadmill | force plates | foot strike | 28091 | 96.4 | +20.7 | 20.1 | 22.9 | 50.6 |
| van der Zee 2022 |  |  | foot off | 28101 | 96.2 | -12.6 | 16.6 | 15.4 | 73.2 |

In total 9,400 trials with about 190,000 reference events. Three things
stand out:

- Against events set or corrected by hand (Schreiber, Van Criekinge,
  GaitRec-VR, Viglialoro) foot strike is found with a bias of -5 to +8
  ms. On GaitRec-VR, whose events were corrected by two experts, 96 % of
  foot strikes and 98 % of foot offs lie within 20 ms.
- Against force plates, foot strike is found 15 to 22 ms late in three
  laboratories (Fukuchi, van der Zee, Samala) and within 5 ms in two
  (Bertaux, Viglialoro): the plate registers the first touch, while the
  heel marker sits above the sole and comes to rest a little later,
  depending on marker placement and shoe. The offset is systematic
  within a laboratory (SD 10 to 20 ms) and can be corrected there if
  plate timing is needed.
- The algorithmic events shipped with the Bertaux data are 30 ms later
  than gaitR’s, while gaitR agrees with the plates of the same trials
  within 5 ms: file events that no one checked are a weak reference.
- Walking down a ramp delays foot strike (bias +38 ms in Vielemeyer et
  al.): the foot lands flatter and the heel slows later.

The methods of Zeni et al. are the better choice when the walking speed
is unknown or changes within a trial; `"oconnor"` misses foot strikes in
shuffling, sloped, prosthetic and treadmill gait (detection 39 to 82 %).

## Treadmill walking

On a treadmill the stance foot moves with the belt, so a heel that
“comes to rest” does not exist.
[`gait_axes()`](https://cttir.github.io/gaitR/dev/reference/gait_axes.md)
recognises treadmill walking and
[`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/dev/reference/gait_treadmill_to_overground.md)
adds the belt movement back: the belt speed is the most frequent speed
of the heel and toe markers in stance.

``` r

sim <- gait_simulate(n_strides = 6, speed = 1.3, seed = 5)
mk <- sim$point_info$type == "marker"
tm <- sim
tm$points[, mk, "x"] <- tm$points[, mk, "x"] - 1300 * (gait_time(tm) - gait_time(tm)[1])
gait_axes(tm)$treadmill
#> [1] TRUE
round(gait_treadmill_to_overground(tm)$meta$treadmill_speed, 3)
#> [1] 1.3
```

On 305 trials of van der Zee et al. (2022) at set speeds of 0.7 to 2.0
m/s the belt speed was estimated in 304; the median estimate was 0.4 to
1.5 % above the set speed, the largest error 2.5 %. The `"velocity"`
method and the stride lengths of
[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/dev/reference/gait_spatiotemporal.md)
use this automatically; on the treadmill trials of Fukuchi et al. (2018)
the velocity method then had a mean absolute error of 16.5 ms for foot
strike against the belt force plates, as overground in the same
laboratory, against 25 ms for the method of Zeni et al.

## Force plates

[`gait_forceplates()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
converts the analog channels of a C3D file into the ground reaction
force, the centre of pressure and the free moment of each plate, for the
four C3D plate types: forces and centre of pressure stored directly
(type 1), forces and moments (type 2, for example AMTI and Bertec),
eight Kistler channels (type 3) and six channels with a calibration
matrix (type 4, for example instrumented treadmills).

Fukuchi et al. (2018) exported the forces and centres of pressure that
‘Visual3D’ computed from the same C3D files. On 1,641 overground trials
with Kistler plates, gaitR agreed within 1.6 N (median) and 0.7 mm; on
328 treadmill trials (type 4) the values were identical once the offset
handling was matched (`zero = "none"`). For four participants the
‘Visual3D’ export reports twice the body weight, while gaitR’s forces
average to body weight: an error in the published export, not in the
plates.

## Gait Profile Score

[`gait_profile_score()`](https://cttir.github.io/gaitR/dev/reference/gait_profile_score.md)
reproduces the GDI-GPS calculator of Baker et al. (2009) to 1e-14
degrees on its example data (23 scores), with the pelvis counted once in
the overall score.

## What this means in practice

- For overground walking with a marker set that has heel and toe
  markers, the default method needs no tuning: it agrees with checked
  events within about one frame at 100 Hz.
- If events must match force plate timing (for example to cut kinetic
  cycles), use
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/dev/reference/gait_forceplates.md)
  where plates exist, or shift the kinematic events by the offset of the
  own laboratory.
- On a treadmill nothing has to be set: the belt is found and added
  back.
- Check
  [`gait_cycles()`](https://cttir.github.io/gaitR/dev/reference/gait_cycles.md)
  reasons (`x$cycles$reason`): cycles with missing or merged events are
  marked invalid rather than silently used.

## References

Baker R, McGinley JL, Schwartz MH, et al. (2009). The Gait Profile Score
and Movement Analysis Profile. *Gait & Posture* 30:265-269.
<https://doi.org/10.1016/j.gaitpost.2009.05.020>.

Bertaux A, et al. (2022). Gait analysis dataset of healthy volunteers
and patients before and 6 months after total hip arthroplasty.
*Scientific Data* 9:399. <https://doi.org/10.1038/s41597-022-01483-3>.

Fukuchi CA, Fukuchi RK, Duarte M (2018). A public dataset of overground
and treadmill walking kinematics and kinetics in healthy individuals.
*PeerJ* 6:e4640. <https://doi.org/10.7717/peerj.4640>.

O’Connor CM, Thorpe SK, O’Malley MJ, Vaughan CL (2007). Automatic
detection of gait events using kinematic data. *Gait & Posture*
25:469-474. <https://doi.org/10.1016/j.gaitpost.2006.05.016>.

Samala M, et al. (2024). A dataset of optical camera and IMU sensor
derived kinematics of thirty transtibial prosthesis wearers.
<https://doi.org/10.6084/m9.figshare.25698006>.

Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at
different walking speeds established on injury-free adult participants.
*Scientific Data* 6:111. <https://doi.org/10.1038/s41597-019-0124-4>.

Simonlehner M, Dumphart B, Horsak B (2024). GaitRec-VR: 3D gait analysis
for walking overground with and without a head-mounted display in
virtual reality. *Scientific Data* 11:1099.
<https://doi.org/10.1038/s41597-024-03939-0>.

van der Zee TJ, Mundinger EM, Kuo AD (2022). A biomechanics dataset of
healthy human walking at various speeds, step lengths and step widths.
*Scientific Data* 9:704. <https://doi.org/10.1038/s41597-022-01817-1>.

Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A
(2023). A full-body motion capture gait dataset of 138 able-bodied
adults across the life span and 50 stroke survivors. *Scientific Data*
10:852. <https://doi.org/10.1038/s41597-023-02767-y>.

Vielemeyer J, et al. (2026). A full-body motion capture gait dataset of
healthy young adults walking ramps up and down. *Scientific Data* 13:18.
<https://doi.org/10.1038/s41597-025-06535-y>.

Viglialoro RM, et al. (2025). Dataset on gait analysis of Parkinsonian
subjects: effect of Nordic walking. *Scientific Data* 12:1937.
<https://doi.org/10.1038/s41597-025-06209-9>.

Zeni JA, Richards JG, Higginson JS (2008). Two simple methods for
determining gait events during treadmill and overground walking using
kinematic data. *Gait & Posture* 27:710-714.
<https://doi.org/10.1016/j.gaitpost.2007.07.007>.
