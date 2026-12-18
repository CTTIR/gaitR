# Gait events and force plates: methods and validation

![gaitR logo](figures/logo.svg)![gaitR logo](figures/logo-dark.svg)

The values reported by gaitR for each gait cycle depend on the timing of
initial contact and foot-off and, for kinetic measurements, on the force
under the foot. This article explains how gaitR finds both and how well
that agrees with reference data. The checks cover nine open event
datasets, an OpenSim reader dataset and a published GPS calculator
example. Reproducible scripts are in the `validation/` folder of the
source repository. The aggregate summary and its provenance are shipped
with this article; external validation recordings and event-level
benchmark outputs remain outside the package.

``` r

library(gaitR)
```

## Four ways to find gait events

[`gait_detect_events()`](https://cttir.github.io/gaitR/reference/gait_detect_events.md)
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
  direction is not visible. This method is not evaluated by the
  three-method benchmark below.

[`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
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

Events are matched **one to one** within 150 ms, separately for each
side and event type. The assignment maximises the number of matches,
then minimises total absolute timing error. A detection cannot satisfy
two annotations. Duplicate references are retained and counted; they are
not silently removed. Reference events within 0.1 s of the recording
edges are excluded.

The tables below include a complete replay of the velocity detector
after repairing threshold interpolation and excluding candidates inside
observed heel-marker gaps. All 10,512 analysed recording identities were
checked, including tuning and supplementary-reference comparisons; their
input checksums matched the original run. Event times changed in 25
Bertaux and 14 Fukuchi recordings, with unchanged event totals. Those
recordings were rematched independently against each frozen reference
source. The other seven datasets and the Zeni/O’Connor outputs were
unchanged, and the original Schreiber tuning/held-out split was
preserved. [Download the correction
accounting](https://cttir.github.io/gaitR/articles/velocity-followup.csv).

Bias is detected minus reference time: a negative value means early
detection. Mean absolute error (MAE) and the original “within 20 ms”
percentage describe **matched events only**. The all-reference
percentage also counts misses as failures. A method can have accurate
matches while missing many events, so both denominators matter. Assessed
extras cover reference-annotated side/type groups in the labelled time
window; in-window detections in unlabelled groups are returned as
`unassessed` by
[`gait_compare_events()`](https://cttir.github.io/gaitR/reference/gait_compare_events.md).
Neither count is a false-positive rate for partially labelled
force-plate contacts.

### Bias and participant uncertainty

Each point represents the mean of the participant-specific biases.
Participants with at least one successful match contribute equally to
this mean. People with no matches remain in the coverage denominator but
have no defined timing bias. Bars are 95% percentile bootstrap intervals
from 2,000 resamples of participants (seed 20261210). They describe
between-participant uncertainty in these recordings, rather than
treating every repeated stride as an independent person. The table below
also retains the event-pooled statistics for comparison with the earlier
validation.

``` r

library(ggplot2)
ggplot(primary, aes(y = label, x = participant_bias_ms)) +
  geom_vline(xintercept = 0, colour = "grey65", linetype = 2) +
  geom_segment(aes(x = participant_bias_low_ms, xend = participant_bias_high_ms,
                   yend = label), linewidth = 0.8, colour = "#376C75") +
  geom_point(size = 2.8, colour = "#376C75") +
  facet_wrap(~event, nrow = 1) +
  labs(x = "Detected − reference time (ms): early ← 0 → late", y = NULL) +
  theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_line(colour = "grey92"),
        strip.text = element_text(face = "bold"), plot.margin = margin(8, 12, 8, 8))
```

![Participant-weighted event timing bias by dataset and reference, with
separate foot strike and foot off panels. Horizontal bars are
participant bootstrap intervals; zero means no average timing
offset.](validation_files/figure-html/validation-bias-atlas-1.png)

### Explore methods and references

On the website, the controls below switch event type and method while
keeping the dataset identities fixed. Hover a point for the reference
count, missed events and all-reference accuracy. The static figures and
downloadable table carry the same information when JavaScript is
unavailable.

### Timing accuracy with missed events included

The solid point is the percentage of **all eligible reference events**
matched within 20 ms. The open point is the percentage among successful
matches only; the gap between them shows the effect of missed events.
Twenty milliseconds is a descriptive reporting threshold, not a
universal clinical acceptance limit. Slow, pathological and sloped
walking should be examined separately.

``` r

ggplot(primary, aes(y = label)) +
  geom_segment(aes(x = all_reference_within_20ms_pct, xend = within_20ms_pct,
                   yend = label), colour = "grey55", linewidth = 0.7) +
  geom_point(aes(x = within_20ms_pct), shape = 21, size = 2.7, fill = "white", colour = "#376C75") +
  geom_point(aes(x = all_reference_within_20ms_pct), shape = 16, size = 2.5, colour = "#376C75") +
  facet_wrap(~event, nrow = 1) +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 25)) +
  labs(x = "Reference events within 20 ms (%)", y = NULL) +
  theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), strip.text = element_text(face = "bold"))
