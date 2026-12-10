# Validation

Scripts in this folder check gaitR against open reference datasets. The data
are downloaded on demand into `validation/data/` and results are written to
`validation/output/`; neither is part of the repository or the package.
All tables below were last re-run on 10 December 2026, after the pelvis
centre was made robust to single missing markers, the treadmill handling was
added and force plate types 1 to 4 were implemented.

Eleven open datasets are used (see `DATASETS.md` for the survey of more than
40 and the reasons for the choice). One table over all of them, for each
event method and reference, is written by

```sh
Rscript validation/summary.R   # after the dataset scripts, -> output/summary_all.csv
```

and shown in the package article `vignette("validation")`.

## Gait events: Schreiber and Moissenet (2019)

```sh
Rscript validation/schreiber2019.R
```

Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at
different walking speeds established on injury-free adult participants.
*Scientific Data* 6:111. <https://doi.org/10.1038/s41597-019-0124-4>.
Data: <https://doi.org/10.6084/m9.figshare.7734767> (CC BY 4.0).

50 adults without injury walked overground at five speeds: C1 0 to 0.4 m/s,
C2 0.4 to 0.8 m/s, C3 0.8 to 1.2 m/s, C4 self-selected and C5 fast. Qualisys
C3D at 100 Hz with the ISB marker set (heel: calcaneus `FCC`, toe: second
metatarsal head `FM2`) and labelled foot strike and foot off events in the
files, set manually by one operator (force plate threshold 5 N or markers),
which serve as reference.

**Procedure.** 1,143 trials were read with `gait_read_c3d()`, gaps were filled,
trajectories were filtered at 6 Hz and events were detected with each method.
Each reference event was matched to the nearest detected event of the same
side and type within 150 ms. Events within 0.1 s of the start or end of a
trial were excluded (each trial holds about one stride). The threshold of the
velocity method (0.35 times the walking speed) was chosen on subjects
2014001 to 2014025 among 0.1 to 0.5 and absolute values of 200 to 500 mm/s;
the table shows only subjects 2014026 to 2014050, which were not used for any
choice.

**Results (test subjects).** Bias = mean of detected minus reference time;
"Extra" = detected events without a reference event within the labelled
window.

