# Insole-GAITRite release-1 fixture

Unmodified files `L.csv`, `R.csv`, `gaitrite_test.csv` and `sync_auto.json`
from **P1/NP/1** in *An Open Insole-Based Plantar Pressure Dataset at Varying
Cadences Compared Against GAITRite*, version 1 (2026):
https://doi.org/10.5281/zenodo.19662017.

Creators: C. Cosmin Dobrescu, Iván González Díaz, David Carneros Prado,
Jesús Fontecha Diezma, Marcos Redondo Madruga, Chris Nugent and Shuai Zhang.
License: **CC BY 4.0**, https://creativecommons.org/licenses/by/4.0/.
The dataset record explicitly provides this license. No changes were made to
these four files. The directory was renamed for this fixture; video and
condition-level summaries are not included.

Source archive: `insole-gaitrite-dataset.zip`, 1,686,755,134 bytes,
published MD5 `33063fb8b638c87085a157c44fc6eb1c`.
Files were retrieved on 10 December 2026 using HTTP byte ranges and verified
against their ZIP-member CRC32 values. The full archive was not downloaded,
so its complete MD5 was not recomputed. Source:
https://zenodo.org/api/records/19662017/files/insole-gaitrite-dataset.zip/content.

SHA-256 of fixture files:

| File | SHA-256 |
|---|---|
| L.csv | 9b97000f31a9b34781d59066fda83c81fec71b21984e9ec873e6ef4a9964c1e3 |
| R.csv | 290c83f57bbb89cd26b43af9ec44afadbbe11e6eacdb4aad211493f3f25b8289 |
| gaitrite_test.csv | fd43a11e43c592a4558771a8a00be0d41c9fe0d09283165f99bdd5ef833ace4c |
| sync_auto.json | bd00e5d8616d49bc4b777b72204c73c19d0184e10b68046c6ed2c60e2013df96 |

Both insole files contain 249 rows and 41 channels. The release gives a
nominal insole rate of 64 Hz, but these CSVs contain no sample timestamps or
sensor calibration. Values remain raw; they are not forces, pressures or
laboratory COP positions in a verified physical unit.

The GAITRite table contains six contacts on its original clock. Foot code 0
is left and 1 is right, independently checked in the accompanying GaitScope
software, `src/core/data_manager.py` (`accum[0]` writes left footprints,
`accum[1]` writes right), at commit
`9b4a08c92808d53e316e7dfedbe2a337f190a9c7`:
https://github.com/MarcosRM02/GaitScope/blob/9b4a08c92808d53e316e7dfedbe2a337f190a9c7/src/core/data_manager.py.

The auxiliary synchronization JSON contains different offsets for the feet.
Its complete clock-transform semantics are not documented by this release;
the reader preserves it without applying it. These files test format handling,
side mapping, counts and preservation of source values. They provide no
wearable-versus-walkway agreement estimate or clinical validation.