```

![For each study and event type, a filled point shows all-reference
accuracy within 20 milliseconds and an open point shows matched-only
accuracy. Their separation reveals accuracy lost to missed
detections.](validation_files/figure-html/validation-coverage-atlas-1.png)

### Conditions hidden by a pooled average

Slow walking, stroke and downhill ramps do not have interchangeable
timing errors. These prespecified subgroups use the same fixed detector
settings as the pooled analysis. Bias and uncertainty are calculated
within each subgroup; no threshold is retuned to improve the figure.

``` r

subgroups <- read.csv("validation-subgroups.csv", stringsAsFactors = FALSE)
special <- subgroups[subgroups$method == "velocity" & subgroups$reference_source == "file" &
  subgroups$dataset_id %in% c("schreiber2019", "vancriekinge2023", "vielemeyer2026"), ]
special$label <- paste(sub(" [0-9]{4}$", "", special$dataset), special$condition, sep = " · ")
special$label <- factor(special$label, levels = rev(unique(special$label)))
special$event <- factor(special$event, levels = c("foot strike", "foot off"))
ggplot(special, aes(y = label, x = participant_bias_ms)) +
  geom_vline(xintercept = 0, linetype = 2, colour = "grey65") +
  geom_segment(aes(x = participant_bias_low_ms, xend = participant_bias_high_ms,
                   yend = label), linewidth = 0.8, colour = "#376C75") +
  geom_point(size = 2.8, colour = "#376C75") + facet_wrap(~event, nrow = 1) +
  labs(x = "Detected − reference time (ms)", y = NULL) +
  theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), strip.text = element_text(face = "bold"))
```

![Participant-weighted timing bias for five walking speeds, healthy
versus stroke participants, and level/uphill/downhill walking. Foot
strike and foot off are shown separately, exposing subgroup differences
hidden by pooled
results.](validation_files/figure-html/validation-subgroups-1.png)

Schreiber C1 is the slowest walking condition (0–0.4 m/s); C2 and C3 are
0.4–0.8 and 0.8–1.2 m/s, C4 self-selected and C5 fast. These are
condition labels, not individual-speed measurements. [Download all
subgroup
results](https://cttir.github.io/gaitR/articles/validation-subgroups.csv),
including matched and missed counts, all-reference accuracy, hip
osteoarthritis, prosthetic versus intact limbs, real versus virtual
environments and treadmill speeds. The pooled table must not substitute
for the applicable subgroup.

### Complete results

These tables are generated from the same machine-readable summary as the
figures. “Checked” events were set or corrected by people; algorithmic
file events are a comparison with another algorithm. They are not ground
truth. The Schreiber rows contain held-out subjects 2014026–2014050
only; threshold tuning used subjects 2014001–2014025. Trial identities
include participant, condition and relative path: repeated basenames on
different ramps are separate recordings.

``` r