| Method | Event | Speed | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % | Extra |
|---|---|---|---|---|---|---|---|---|---|
| velocity | foot off | all | 1473 | 98.7 | -23.6 | 24.2 | 25.1 | 54.5 | 1 |
| velocity | foot off | C1 | 315 | 94.0 | -55.0 | 26.1 | 55.2 | 7.4 | 1 |
| velocity | foot off | C2 | 294 | 100.0 | -29.6 | 17.7 | 30.2 | 30.6 | 0 |
| velocity | foot off | C3 | 282 | 100.0 | -15.4 | 11.5 | 16.3 | 64.9 | 0 |
| velocity | foot off | C4 | 303 | 100.0 | -11.2 | 11.7 | 13.0 | 76.6 | 0 |
| velocity | foot off | C5 | 279 | 100.0 | -5.9 | 9.8 | 9.6 | 95.0 | 0 |
| zeni | foot off | all | 1473 | 98.7 | -23.6 | 24.2 | 25.1 | 54.5 | 55 |
| zeni | foot off | C1 | 315 | 94.0 | -55.0 | 26.1 | 55.2 | 7.4 | 49 |
| zeni | foot off | C2 | 294 | 100.0 | -29.6 | 17.7 | 30.2 | 30.6 | 6 |
| zeni | foot off | C3 | 282 | 100.0 | -15.4 | 11.5 | 16.3 | 64.9 | 0 |
| zeni | foot off | C4 | 303 | 100.0 | -11.2 | 11.7 | 13.0 | 76.6 | 0 |
| zeni | foot off | C5 | 279 | 100.0 | -5.9 | 9.8 | 9.6 | 95.0 | 0 |
| oconnor | foot off | all | 1473 | 98.7 | -41.3 | 20.4 | 41.4 | 11.7 | 779 |
| oconnor | foot off | C1 | 315 | 94.0 | -57.5 | 24.1 | 57.8 | 4.4 | 208 |
| oconnor | foot off | C2 | 294 | 100.0 | -51.4 | 19.4 | 51.4 | 4.1 | 195 |
| oconnor | foot off | C3 | 282 | 100.0 | -36.9 | 13.0 | 36.9 | 9.9 | 169 |
| oconnor | foot off | C4 | 303 | 100.0 | -33.0 | 13.2 | 33.1 | 14.5 | 141 |
| oconnor | foot off | C5 | 279 | 100.0 | -27.1 | 11.4 | 27.2 | 26.2 | 66 |
| velocity | foot strike | all | 982 | 98.3 | -4.8 | 22.8 | 16.4 | 69.9 | 1 |
| velocity | foot strike | C1 | 210 | 91.9 | -23.4 | 33.0 | 30.8 | 39.4 | 1 |
| velocity | foot strike | C2 | 196 | 100.0 | -12.7 | 19.1 | 19.1 | 55.1 | 0 |
| velocity | foot strike | C3 | 188 | 100.0 | +1.1 | 14.4 | 11.5 | 83.0 | 0 |
| velocity | foot strike | C4 | 202 | 100.0 | +3.6 | 12.5 | 10.2 | 86.6 | 0 |
| velocity | foot strike | C5 | 186 | 100.0 | +8.0 | 9.7 | 10.3 | 86.0 | 0 |
| zeni | foot strike | all | 982 | 93.8 | -52.2 | 30.8 | 52.2 | 9.2 | 55 |
| zeni | foot strike | C1 | 210 | 73.8 | -95.4 | 35.1 | 95.4 | 2.6 | 49 |
| zeni | foot strike | C2 | 196 | 96.9 | -63.9 | 24.1 | 63.9 | 3.2 | 6 |
| zeni | foot strike | C3 | 188 | 100.0 | -40.6 | 16.3 | 40.6 | 10.6 | 0 |
| zeni | foot strike | C4 | 202 | 100.0 | -37.1 | 14.1 | 37.1 | 13.9 | 0 |
| zeni | foot strike | C5 | 186 | 100.0 | -32.2 | 10.3 | 32.2 | 14.5 | 0 |
| oconnor | foot strike | all | 982 | 95.7 | +7.8 | 25.3 | 22.3 | 50.3 | 779 |
| oconnor | foot strike | C1 | 210 | 87.1 | -22.5 | 29.1 | 31.8 | 30.1 | 208 |
| oconnor | foot strike | C2 | 196 | 98.0 | -0.9 | 20.4 | 16.1 | 69.8 | 195 |
| oconnor | foot strike | C3 | 188 | 97.3 | +17.4 | 14.8 | 19.1 | 57.9 | 169 |
| oconnor | foot strike | C4 | 202 | 97.5 | +20.5 | 12.5 | 20.7 | 53.8 | 141 |
| oconnor | foot strike | C5 | 186 | 99.5 | +24.0 | 10.0 | 24.0 | 38.9 | 66 |

**Findings.**

* The velocity method (now the default) times foot strike with little bias
  at self-selected and fast speeds (+4 and +8 ms, MAE about 10 ms, 87 % within
  20 ms at self-selected speed).
* The coordinate method of Zeni et al. (2008) detects foot strike 30 to 40 ms
  early at normal speeds and up to about 95 ms early when walking very slowly.
  Its foot off is accurate at normal and fast speeds (bias -11 and -6 ms) and
  is used by the velocity method unchanged.
* The O'Connor et al. (2007) foot velocity algorithm detects foot off about
  30 ms early and produces extra events at slow speeds.
* All methods are inaccurate at very slow walking (C1, below 0.4 m/s), where
  foot motion is small relative to marker noise. Results at those speeds
  need visual checks (`plot_gait_events()`).

Results depend on the marker set: the calcaneus and second metatarsal markers
used here sit differently from 'Plug-in Gait' `HEE` and `TOE`. Further datasets are catalogued in [`DATASETS.md`](DATASETS.md).

## Gait events: Van Criekinge et al. (2023), Vicon 'Plug-in Gait'

Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A (2023).
A full-body motion capture gait dataset of 138 able-bodied adults across the
life span and 50 stroke survivors. *Scientific Data* 10:852.
<https://doi.org/10.1038/s41597-023-02767-y>. Data: figshare collection
<https://doi.org/10.6084/m9.figshare.c.6503791> (C3D files CC0).

Vicon Nexus, full-body 'Plug-in Gait' (`HEE`, `TOE`), 100 Hz, overground
walking at self-selected speed; gait events stored in the files, set from force
plates (10 N) together with heel and ankle markers and all checked visually
by the authors. 601 trials
of 188 people (138 able-bodied adults aged 21 to 86, 50 people after stroke)
contained reference events. The procedure was the same as above. **Nothing was
tuned on these data:** the velocity threshold had been fixed on Schreiber and
Moissenet (2019) before they were opened, so the table is an independent test.

