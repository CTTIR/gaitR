# Validation

Scripts in this folder check gaitR against open reference datasets. The data
are downloaded on demand into `validation/data/` and results are written to
`validation/output/`; neither is part of the repository or the package.

```sh
Rscript validation/schreiber2019.R
```

## Gait events: Schreiber and Moissenet (2019)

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
trials: 1143  subjects: 50 
| velocity | foot off | all | 1473 | 97.5 | -23.4 | 24.2 | 24.9 | 54.9 | 1 |
| velocity | foot off | C1 | 315 | 88.3 | -55.9 | 26.1 | 56.1 | 6.8 | 1 |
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
| velocity | foot strike | all | 982 | 97.8 | -4.7 | 22.6 | 16.3 | 70.1 | 1 |
| velocity | foot strike | C1 | 210 | 89.5 | -23.5 | 32.7 | 30.6 | 39.4 | 1 |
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
| velocity | foot off | healthy | 2403 | 98.5 | +0.3 | 15.3 | 11.0 | 85.5 | 19 |
| velocity | foot off | stroke | 1117 | 89.3 | -17.9 | 29.3 | 27.2 | 45.0 | 11 |
| zeni | foot off | healthy | 2403 | 98.5 | +0.3 | 15.3 | 11.0 | 85.5 | 20 |
| zeni | foot off | stroke | 1117 | 89.5 | -17.9 | 29.3 | 27.2 | 45.0 | 42 |
| oconnor | foot off | healthy | 2403 | 99.2 | -12.2 | 16.9 | 17.2 | 63.3 | 759 |
| oconnor | foot off | stroke | 1117 | 89.7 | -27.7 | 31.3 | 33.3 | 35.8 | 138 |
| velocity | foot strike | healthy | 2422 | 97.6 | -0.4 | 19.9 | 13.3 | 80.4 | 19 |
| velocity | foot strike | stroke | 1111 | 91.8 | +0.9 | 38.7 | 27.4 | 52.5 | 11 |
| zeni | foot strike | healthy | 2422 | 97.5 | -45.4 | 19.9 | 46.2 | 5.8 | 20 |
| zeni | foot strike | stroke | 1111 | 87.5 | -51.9 | 38.5 | 54.7 | 15.1 | 42 |
| oconnor | foot strike | healthy | 2422 | 95.4 | +0.4 | 18.9 | 12.8 | 81.8 | 759 |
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