for (m in c("velocity", "zeni", "oconnor")) {
  cat("\n\n#### ", m, "\n\n", sep = "")
  d <- evidence[evidence$method == m, ]
  tab <- d[c("dataset", "reference", "event", "trials", "participants", "n", "n_matched",
             "n_missed", "bias_ms", "mae_ms", "all_reference_within_20ms_pct")]
  names(tab) <- c("Dataset", "Reference", "Event", "Trials", "People", "Reference n",
                  "Matched", "Missed", "Bias ms", "MAE ms", "All within 20 ms %")
  print(knitr::kable(tab, digits = 1))
}
```

#### velocity

|  | Dataset | Reference | Event | Trials | People | Reference n | Matched | Missed | Bias ms | MAE ms | All within 20 ms % |
|:---|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Schreiber 2019 | file (manual) | foot strike | 491 | 22 | 982 | 965 | 17 | -4.8 | 16.4 | 68.7 |
| 2 | Schreiber 2019 | file (manual) | foot off | 491 | 22 | 1473 | 1454 | 19 | -23.6 | 25.1 | 53.8 |
| 7 | Van Criekinge 2023 | file (checked) | foot strike | 601 | 188 | 3534 | 3400 | 134 | -0.1 | 17.6 | 69.3 |
| 8 | Van Criekinge 2023 | file (checked) | foot off | 601 | 188 | 3520 | 3379 | 141 | -5.1 | 15.8 | 70.6 |
| 13 | GaitRec-VR 2024 | file (manual) | foot strike | 821 | 20 | 5333 | 5311 | 22 | -0.7 | 7.4 | 95.8 |
| 14 | GaitRec-VR 2024 | file (manual) | foot off | 821 | 20 | 5308 | 5303 | 5 | 5.9 | 6.8 | 97.9 |
| 19 | Vielemeyer 2026 | file (plates and video) | foot strike | 755 | 13 | 2110 | 2062 | 48 | 22.8 | 23.8 | 45.2 |
| 20 | Vielemeyer 2026 | file (plates and video) | foot off | 755 | 13 | 2265 | 2265 | 0 | -12.2 | 13.0 | 77.2 |
| 25 | Viglialoro 2025 | file (checked) | foot strike | 144 | 24 | 1126 | 1066 | 60 | 8.3 | 20.0 | 55.9 |
| 26 | Viglialoro 2025 | file (checked) | foot off | 144 | 24 | 1042 | 1020 | 22 | 1.2 | 17.7 | 65.5 |
| 31 | Viglialoro 2025 | force plates | foot strike | 51 | 18 | 88 | 88 | 0 | -1.5 | 10.2 | 89.8 |
| 32 | Viglialoro 2025 | force plates | foot off | 51 | 18 | 88 | 88 | 0 | -12.5 | 14.0 | 76.1 |
| 37 | Bertaux 2022 | force plates | foot strike | 2713 | 189 | 4093 | 4083 | 10 | 4.7 | 13.3 | 80.1 |
| 38 | Bertaux 2022 | force plates | foot off | 2709 | 189 | 4081 | 4064 | 17 | 1.0 | 9.7 | 90.5 |
| 43 | Bertaux 2022 | file (algorithmic) | foot strike | 4696 | 189 | 36668 | 36211 | 457 | 30.5 | 30.5 | 13.8 |
| 44 | Bertaux 2022 | file (algorithmic) | foot off | 4684 | 189 | 28466 | 28392 | 74 | 18.3 | 19.6 | 56.4 |
| 49 | Samala 2024 | force plates | foot strike | 85 | 26 | 141 | 139 | 2 | 21.6 | 22.4 | 50.4 |
| 50 | Samala 2024 | force plates | foot off | 85 | 26 | 141 | 140 | 1 | 5.4 | 11.7 | 78.7 |
| 55 | Fukuchi 2018 | force plates | foot strike | 1522 | 42 | 16528 | 16468 | 60 | 15.0 | 16.4 | 65.2 |
| 56 | Fukuchi 2018 | force plates | foot off | 1520 | 42 | 16513 | 16417 | 96 | 12.3 | 14.0 | 80.8 |
| 61 | van der Zee 2022 | force plates | foot strike | 298 | 10 | 28091 | 27083 | 1008 | 20.7 | 22.9 | 48.8 |
| 62 | van der Zee 2022 | force plates | foot off | 298 | 10 | 28101 | 27037 | 1064 | -12.6 | 15.4 | 70.5 |

#### zeni

|  | Dataset | Reference | Event | Trials | People | Reference n | Matched | Missed | Bias ms | MAE ms | All within 20 ms % |
|:---|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3 | Schreiber 2019 | file (manual) | foot strike | 491 | 22 | 982 | 921 | 61 | -52.2 | 52.2 | 8.7 |
| 4 | Schreiber 2019 | file (manual) | foot off | 491 | 22 | 1473 | 1454 | 19 | -23.6 | 25.1 | 53.8 |
| 9 | Van Criekinge 2023 | file (checked) | foot strike | 601 | 188 | 3534 | 3348 | 186 | -47.4 | 48.8 | 8.0 |
| 10 | Van Criekinge 2023 | file (checked) | foot off | 601 | 188 | 3520 | 3379 | 141 | -5.1 | 15.8 | 70.6 |
| 15 | GaitRec-VR 2024 | file (manual) | foot strike | 821 | 20 | 5333 | 5311 | 22 | -45.4 | 45.4 | 0.7 |
| 16 | GaitRec-VR 2024 | file (manual) | foot off | 821 | 20 | 5308 | 5303 | 5 | 5.9 | 6.8 | 97.9 |
| 21 | Vielemeyer 2026 | file (plates and video) | foot strike | 755 | 13 | 2110 | 2062 | 48 | -33.4 | 33.5 | 11.3 |
| 22 | Vielemeyer 2026 | file (plates and video) | foot off | 755 | 13 | 2265 | 2265 | 0 | -12.2 | 13.0 | 77.2 |
| 27 | Viglialoro 2025 | file (checked) | foot strike | 144 | 24 | 1126 | 1065 | 61 | -27.5 | 31.1 | 33.2 |
| 28 | Viglialoro 2025 | file (checked) | foot off | 144 | 24 | 1042 | 1020 | 22 | 1.2 | 17.7 | 65.5 |
| 33 | Viglialoro 2025 | force plates | foot strike | 51 | 18 | 88 | 88 | 0 | -43.0 | 44.5 | 0.0 |
| 34 | Viglialoro 2025 | force plates | foot off | 51 | 18 | 88 | 88 | 0 | -12.5 | 14.0 | 76.1 |
| 39 | Bertaux 2022 | force plates | foot strike | 2713 | 189 | 4093 | 4087 | 6 | -42.5 | 44.3 | 6.0 |
| 40 | Bertaux 2022 | force plates | foot off | 2709 | 189 | 4081 | 4064 | 17 | 1.0 | 9.7 | 90.5 |
| 45 | Bertaux 2022 | file (algorithmic) | foot strike | 4696 | 189 | 36668 | 36228 | 440 | -16.2 | 16.5 | 76.1 |
| 46 | Bertaux 2022 | file (algorithmic) | foot off | 4684 | 189 | 28466 | 28392 | 74 | 18.3 | 19.6 | 56.4 |
| 51 | Samala 2024 | force plates | foot strike | 85 | 26 | 141 | 139 | 2 | -23.3 | 24.6 | 34.0 |
| 52 | Samala 2024 | force plates | foot off | 85 | 26 | 141 | 140 | 1 | 5.4 | 11.7 | 78.7 |
| 57 | Fukuchi 2018 | force plates | foot strike | 1522 | 42 | 16528 | 16517 | 11 | -24.2 | 25.2 | 37.0 |
| 58 | Fukuchi 2018 | force plates | foot off | 1520 | 42 | 16513 | 16503 | 10 | 12.2 | 14.1 | 81.1 |
| 63 | van der Zee 2022 | force plates | foot strike | 298 | 10 | 28091 | 27086 | 1005 | -24.8 | 26.3 | 39.5 |
| 64 | van der Zee 2022 | force plates | foot off | 298 | 10 | 28101 | 27037 | 1064 | -12.6 | 15.4 | 70.5 |

#### oconnor

|  | Dataset | Reference | Event | Trials | People | Reference n | Matched | Missed | Bias ms | MAE ms | All within 20 ms % |
|:---|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | Schreiber 2019 | file (manual) | foot strike | 491 | 22 | 982 | 940 | 42 | 7.8 | 22.3 | 48.2 |
| 6 | Schreiber 2019 | file (manual) | foot off | 491 | 22 | 1473 | 1454 | 19 | -41.3 | 41.4 | 11.5 |
| 11 | Van Criekinge 2023 | file (checked) | foot strike | 601 | 188 | 3534 | 2907 | 627 | -6.9 | 18.4 | 59.8 |
| 12 | Van Criekinge 2023 | file (checked) | foot off | 601 | 188 | 3520 | 3391 | 129 | -16.8 | 22.0 | 53.1 |
| 17 | GaitRec-VR 2024 | file (manual) | foot strike | 821 | 20 | 5333 | 4860 | 473 | 2.6 | 7.0 | 89.1 |
| 18 | GaitRec-VR 2024 | file (manual) | foot off | 821 | 20 | 5308 | 5308 | 0 | -5.8 | 8.5 | 93.2 |
| 23 | Vielemeyer 2026 | file (plates and video) | foot strike | 755 | 13 | 2110 | 885 | 1225 | 16.1 | 17.1 | 26.1 |
| 24 | Vielemeyer 2026 | file (plates and video) | foot off | 755 | 13 | 2265 | 2237 | 28 | -24.7 | 27.5 | 42.0 |
| 29 | Viglialoro 2025 | file (checked) | foot strike | 144 | 24 | 1126 | 408 | 718 | 0.3 | 19.8 | 22.6 |
| 30 | Viglialoro 2025 | file (checked) | foot off | 144 | 24 | 1042 | 1032 | 10 | -9.0 | 20.7 | 54.3 |
| 35 | Viglialoro 2025 | force plates | foot strike | 51 | 18 | 88 | 58 | 30 | -9.6 | 12.0 | 55.7 |
| 36 | Viglialoro 2025 | force plates | foot off | 51 | 18 | 88 | 88 | 0 | -21.1 | 22.0 | 45.5 |
| 41 | Bertaux 2022 | force plates | foot strike | 2713 | 189 | 4093 | 3150 | 943 | 7.2 | 12.9 | 63.1 |
| 42 | Bertaux 2022 | force plates | foot off | 2709 | 189 | 4081 | 4068 | 13 | -24.6 | 25.7 | 37.7 |
| 47 | Bertaux 2022 | file (algorithmic) | foot strike | 4696 | 189 | 36668 | 27565 | 9103 | 34.8 | 35.0 | 5.4 |
| 48 | Bertaux 2022 | file (algorithmic) | foot off | 4684 | 189 | 28466 | 28414 | 52 | -7.3 | 16.2 | 69.2 |
| 53 | Samala 2024 | force plates | foot strike | 85 | 26 | 141 | 115 | 26 | 22.6 | 24.5 | 29.1 |
| 54 | Samala 2024 | force plates | foot off | 85 | 26 | 141 | 140 | 1 | -8.3 | 15.0 | 73.8 |
| 59 | Fukuchi 2018 | force plates | foot strike | 1522 | 42 | 16528 | 16121 | 407 | 16.3 | 17.0 | 62.5 |
| 60 | Fukuchi 2018 | force plates | foot off | 1520 | 42 | 16513 | 16509 | 4 | 3.0 | 8.3 | 93.0 |
| 65 | van der Zee 2022 | force plates | foot strike | 298 | 10 | 28091 | 14255 | 13836 | 7.4 | 18.9 | 32.6 |
| 66 | van der Zee 2022 | force plates | foot off | 298 | 10 | 28101 | 27275 | 826 | -27.7 | 29.0 | 26.1 |

[Download the aggregate
results](https://cttir.github.io/gaitR/articles/validation-data.csv) and
[the source and output
provenance](https://cttir.github.io/gaitR/articles/validation-provenance.json).
Detailed trial accounting, exclusions, warnings and participant-level
summaries are produced by the repository’s `validation/run.R`,
`validation/accounting.R` and `validation/summary.R` scripts. The input
registry records dataset DOIs, and input inventories and run manifests
record SHA-256 checksums, source-file hashes, versions and parameters.
Every failed attempt remains in the accounting.

The observations support three practical distinctions:

- A small average bias does not imply small individual errors or
  complete detection. Inspect both timing spread and missed-event
  counts, especially for slow walking and pathological gait.
- Force-plate contact and heel-marker motion identify related but
  different instants. Any laboratory correction requires its own
  reference recordings; the pooled offset is not a transferable
  calibration constant.
- In the Bertaux comparison, positive detected-minus-file bias means the
  file annotations are **earlier** than gaitR’s events. Agreement
  against those algorithmic annotations should be interpreted separately
  from plate timing.

## Treadmill walking

On a treadmill the stance foot moves with the belt, so a heel that
“comes to rest” does not exist.
[`gait_axes()`](https://cttir.github.io/gaitR/reference/gait_axes.md)
recognises treadmill walking and
[`gait_treadmill_to_overground()`](https://cttir.github.io/gaitR/reference/gait_treadmill_to_overground.md)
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

``` r