```sh
Rscript validation/vancriekinge2023.R
```

| Method | Event | Group | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % | Extra |
|---|---|---|---|---|---|---|---|---|---|
| velocity | foot off | healthy | 2403 | 99.0 | +0.2 | 15.3 | 11.1 | 85.5 | 21 |
| velocity | foot off | stroke | 1117 | 89.5 | -17.9 | 29.3 | 27.2 | 45.0 | 11 |
| zeni | foot off | healthy | 2403 | 99.0 | +0.2 | 15.3 | 11.1 | 85.5 | 23 |
| zeni | foot off | stroke | 1117 | 89.5 | -17.9 | 29.3 | 27.2 | 45.0 | 42 |
| oconnor | foot off | healthy | 2403 | 99.4 | -12.2 | 16.9 | 17.2 | 63.2 | 763 |
| oconnor | foot off | stroke | 1117 | 89.7 | -27.7 | 31.3 | 33.3 | 35.8 | 138 |
| velocity | foot strike | healthy | 2422 | 98.3 | -0.5 | 20.0 | 13.4 | 80.3 | 21 |
| velocity | foot strike | stroke | 1111 | 91.9 | +0.9 | 38.7 | 27.3 | 52.6 | 11 |
| zeni | foot strike | healthy | 2422 | 98.1 | -45.6 | 19.9 | 46.4 | 5.7 | 23 |
| zeni | foot strike | stroke | 1111 | 87.5 | -51.9 | 38.5 | 54.7 | 15.1 | 42 |
| oconnor | foot strike | healthy | 2422 | 95.7 | +0.4 | 18.9 | 12.8 | 81.7 | 763 |
| oconnor | foot strike | stroke | 1111 | 53.2 | -35.6 | 39.3 | 40.6 | 37.2 | 138 |

**Findings.**

* The default velocity method reproduced its Schreiber result on 'Plug-in
  Gait' data: foot strike bias -0.4 ms (MAE 13 ms) in able-bodied adults and
  +0.9 ms (MAE 27 ms) after stroke; Zeni detected foot strike 45 to 52 ms
  early.
* Foot off (Zeni, used by the default) was unbiased in able-bodied adults
  (+0.3 ms, MAE 11 ms) and 18 ms early after stroke.
* O'Connor matched the default for foot strike in able-bodied adults but
  produced many extra events (759 in 450 trials) and found only half of the
  foot strikes after stroke.
* Missed events after stroke concentrated in people walking slower than about
  0.35 m/s (for example 0.1 m/s), the limitation already seen for very slow
  walking above. Pathological gait has larger errors (SD 29 to 39 ms):
  check events visually (`plot_gait_events()`) or use force plate events where
  available.
* The data revealed a reader problem, now fixed: C3D files with labels of two
  subject prefixes kept the prefixes, so heel and pelvis markers were not
  found.

## Gait events: Parkinson's disease, Viglialoro et al. (2025)

Viglialoro RM, et al. (2025). Dataset on gait analysis of Parkinsonian
subjects: effect of Nordic walking. *Scientific Data* 12:1937.
<https://doi.org/10.1038/s41597-025-06209-9>. Data:
<https://doi.org/10.6084/m9.figshare.29371769> (CC BY 4.0).

24 people with Parkinson's disease, three walking trials each before and after
training (144 trials); Vicon Nexus 2.16 at 100 Hz, two AMTI force plates at
1000 Hz. Two references: the events in the C3D files (detected by Nexus and
refined by experts against video and force plates) and events derived from
the force plates with `gait_events_forceplate()` (88 clean single-foot
contacts). Nothing was tuned on these data. "Extra" is not meaningful for the
force-plate reference, which covers only the plate contacts.

```sh
Rscript validation/viglialoro2025.R
```

| Method | Event | Reference | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % | Extra |
|---|---|---|---|---|---|---|---|---|---|
| velocity | foot off | file | 1042 | 97.9 | +1.2 | 23.0 | 17.7 | 67.0 | 25 |
| velocity | foot off | forceplate | 88 | 100.0 | -12.5 | 10.6 | 14.0 | 76.1 | 102 |
| zeni | foot off | file | 1042 | 97.9 | +1.2 | 23.0 | 17.7 | 67.0 | 26 |
| zeni | foot off | forceplate | 88 | 100.0 | -12.5 | 10.6 | 14.0 | 76.1 | 102 |
| oconnor | foot off | file | 1042 | 99.0 | -9.0 | 24.3 | 20.7 | 54.8 | 355 |
| oconnor | foot off | forceplate | 88 | 100.0 | -21.1 | 13.4 | 22.0 | 45.5 | 127 |
| velocity | foot strike | file | 1126 | 94.9 | +8.0 | 25.3 | 20.2 | 58.8 | 25 |
| velocity | foot strike | forceplate | 88 | 100.0 | -1.5 | 15.1 | 10.2 | 89.8 | 102 |
| zeni | foot strike | file | 1126 | 94.8 | -27.7 | 25.7 | 31.3 | 35.1 | 26 |
| zeni | foot strike | forceplate | 88 | 100.0 | -43.0 | 17.0 | 44.5 | 0.0 | 102 |
| oconnor | foot strike | file | 1126 | 36.5 | -0.4 | 29.3 | 20.4 | 61.8 | 355 |
| oconnor | foot strike | forceplate | 88 | 65.9 | -9.6 | 11.4 | 12.0 | 84.5 | 127 |

**Findings.** Against the force plates, the default method timed foot strike
with -1.5 ms bias (MAE 10 ms, 90 % within 20 ms) in Parkinson's gait; Zeni
was 43 ms early. Foot off was 12.5 ms early. Against the curated events of the
files, which partly come from Nexus' own detection, agreement was lower
(foot strike +8 ms, MAE 20 ms). O'Connor missed two thirds of foot strikes
against the file events.

The data also showed that TRC exports from Vicon Nexus may lack the
`PathFileType` line and use Z as the vertical axis; the TRC reader now
handles both.

## Gait events: hip osteoarthritis, Bertaux et al. (2022)

Bertaux A, et al. (2022). Gait analysis dataset of healthy volunteers and
patients before and 6 months after total hip arthroplasty. *Scientific Data*
9:399. <https://doi.org/10.1038/s41597-022-01483-3>. Data: figshare
13656233, 14420645, 14420756, 15022827 (CC BY 4.0).

4,696 walking trials of healthy volunteers and of patients with hip
osteoarthritis before and six months after total hip arthroplasty (THA);
Vicon Nexus 1.8.5 at 100 Hz, two force plates at 1000 Hz. The events in the
files were set by an algorithm, so the reference is the force plate
(`gait_events_forceplate()`, clean single-foot contacts). Nothing was tuned
on these data.

```sh
Rscript validation/bertaux2022.R
```

| Method | Event | Group | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % |
|---|---|---|---|---|---|---|---|---|
| velocity | foot off | healthy | 1508 | 99.5 | +4.1 | 10.8 | 8.2 | 94.7 |
| velocity | foot off | hip OA after THA | 1224 | 99.8 | -1.9 | 14.2 | 9.6 | 90.8 |
| velocity | foot off | hip OA before THA | 1349 | 99.3 | +0.0 | 17.6 | 11.4 | 86.6 |
| zeni | foot off | healthy | 1508 | 99.6 | +4.2 | 10.9 | 8.2 | 94.7 |
| zeni | foot off | hip OA after THA | 1224 | 99.8 | -1.9 | 14.2 | 9.6 | 90.8 |
| zeni | foot off | hip OA before THA | 1349 | 99.3 | +0.0 | 17.6 | 11.4 | 86.6 |
| oconnor | foot off | healthy | 1508 | 99.9 | -21.0 | 14.6 | 21.8 | 44.4 |
| oconnor | foot off | hip OA after THA | 1224 | 99.8 | -26.9 | 17.9 | 27.9 | 32.7 |
| oconnor | foot off | hip OA before THA | 1349 | 99.3 | -26.5 | 19.9 | 28.0 | 35.0 |
| velocity | foot strike | healthy | 1518 | 99.8 | +4.5 | 17.3 | 11.4 | 85.7 |
| velocity | foot strike | hip OA after THA | 1225 | 99.8 | +4.8 | 20.1 | 14.2 | 77.7 |
| velocity | foot strike | hip OA before THA | 1350 | 99.7 | +4.9 | 21.0 | 14.8 | 76.7 |
| zeni | foot strike | healthy | 1518 | 99.9 | -42.8 | 18.1 | 44.6 | 2.3 |
| zeni | foot strike | hip OA after THA | 1225 | 99.8 | -42.0 | 21.4 | 43.7 | 7.0 |
| zeni | foot strike | hip OA before THA | 1350 | 99.9 | -42.7 | 23.0 | 44.5 | 9.3 |
| oconnor | foot strike | healthy | 1518 | 78.9 | +12.2 | 16.2 | 13.8 | 80.1 |
| oconnor | foot strike | hip OA after THA | 1225 | 72.7 | +5.8 | 16.3 | 12.5 | 81.7 |
| oconnor | foot strike | hip OA before THA | 1350 | 78.7 | +2.7 | 17.7 | 12.3 | 84.2 |