restored <- gait_treadmill_to_overground(tm)
trajectory <- rbind(
  data.frame(time = gait_time(tm), position = tm$points[, "LHEE", "x"],
             coordinates = "Fixed laboratory", series = "Observed"),
  data.frame(time = gait_time(restored), position = restored$points[, "LHEE", "x"],
             coordinates = "Belt travel restored", series = "Estimated transform"),
  data.frame(time = gait_time(sim), position = sim$points[, "LHEE", "x"],
             coordinates = "Belt travel restored", series = "Known simulation"))
ggplot(trajectory, aes(time, position / 1000, linetype = series)) +
  geom_line(linewidth = 0.55, colour = "#376C75") +
  facet_wrap(~coordinates, scales = "free_y", ncol = 1) +
  labs(x = "Time (s)", y = "Forward heel position (m)", linetype = NULL) +
  theme_minimal(base_size = 12) + theme(legend.position = "bottom")
```

![A simulated left heel trajectory in fixed laboratory coordinates and
after restoring belt travel. The dotted curve is the known overground
simulation, allowing the estimated transformation to be inspected
directly.](validation_files/figure-html/treadmill-transformation-1.png)

This is an educational simulation with known belt speed 1.3 m/s. It
checks the transformation, not accuracy on a new human recording.

On 305 trials of van der Zee et al. (2022) at set speeds of 0.7 to 2.0
m/s the belt speed was estimated in 304; the median estimate was 0.4 to
1.5 % above the set speed, the largest error 2.52 %. The `"velocity"`
method and the stride lengths of
[`gait_spatiotemporal()`](https://cttir.github.io/gaitR/reference/gait_spatiotemporal.md)
use this automatically; on the treadmill trials of Fukuchi et al. (2018)
the velocity method then had a mean absolute error of 16.5 ms for foot
strike against the belt force plates, as overground in the same
laboratory, against 25 ms for the method of Zeni et al.

Automatic classification has a specific limitation: the pelvis must
remain within a 400 mm horizontal range. In the stress run, four Fukuchi
and eight van der Zee treadmill recordings exceeded this limit
(400.3–761.2 mm). These recordings were treated as overground and
yielded no default events. The default threshold was kept fixed
throughout the validation.

For a recording **independently known to be a treadmill trial**,
explicit conversion provides a reproducible override:

``` r