**Findings.** With the force plate as reference, the default method timed
foot strike with +4.5 to +4.9 ms bias in all three groups (MAE 11–15 ms) and
foot off with -1.9 to +4.2 ms (MAE 8–11 ms); Zeni foot strike was 42–43 ms
early. The algorithmic events stored in the files lie about 26 ms before the
plate contact (the default method is +31 ms against them, but +5 ms against
the plates), which is why they were not used as the reference.

Two defects found on these data were fixed: events without a time (NaN) in
C3D files are dropped, and the default method no longer fails on a trial in
which no foot strike can be refined.

## Gait events: real and virtual reality walking, GaitRec-VR (2024)

Simonlehner M, Dumphart B, Horsak B (2024). GaitRec-VR: 3D gait analysis for
walking overground with and without a head-mounted display in virtual
reality. *Scientific Data* 11:1099. <https://doi.org/10.1038/s41597-024-03939-0>.
Data: PHAIDRA <https://doi.org/10.60522/o:5587> (CC BY 4.0).

821 trials of 20 healthy adults walking in the real laboratory and in virtual
reality (Vicon, 150 Hz). The events in the files were set on the force plates
and checked and corrected by two experts, which makes this the strongest
reference available. Nothing was tuned on these data.

```sh
Rscript validation/gaitrecvr2024.R
```

| Method | Event | Condition | n | Detected % | Bias ms | SD ms | MAE ms |
|---|---|---|---|---|---|---|---|
| velocity | foot off | 1273 | 100.0 | 5.8 | 5.1 | 6.4 | 99.2 |
| velocity | foot off | 4035 | 99.9 | 6.0 | 6.2 | 6.9 | 97.5 |
| velocity | foot strike | 1287 | 99.8 | -1.4 | 8.7 | 6.7 | 97.0 |
| velocity | foot strike | 4046 | 99.5 | -0.5 | 9.7 | 7.6 | 95.9 |
| zeni | foot off | 1273 | 100.0 | 5.8 | 5.1 | 6.4 | 99.2 |
| zeni | foot off | 4035 | 99.9 | 6.0 | 6.2 | 6.9 | 97.5 |
| zeni | foot strike | 1287 | 99.8 | -44.4 | 9.8 | 44.4 | 0.2 |
| zeni | foot strike | 4046 | 99.5 | -45.7 | 11.3 | 45.7 | 0.8 |
| oconnor | foot off | 1273 | 100.0 | -8.0 | 7.4 | 9.0 | 93.8 |
| oconnor | foot off | 4035 | 100.0 | -5.0 | 9.7 | 8.3 | 93.0 |
| oconnor | foot strike | 1287 | 93.7 | 3.3 | 7.7 | 6.7 | 97.8 |
| oconnor | foot strike | 4046 | 90.3 | 2.3 | 8.5 | 7.0 | 97.7 |

**Findings.** The default method found foot strike with -1.4 to -0.5 ms bias
(SD 9–10 ms, 96–97 % within 20 ms) and foot off with +6 ms (SD 5–6 ms), in the
real and in the virtual environment alike.

## Gait events on ramps: Vielemeyer et al. (2026)

Vielemeyer J, et al. (2026). A full-body motion capture gait dataset of healthy
young adults walking ramps up and down. *Scientific Data* 13:18.
<https://doi.org/10.1038/s41597-025-06535-y> (CC BY 4.0).

742 trials of 13 young adults on level ground and on ramps of 7.5 and 10
degrees up and down (Vicon, 200 Hz); data figshare
<https://doi.org/10.6084/m9.figshare.29300888>. Reference: the events in the
files, set from force plates and checked on video. Nothing was tuned on these data.

```sh
Rscript validation/vielemeyer2026.R
```