lab <- gait_read_c3d("known-treadmill-trial.c3d") |>
  gait_fill_gaps() |>
  gait_filter(cutoff = 6)
gait_axes(lab) # Inspect the progression axis against the laboratory convention.
restored <- gait_treadmill_to_overground(lab)
restored$meta$treadmill_speed # Check against the recorded belt setting.
kinematic <- restored |> gait_detect_events() |> gait_cycles()
force_contacts <- gait_events_forceplate(lab) # Use original laboratory coordinates.
```

This recovered events and valid cycles in all twelve recordings, with
14–137 valid cycles per recording. The inferred progression axis agreed
with the dominant horizontal foot motion and the published laboratory
conventions (Fukuchi: x; van der Zee: y). See the [Fukuchi coordinate
documentation](https://wiki.has-motion.com/doku.php?id=other:inspect3d:tutorials:treadmill_walking_in_healthy_individuals)
and the [van der Zee plotting
code](https://github.com/timvanderzee/human-walking-biomechanics/blob/main/2.%20Visualization/GRFplot.m).
The analog streams were unchanged. This demonstrates processing
recovery; it is **not** a new event-accuracy validation or evidence that
automatic classification succeeded. [Download the twelve-recording
results](https://cttir.github.io/gaitR/articles/treadmill-override.csv).

## Force plates

[`gait_forceplates()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
converts the analog channels of a C3D file into the ground reaction
force, the centre of pressure and the free moment of each plate, for the
four C3D plate types: forces and centre of pressure stored directly
(type 1), forces and moments (type 2, for example AMTI and Bertec),
eight Kistler channels (type 3) and six channels with a calibration
matrix (type 4, for example instrumented treadmills).