| Method | Event | Surface | n | Detected % | Bias ms | SD ms | MAE ms |
|---|---|---|---|---|---|---|---|
| velocity | foot off | 456 | 100.0 | -6.2 | 9.1 | 7.6 | 90.1 |
| velocity | foot off | 912 | 100.0 | -18.7 | 8.4 | 18.8 | 56.9 |
| velocity | foot off | 897 | 100.0 | -8.5 | 8.9 | 9.9 | 91.2 |
| velocity | foot strike | 427 | 97.7 | 18.6 | 9.5 | 18.8 | 59.0 |
| velocity | foot strike | 830 | 97.2 | 38.4 | 10.0 | 38.4 | 3.7 |
| velocity | foot strike | 852 | 98.2 | 9.8 | 12.2 | 12.2 | 80.9 |
| zeni | foot off | 456 | 100.0 | -6.2 | 9.1 | 7.6 | 90.1 |
| zeni | foot off | 912 | 100.0 | -18.7 | 8.4 | 18.8 | 56.9 |
| zeni | foot off | 897 | 100.0 | -8.5 | 8.9 | 9.9 | 91.2 |
| zeni | foot strike | 427 | 97.7 | -32.5 | 9.7 | 32.6 | 9.6 |
| zeni | foot strike | 830 | 97.2 | -34.1 | 10.4 | 34.1 | 8.9 |
| zeni | foot strike | 852 | 98.2 | -33.1 | 13.6 | 33.5 | 15.1 |
| oconnor | foot off | 456 | 100.0 | -23.3 | 10.4 | 23.3 | 39.9 |
| oconnor | foot off | 912 | 96.9 | -46.1 | 11.1 | 46.1 | 0.7 |
| oconnor | foot off | 897 | 100.0 | -4.3 | 14.5 | 11.4 | 85.1 |
| oconnor | foot strike | 427 | 85.7 | 22.1 | 9.4 | 22.2 | 40.7 |
| oconnor | foot strike | 830 | 52.0 | 10.8 | 9.8 | 11.6 | 81.5 |
| oconnor | foot strike | 852 | 10.2 | 16.6 | 27.5 | 23.1 | 56.3 |

**Findings.** On level ground foot strike was +19 ms late (as against force
plates elsewhere), walking up a ramp +10 ms, walking down +38 ms: the foot
lands flatter downhill and the heel comes to rest later. For downhill walking
the forceplate events or a slope-specific offset are the better choice.

## Gait events with a prosthesis: Samala et al. (2024)

Samala M, et al. (2024). Optical camera and IMU derived kinematics of
transtibial prosthesis wearers. figshare <https://doi.org/10.6084/m9.figshare.25698006>
(CC BY 4.0).

85 trials of 26 of the 30 participants (those with clean plate contacts),
200 Hz, two force plates; reference: force plate
contacts from `gait_events_forceplate()`.

```sh
Rscript validation/samala2024.R
```

| Method | Event | Limb | n | Detected % | Bias ms | SD ms | MAE ms |
|---|---|---|---|---|---|---|---|
| velocity | foot off | 72 | 100.0 | -1.5 | 12.5 | 9.2 | 90.3 |
| velocity | foot off | 69 | 98.6 | 12.6 | 11.2 | 14.4 | 67.6 |
| velocity | foot strike | 72 | 100.0 | 24.4 | 13.7 | 25.1 | 41.7 |
| velocity | foot strike | 69 | 97.1 | 18.7 | 14.6 | 19.4 | 61.2 |
| zeni | foot off | 72 | 100.0 | -1.5 | 12.5 | 9.2 | 90.3 |
| zeni | foot off | 69 | 98.6 | 12.6 | 11.2 | 14.4 | 67.6 |
| zeni | foot strike | 72 | 100.0 | -21.0 | 13.3 | 21.3 | 47.2 |
| zeni | foot strike | 69 | 97.1 | -25.9 | 16.8 | 28.2 | 20.9 |
| oconnor | foot off | 72 | 100.0 | -16.3 | 13.3 | 18.6 | 59.7 |
| oconnor | foot off | 69 | 98.6 | 0.2 | 13.6 | 11.2 | 89.7 |
| oconnor | foot strike | 72 | 90.3 | 28.9 | 11.6 | 28.9 | 18.5 |
| oconnor | foot strike | 69 | 72.5 | 14.3 | 16.5 | 18.8 | 58.0 |

**Findings.** Foot strike +24 ms on the intact and +19 ms on the prosthetic
side, foot off -2 and +13 ms. The prosthetic foot is found as reliably as the
intact one (detection 98–100 %); the method of O'Connor et al. misses many
prosthetic foot strikes.

## Force plates and events: Fukuchi et al. (2018)

Fukuchi CA, Fukuchi RK, Duarte M (2018). A public dataset of overground and
treadmill walking kinematics and kinetics in healthy individuals. *PeerJ*
6:e4640. <https://doi.org/10.7717/peerj.4640>. Data: figshare 5722711
(CC BY 4.0).

51 young and older adults in the release (42 in the paper), overground at
three speeds over two Kistler plates (C3D type 3) and on an instrumented
dual-belt treadmill at eight speeds (type 4 with calibration matrix), 150 Hz.

```sh
Rscript validation/fukuchi2018.R
```

**Force plates against Visual3D.** The authors exported force and centre of
pressure computed by 'Visual3D' from the same files (`*grf.txt`). Absolute
differences per sample, where the vertical force exceeds 50 N:

| Setting | Plate type | Trials | Samples | Force median N | Force P95 N | CoP median mm | CoP P95 mm |
|---|---|---|---|---|---|---|---|
| overground | 3 | 1641 | 581537 | 1.6 | 4.4 | 0.7 | 4.1 |
| treadmill | 4 | 328 | 3293433 | 0.0 | 607.6 | 0.0 | 0.0 |

The treadmill comparison uses `zero = "none"` because 'Visual3D' did not
zero the belts; the 95th percentile of the force reflects four participants
(39 to 42) whose export reports twice the body weight, while gaitR's force
averages to body weight.

**Events.** 1,772 of 50,773 events in the files (3.5 %) are implausible
(foot strike and foot off of one side less than 25 % of a cycle apart), so
the main reference are the force plate contacts:

| Method | Event | Setting | n | Detected % | Bias ms | SD ms | MAE ms |
|---|---|---|---|---|---|---|---|
| velocity | foot off | 1881 | 99.6 | 18.4 | 10.1 | 18.5 | 66.8 |
| velocity | foot off | 14632 | 99.4 | 11.5 | 11.3 | 13.4 | 83.2 |
| velocity | foot strike | 1900 | 100.0 | 14.5 | 10.3 | 15.5 | 69.4 |
| velocity | foot strike | 14628 | 99.6 | 15.1 | 11.2 | 16.5 | 65.0 |
| zeni | foot off | 1881 | 99.6 | 18.4 | 10.1 | 18.5 | 66.8 |
| zeni | foot off | 14632 | 100.0 | 11.4 | 12.0 | 13.5 | 83.0 |
| zeni | foot strike | 1900 | 100.0 | -27.0 | 11.6 | 27.0 | 27.4 |
| zeni | foot strike | 14628 | 99.9 | -23.9 | 16.2 | 24.9 | 38.2 |
| oconnor | foot off | 1881 | 100.0 | 5.3 | 11.8 | 9.6 | 87.5 |
| oconnor | foot off | 14632 | 100.0 | 2.7 | 10.3 | 8.1 | 93.8 |
| oconnor | foot strike | 1900 | 98.3 | 16.8 | 8.9 | 17.2 | 64.8 |
| oconnor | foot strike | 14628 | 97.4 | 16.3 | 9.4 | 17.0 | 64.0 |

**Findings.** Forces and centres of pressure agree with 'Visual3D' within
measurement noise. Against the plates the default method is +15 ms late for
foot strike, overground and on the treadmill (with the belt movement added
back), against -24 to -27 ms for the method of Zeni et al.

## Treadmill walking: van der Zee et al. (2022)

van der Zee TJ, Mundinger EM, Kuo AD (2022). A biomechanics dataset of healthy
human walking at various speeds, step lengths and step widths. *Scientific
Data* 9:704. <https://doi.org/10.1038/s41597-022-01817-1> (CC0).

10 healthy adults, 60 s trials on an instrumented treadmill at set speeds of
0.7 to 2.0 m/s (120 Hz); reference: force plate contacts from `gait_events_forceplate()`.

```sh
Rscript validation/vanderzee2022.R
```

**Belt speed.** `gait_treadmill_to_overground()` estimates the belt speed
from the markers alone:

| Set speed m/s | Trials | Median estimate m/s | Median error % | Max abs error % |
|---|---|---|---|---|
| 0.7 |  26 | 0.703 | 0.4 | 1.2 |
| 0.9 |  26 | 0.904 | 0.4 | 1.2 |
| 1.1 |  28 | 1.107 | 0.7 | 1.5 |
| 1.25 | 133 | 1.26 | 0.8 | 1.6 |
| 1.4 |  28 | 1.413 | 0.9 | 1.9 |
| 1.6 |  27 | 1.614 | 0.9 | 1.7 |
| 1.8 |  27 | 1.823 | 1.3 | 2.5 |
| 2 |   9 | 2.031 | 1.5 | 2.3 |

**Events** (all speeds pooled):