Fukuchi et al. (2018) exported the forces and centres of pressure
computed by Visual3D from the same C3D files. The overground comparison
uses type-3 plates and unloaded-baseline correction; the treadmill
comparison uses type-4 plates and `zero = "none"`. A zero median
difference does not establish agreement across every recording.

An independent audit with **ezc3d 1.7.2** read and calibrated all 328
available treadmill trials. At 101 uniformly spaced frames per plate,
gaitR agreed with ezc3d to a maximum of 5.7 × 10⁻¹⁴ N over 66,256 force
vectors, and 2.9 × 10⁻¹¹ mm over 44,198 loaded COP samples. These
numerical comparisons check two implementations of the C3D calibration
and transforms; they do not validate the physical calibration of the
laboratory hardware.

The published text exports have three distinct outcomes. Their error
summaries use samples with absolute published vertical force above 200 N
and finite COP; the independent R/ezc3d comparison above samples the
full recording uniformly.

``` r

ggplot(force_evidence, aes(x = log10(1 + max_plate_median_error_N), y = classification)) +
  geom_point(position = position_jitter(width = 0, height = 0.12, seed = 12),
             alpha = 0.65, size = 2, colour = "#376C75") +
  scale_y_discrete(labels = function(x) paste0(x, " (n=", table(force_evidence$classification)[x], ")")) +
  scale_x_continuous(breaks = log10(1 + c(0, 1, 10, 100, 1000)),
                     labels = c("0", "1", "10", "100", "1000")) +
  labs(x = "Maximum plate median force difference per trial (N; log-like scale)", y = NULL) +
  theme_minimal(base_size = 12) + theme(panel.grid.minor = element_blank())
```