| Method | Event | n | Detected % | Bias ms | SD ms | MAE ms | Within 20 ms % |
|---|---|---|---|---|---|---|---|
| velocity | foot strike | 28091 | 96.4 | 20.7 | 20.1 | 22.9 | 50.6 |
| velocity | foot off | 28101 | 96.2 | -12.6 | 16.6 | 15.4 | 73.2 |
| zeni | foot strike | 28091 | 96.4 | -24.8 | 21.2 | 26.3 | 41.0 |
| zeni | foot off | 28101 | 96.2 | -12.6 | 16.6 | 15.4 | 73.2 |
| oconnor | foot strike | 28091 | 50.7 | 7.4 | 25.6 | 18.9 | 64.2 |
| oconnor | foot off | 28101 | 97.1 | -27.7 | 18.1 | 29.0 | 26.9 |

**Findings.** The belt speed was estimated in 304 of 305 trials, slightly
high (median 0.4 to 1.5 %) and never more than 2.5 % off. With the belt movement added back, the default method
times foot strike +21 ms after the plate contact; the method of Zeni et al.
is -25 ms early.

## Reading OpenSim files: Gait120 (2025)

Gait120 (Koo et al. 2025), figshare <https://doi.org/10.6084/m9.figshare.27677016>
(CC BY 4.0): 120 healthy adults, OpenSim marker (TRC) and motion (MOT) files
of level walking, slopes, stairs and sit-to-stand. Checked on 20 subjects
(S011 to S020, S111 to S120; 2 of 12 archives).

```sh
Rscript validation/gait120_2025.R
```

| Format | Task | Files | Read | Median frames | Vertical axis | With foot strike |
|---|---|---|---|---|---|---|
| mot | level walking | 374 | 374 | 971.0 |  |  |
| trc | level walking | 187 | 187 | 103.0 | y | 187 |
| mot | sit to stand | 198 | 198 | 1146.0 |  |  |
| trc | sit to stand | 99 | 99 | 147.0 | y |  |
| mot | slope ascent | 191 | 191 | 127.0 |  |  |
| trc | slope ascent | 191 | 191 | 127.0 | y |  |
| mot | slope descent | 185 | 185 | 111.0 |  |  |
| trc | slope descent | 185 | 185 | 111.0 | y |  |
| mot | stair ascent | 200 | 200 | 134.0 |  |  |
| trc | stair ascent | 200 | 200 | 134.0 | y |  |
| mot | stair descent | 199 | 199 | 126.0 |  |  |
| trc | stair descent | 199 | 199 | 126.0 | y |  |
| mot | stand to sit | 196 | 196 | 1553.5 |  |  |
| trc | stand to sit | 98 | 98 | 194.0 | y |  |
| trc | static | 19 | 19 | 361.0 | y |  |

**Findings.** All 2,722 files were read; the vertical axis was recognised in
every TRC file and foot strikes were found in all 187 level walking trials.

## Robustness: all files of all datasets

`stress.R` runs every step of the chain (reading, validation, gap filling,
filtering, passes, all event methods, force plates, cycles, spatiotemporal
parameters, normalisation, skeleton and butterfly plots) on every file and
records errors, warnings and implausible results.

```sh
Rscript validation/stress.R
```

On 7,214 files, 9 still gave an error, all of them static calibration trials
of Bertaux et al. without a complete marker set, where the skeleton and
butterfly plots stop with an explicit message ("No complete segments at the
requested time", "No marker or keypoint positions to draw"). Median times
per file: reading 0.28 s, events 0.02 s, skeleton plot 0.75 s.


## Markerless vs Vicon: Kuopio gait dataset (2024), not usable for events

Lavikainen J, et al. (2024). *Data in Brief* 56:110841.
<https://doi.org/10.1016/j.dib.2024.110841>. Data:
<https://doi.org/10.5281/zenodo.10559504> (CC BY 4.0).

Part 1 (subjects 01–17, 1,064 walking trials) was examined. The OpenPose
keypoints (BODY_25) are read by `gait_read_keypoints()` without problems, but
each sagittal video holds only about 100–130 frames around the stance on the
middle force plate. The video frame rate and its synchronisation with Vicon
are not documented in the data record. Fitting both heel trajectories of the
video to the Vicon heel markers over frame rate and offset gave inconsistent
results across trials (best fits near 240 fps, R² up to 0.97, but others
between 30 and 120 fps with R² below 0.6). At 240 fps a video covers about
0.4 s, less than one stance phase, so the video can neither time foot
strike and foot off nor give spatiotemporal parameters. The comparison was
therefore not carried out; the marker and force-plate data of this dataset
(Vicon Nexus 2.14, cluster marker set) remain usable for other checks.