![All 328 treadmill trials grouped by agreement with the published force
export: 297 agree within text rounding, 29 have twofold scaling, and two
have other discrepancies. The horizontal axis is maximum plate median
force difference on a log-like
scale.](validation_files/figure-html/force-comparison-atlas-1.png)

- **297 trials:** median force differences are below 0.02 N, consistent
  with text-export rounding.
- **29 trials:** both plates show twofold scaling in the published
  export, involving participants 39–42.
- **Two further trials:** `WBDS17walkT03` and `WBDS41walkT01` have
  large, nonuniform discrepancies. Their cause remains unresolved; they
  are not described as simple doubling or included in an unqualified
  agreement claim.

[Download the per-trial
audit](https://cttir.github.io/gaitR/articles/force-validation.csv). The
scripts `validation/fukuchi_independent.py` and
`validation/fukuchi_independent.R` retain the exact affected subset,
independent-reader version, source hashes, body mass, handrail condition
and sampled comparisons. Mean vertical force relative to recorded body
weight is a plausibility check, not proof of an export-processing error.
Both the discrepancy and the unresolved cases remain visible in the
results.

## Readability and processing robustness

Timing agreement does not establish that every recording supports every
operation. The separate, preserved stress run reads the selected local
C3D inventory: 12,616 files across ten datasets, including 1,153 C3D
files from the first 17 participants of the [Kuopio
dataset](https://zenodo.org/records/10559504), extracted from the local
`m1_17` archive. The other 34 participants are outside this stress
sample. It also attempts filtering, event detection, cycles, force
plates and static 3D plotting. The TRC/MOT reader and GPS workbook have
their own protocols; they do not enter this C3D denominator.

| Dataset | Attempted | Read | Failures before follow-up | Numerical flags | Unverified force units |
|:---|---:|---:|---:|---:|---:|
| bertaux2022 | 5040 | 5040 | 0 | 10 | 0 |
| fukuchi2018 | 2011 | 2011 | 4 | 0 | 0 |
| gaitrecvr2024 | 922 | 922 | 0 | 0 | 882 |
| kuopio2024 | 1153 | 1153 | 1081 | 1 | 0 |
| samala2024 | 182 | 182 | 0 | 0 | 0 |
| schreiber2019 | 1193 | 1193 | 0 | 0 | 0 |
| vancriekinge2023 | 789 | 789 | 1 | 17 | 0 |
| vanderzee2022 | 340 | 340 | 9 | 1 | 0 |
| vielemeyer2026 | 794 | 794 | 0 | 0 | 0 |
| viglialoro2025 | 192 | 192 | 0 | 3 | 0 |

Counts describe **affected files**, rather than repeated messages from
different stages. Original error and warning severities are retained. A
cycle request on an explicitly named static/calibration recording and a
force plot with no loaded plate are classified as expected task
limitations. The same failure in a walking recording remains unresolved;
a successful read does not make the rest of the pipeline valid.
Numerical flags identify recordings whose outputs need inspection, not
automatically proven software defects.

### Targeted follow-up after the marker and geometry fixes

The original stress receipt exposed unrecognised Kuopio rigid-cluster
marker names and unhelpful errors for recordings whose marker
coordinates were all missing. After adding explicitly scoped marker
roles and clear geometry checks, all 1,153 Kuopio recordings in that
archive and fourteen individually reviewed failures from the other
datasets were processed again.

| Dataset | Retested | With computed events | Static 3D rendered | With task errors | With warnings |
|:---|---:|---:|---:|---:|---:|
| fukuchi2018 | 4 | 0 | 4 | 4 | 0 |
| kuopio2024 | 1153 | 1069 | 1114 | 87 | 2 |
| vancriekinge2023 | 1 | 0 | 1 | 1 | 0 |
| vanderzee2022 | 9 | 0 | 8 | 9 | 0 |

The Kuopio follow-up produced default events in 1,069 recordings and
static 3D views in 1,114. These are execution counts, including
calibration tasks, and do not establish clinical accuracy. A complete
Pelvis1–4 cluster provides a fixed cluster centroid for progression; it
does not supply anatomical hip centres. Incomplete clusters and empty
geometry remain explicit limitations. Six participant-14 walking files
contain only unlabelled marker tracks, with no usable pelvis or
foot-role labels; another seven contain only one to three observed
samples for the named pelvis and foot markers. Their movement cannot be
reconstructed from those named samples. The two participant-10 warning
cases exposed interpolation outside a genuine heel-speed threshold
crossing. The corrected detector requires a bracket and observed heel
coordinates. A separate replay of those two files retained nine events
per file, brought every event back within the recording, removed the
warnings and increased valid cycles from two to three per file. The
warning counts in the preserved follow-up table above describe the
earlier source. [Download the two-file repair
accounting](https://cttir.github.io/gaitR/articles/kuopio-repair.csv).
The twelve treadmill cases above still require the manual override. One
van der Zee recording has no finite marker coordinates; one unlabelled
Van Criekinge recording lasts only 0.78 s, with 9.7 mm pelvis excursion
and no file or force-plate events, and yields no default cycles.

[Download the follow-up
accounting](https://cttir.github.io/gaitR/articles/stress-followup.csv).
The full original run and the targeted follow-up have separate source
hashes and denominators; the latter does not replace the original
ten-dataset receipt.

The GaitRec-VR force and moment unit labels are empty in the affected
files. The current reader warns and retains their numerical values
without unit conversion. Their dimensional force scaling therefore
remains unverified, including newton-based contact thresholds.
GaitRec-VR’s timing comparison above uses the expert-corrected **file
events**, not these force-derived contacts. The independent force audit
of Fukuchi recordings is a separate result and does not validate the
missing GaitRec-VR calibration metadata.

[Download per-dataset
accounting](https://cttir.github.io/gaitR/articles/stress-validation.csv)
and [the complete aggregate issue
classifications](https://cttir.github.io/gaitR/articles/stress-issues.csv).
Full file receipts, warnings and checkpoints remain outside the package.
The provenance records the tested source, frozen execution environment
and recovered run interruption; completed checkpoint results were
retained during recovery.

## Gait Profile Score

[`gait_profile_score()`](https://cttir.github.io/gaitR/reference/gait_profile_score.md)
reproduces the GDI-GPS calculator of Baker et al. (2009) to 1e-14
degrees on its example data (23 scores), with the pelvis counted once in
the overall score.

## What this means in practice

- For overground walking with a marker set that has heel and toe
  markers, start with the default method and inspect its output. Mean
  bias, individual error and detection coverage vary with population,
  speed and reference.
- If events must match force plate timing (for example to cut kinetic
  cycles), use
  [`gait_events_forceplate()`](https://cttir.github.io/gaitR/reference/gait_forceplates.md)
  where plates exist, or shift the kinematic events by the offset of the
  own laboratory.
- Automatic treadmill handling needs sufficient valid stance-marker
  motion. Check the estimated belt speed and the trial’s QC before
  interpreting stride lengths; an unavailable estimate is not a zero
  belt speed.
- Check
  [`gait_cycles()`](https://cttir.github.io/gaitR/reference/gait_cycles.md)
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
