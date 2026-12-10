# Open human gait datasets for validating gaitR

Compiled 10 December 2026. Every entry was checked against its repository record (figshare/Zenodo/DataCite API, SimTK, Mendeley, PhysioNet, UCI, Borealis or the institutional archive) and, where available, the full text of the data descriptor (PMC). Anything that could not be confirmed is marked **unverified**. No data were downloaded for this catalogue. Sizes come from the repository metadata.

**Used by the validation scripts (downloaded 2026-12-10, LFS `Gait_Biomechanics/EXT_*`):**
Schreiber 2019, Van Criekinge 2023, Viglialoro 2025, Bertaux 2022, Kuopio
2024 (first batch); van der Zee 2022, Fukuchi 2018, Vielemeyer 2026, Samala
2024, GaitRec-VR 2024 and a 20-subject subset of Gait120 2025 (second batch).
Results in `validation/README.md`.

**Legend**
- **Suitability** means usefulness for gaitR validation:
  - **High:** C3D/TRC with reference events (force plate or manually checked), plus spatiotemporal parameters or kinematic curves.
  - **Medium:** usable but events are algorithmic or missing, data are processed only, or the scope is narrow.
  - **Low:** wrong modality, restrictive licence, or impractical.
- **Redistribution (CRAN):**
  - **Yes** = CC0, CC BY, ODC-By, Apache-2.0 or an explicit "may be redistributed" statement. A small subset can be shipped with attribution. Under CC BY/ODC-By, record the data licence and the citation in `inst/COPYRIGHTS` or `LICENSE.note` and in the dataset documentation.
  - **No** = NC, ND, research-only, all rights reserved, or no licence stated. CRAN does not accept NC/ND data, and ND forbids subsetting.
- **FP** = force plate.

---

## (a) Summary table (sorted by suitability, then by relevance to gaitR)

| # | Dataset | Population (n) | System / formats | Reference events | Licence | Size | Suit. | Redistrib. |
|---|---|---|---|---|---|---|---|---|
| 1 | Van Criekinge 2023 (Sci Data) | 138 able-bodied, 21–86 y + 50 stroke | **Vicon** PiG, AMTI FP, EMG; C3D + MAT | FP (10 N) + heel/ankle markers in Nexus, all visually checked | CC0 (figshare) | C3D 463 MB + 316 MB; MAT about 6 GB | High | Yes |
| 2 | Schreiber & Moissenet 2019 (Sci Data) *in use* | 50 healthy adults, 5 speeds | Qualisys 52 markers, AMTI FP, EMG; C3D | Manual (5 N FP threshold or markers), one operator | CC BY 4.0 | 383 MB | High | Yes |
| 3 | Bertaux 2022 (Sci Data) | 80 asymptomatic + hip-OA patients before and 6 months after THA | **Vicon** MX-T40, CGM/PiG, AMTI FP; C3D + video (avi) + weka | Kinematic algorithm (AP velocity of heel/toe), FP present | CC BY 4.0 | 0.8–4.7 GB per part | High | Yes |
| 4 | Viglialoro 2025 (Sci Data), Nordic walking in PD | PD, pre/post (192 trials) | **Vicon** Vero, AMTI FP, EMG; C3D, CSV, TRC, MOT | Nexus automatic, then **manually refined** and video-checked | CC BY 4.0 | 1.6 GB | High | Yes |
| 5 | Vielemeyer 2026 (Sci Data), ramp walking | 13 healthy young adults; 0°, 7.5°, 10° | **Vicon** PiG full body, 3 AMTI FP, 2 Vue videos; C3D + TXT | FP 20 N + markers, **video double-checked** | CC BY 4.0 | 1.3 GB | High | Yes |
| 6 | GaitRec-VR 2024 (Sci Data) | 20 healthy; overground with/without VR headset | **Vicon** 150 Hz, Cleveland + PiG upper, Kistler FP; C3D + CSV | IntellEvent (DL) then **manually corrected** by 2 experts | CC BY 4.0 | 2.2 GB | High | Yes |
| 7 | Kuopio gait dataset 2024 (Data in Brief) | 51 healthy, about 60 trials each | **Vicon** Nexus, 42 markers, FP + 7 Xsens IMUs + **sagittal video, OpenPose keypoints** | FP available (events not stated as provided: **unverified**) | CC BY 4.0 | 23.3 GB | High | Yes |
| 8 | OpenCap LabValidation (Uhlrich 2023, PLOS CB) | 10 healthy; walking, squats, STS, DJ | Motion Analysis 8-cam + FP + EMG + **5 synchronised smartphone/RGB videos**; OpenSim TRC/MOT | FP | "Apache 2.0 Use Agreement" (SimTK); © Stanford | 2.9 GB without video, 19 GB with | High | Probably yes (Apache-2.0); confirm |
| 9 | Hood 2020 (Sci Data), transfemoral amputees | 18 TF amputees, 5 treadmill speeds | **Vicon** 10-cam, 61 markers, Bertec instrumented treadmill; C3D + MAT | Detected in Nexus, FP-based treadmill | CC BY 4.0 | 13 GB | High | Yes |
| 10 | Shida 2023 (Front Neurosci), PD ON/OFF | 26 PD | Motion Analysis Raptor-4, full body, 5 FP; C3D + ASCII | Kinematic (Zeni heel velocity) | CC BY 4.0 | 1.5 GB | High | Yes |
| 11 | Fukuchi 2018 (PeerJ), WBDS | 42 (24 young + 18 older); overground and treadmill | Motion Analysis Raptor-4, AMTI/Kistler FP; C3D (+ "C3D with gait events"), ASCII | Events in C3D; method **unverified** | CC BY 4.0 | 2.2 GB | High | Yes |
| 12 | Lencioni 2019 (Sci Data) | 50 healthy, 6–72 y; walking, toe/heel, stairs | **BTS** SMART (LAMB protocol), Kistler FP, EMG; per-subject MAT/C3D (**unverified**) | FP-based (**unverified**) | Paper: CC BY 4.0; figshare items: **CC0** | 257 MB (all subjects) | High | Yes |
| 13 | Krumm 2026 (Sci Data), prolonged treadmill | Healthy adults (n **unverified**) | **Vicon** Vantage 250 Hz on Motek treadmill FP + **pressure insoles** + IMUs; C3D/MAT | **Two event lists: Vicon/FP vs insole** | CC BY 4.0 (OSF) | **unverified** | High | Yes |
| 14 | Guo 2026 (Sci Data), dual-system | 21 healthy men; slow/fast walking, running, fitness tasks | OptiTrack 120 Hz (PiG-like) + **2 smartphones 30 Hz, YOLOv8 2D keypoints**; TRC + CSV | Not stated (**unverified**) | Data CC BY 4.0 (Zenodo); article CC BY-NC-ND | 1.1 GB | High (markerless) | Yes |
| 15 | Camargo 2021 (J Biomech) | 22 healthy; level, ramps, stairs, transitions | Vicon (modified PiG), FP, IMU, EMG, goniometers; C3D/MAT | Gait-cycle segmentation (**unverified**) | CC BY 4.0 (Mendeley, 3 parts) | about 1 GB per subject | Medium-high | Yes |
| 16 | Reznick 2021 (Sci Data) | 10 healthy; continuously varying speed/incline, transitions | **Vicon** + Bertec treadmill; MAT | Heel strikes from treadmill FP (Vicon software) | CC BY 4.0 | **unverified** | Medium-high | Yes |
| 17 | Scherpereel 2023 (Sci Data) | 12 healthy; 31 cyclic and non-cyclic tasks | **Vicon** 200 Hz, mod. Helen Hayes, FP, IMU, EMG; raw C3D + processed | FP 20 N steps | CC BY 4.0 (SMARTech) | **unverified** | Medium-high | Yes |
| 18 | Moore 2015 (PeerJ) | 15 healthy, perturbed treadmill | Motion Analysis 10-cam, full-body markers, treadmill FP; TXT/CSV (D-Flow) | Algorithmic (GaitAnalysisToolKit) | CC0 | 2.4 GB | Medium | Yes |
| 19 | Fukuchi 2017 (PeerJ), RBDS running | 28 runners, 2.5/3.5/4.5 m/s | Motion Analysis + Bertec treadmill; C3D + TXT | FP 20 N threshold | CC BY 4.0 | 0.8 GB | Medium (running) | Yes |
| 20 | Horst 2019 (Sci Rep) | 57 healthy | Qualisys 62 markers, 250 Hz, Kistler FP; MAT/CSV (**unverified**) | One stride per trial, FP 10 N | CC BY 4.0 (Mendeley) | **unverified** | Medium | Yes |
| 21 | Grouvel 2023 (Sci Data) | 10 asymptomatic adults | Qualisys 69 markers (CGM1.0 + PiG upper), 8 GaitUp IMUs, insoles, FP; C3D + CSV | Zeni algorithm (FP not used) | Yareta; licence **unverified** (article CC BY) | **unverified** | Medium | Unclear |
| 22 | Santos 2022 (Sci Data) | 25 participants (**unverified**), cross-session | Qualisys 18 cams, 42 markers (IORGait) + IMU + smartphone; C3D + MAT | Not stated | CC BY 4.0 | 1.5 GB | Medium | Yes |
| 23 | Yang 2026 (Sci Data), children/adolescents | 43 aged 13–18; multi-task incl. **simulated abnormal gait** | Nokov 90 Hz; 4604 C3D + .force | Not stated | Data CC BY 4.0 (Zenodo); article CC BY-NC-ND | 3.1 GB | Medium | Yes |
| 24 | Senden 2023 (Data in Brief), TD children | 55 TD children (24 boys, 31 girls); treadmill at 3 speeds (VR) | Vicon 12-cam, HBM2 lower limb, GRAIL; **processed only** (C3D on request) | n/a | OSF licence **unverified** (article CC BY) | **unverified** | Medium (normative curves) | Unclear |
| 25 | Penedo 2024 (Front Aging Neurosci) | 63 PD + 63 matched controls (≥ 50 y) | **GAITRite** 100 Hz + Vicon 10-cam (foot markers); processed spatiotemporal CSV | n/a (step-level parameters) | Repository licence **unverified** (article CC BY) | small | Medium (spatiotemporal reference) | Unclear |
| 26 | Kidziński 2020 (Nat Commun), Gillette CP | 1,026+ CP patients, about 1,800–2,200 videos | **OpenPose keypoints** from clinic video + Vicon-derived labels (speed, cadence, GDI, knee flexion) | Labels only, no events | CC BY-NC (SimTK; DataCite: CC BY-NC 4.0, README: CC BY-NC 2.0) | 3.2 GB | Medium (markerless clinical) | **No** (NC) |
| 27 | BioCV 2024 (Sci Data) | 15 healthy; walk, run, jump, hop | **Qualisys** 15-cam 200 Hz + **9 × 200 fps synced HD video** + 4 Kistler FP; C3D + H.265 | Visual3D automatic_gait_events (FP) | **All rights reserved**; accept terms before download | about 225 GB | Medium (licence) | **No** |
| 28 | GPJATK 2019 (MTAP) | 32 adults, 166 sequences | **Vicon** 10 MX-T40, 100 Hz + 4 synced 25 fps videos | Not provided | CC BY-NC-ND 4.0 + release agreement, scientific use only | 6.1 GB | Medium (licence) | **No** |
| 29 | Mobilise-D TVS (Mazzà 2021 / Küderle 2024) | 108 (HA, PD, MS, COPD, CHF, proximal femur fracture) | Lower-back IMU; reference = **marker-based mocap (lab) + INDIP** (IMU, distance sensors, pressure insoles) | Reference ICs/strides from INDIP/mocap | **CC BY-NC-ND 4.0** | 52 GB | Medium (IMU) | **No** |
| 30 | GaitRec 2020 (Sci Data) | 2,084 patients (hip/knee/ankle/calcaneus impairments) + 211 controls | FP only (GRF, COP); CSV | Stance via GRF threshold | CC0 | **unverified** | Medium (FP stance) | Yes |
| 31 | Gutenberg Gait DB 2021 (Sci Data) | 350 healthy, 11–64 y | FP only (Kistler), 2 steps; CSV | Stance via 25 N threshold | CC0 | **unverified** | Low-medium | Yes |
| 32 | AddBiomechanics v1.0 (Werling 2024, ECCV) | 273 subjects, more than 70 h, many source labs | Processed OpenSim kinematics/dynamics (B3D, **unverified**) | Contact/FP-derived (**unverified**) | Core: **CC BY 4.0** | very large (about 4 h at 50 Mbit/s) | Low-medium | Yes |
| 33 | CMU Graphics Lab MoCap | about 100+ subjects (**unverified**), many walking trials | **Vicon** 12 MX-40, 120 Hz, 41 markers; C3D, ASF/AMC, some video | None | "may be copied, modified, or redistributed without permission" | over 4 GB C3D | Low-medium | Yes |
| 34 | GaitVibe 2026 (Sci Data) | 42 typically developing adults | **Vicon** PiG lower body + 16-sensor insoles + geophones | **Manual FS/FO labels** | CC BY 4.0 (Zenodo) | **unverified** | Medium | Yes |
| 35 | Hossain 2026 (Sci Data) | 10 adults incl. turning | Vicon Vero 100 Hz + IMUs + shank egocentric video | Not provided (heel strikes used for sync only) | CC BY 4.0 (Figshare+) | **153 GB** | Low | Yes |
| 36 | MoVi 2021 (PLOS ONE) | 90 actors (**unverified**), 20+ actions incl. walking | Qualisys 15-cam + synced video + Xsens IMUs; processed (AMASS/MAT); raw C3D on request | None | Non-commercial research licence (Borealis) | large | Low | **No** |
| 37 | Ruth et al. 2024 (Zenodo), FSHD/DM | 129 (28 FSHD, 58 DM, 43 typical) | **OpenCap only** (no marker reference) | None | CC BY 4.0 | 1.8 GB | Low-medium (markerless clinical) | Yes |
| 38 | PhysioNet gaitpdb (Hausdorff et al.) | 93 PD + 73 controls | 8 + 8 force sensors under feet, 100 Hz; TXT | Derivable from force signals | ODC-By 1.0 | 288 MB | Medium (pressure events) | Yes |
| 39 | WearGait-PD 2026 (Sci Data) | 100 PD + 85 controls | Xsens IMUs + sensorised insoles + **pressure walkway reference** | Walkway + annotated clinical events | Synapse; licence **unverified** (account required) | **unverified** | Medium | Unclear |
| 40 | StepUP-P150 2025 (Sci Data) | 150 adults (**unverified**), footwear × speed | High-res pressure walkway 100 Hz + 7 RGB cameras | Footstep segmentation (video-checked) | CC BY 4.0 (FRDR) | **unverified** | Low-medium | Yes |
| 41 | Insoles vs GAITRite (Dobrescu et al. 2026, Zenodo) | **unverified** | Plantar-pressure insoles + GAITRite reference, varying cadence | GAITRite | CC BY 4.0 | 1.7 GB | Medium | Yes |
| 42 | Insoles + OptiTrack (Chinarro et al. 2026, Zenodo) | **unverified** | Insole pressure + IMU + OptiTrack | **unverified** | CC BY 4.0 | 88 MB | Low-medium | Yes |
| 43 | Toronto Older Adults Gait Archive 2022 (Sci Data) | 14 older adults (mean 86.7 y) | 2D video (pose estimation) + 7 Xsens IMUs | Gait variables from both systems | CC BY 4.0 | **unverified** | Medium (markerless vs IMU, elderly) | Yes |
| 44 | VIDIMU 2023 (Sci Data) | 54 video subjects (16 with IMUs); 13 activities incl. walking | Webcam video (BodyTrack) + 5 custom IMUs | None | CC BY 4.0 | 42 GB | Low | Yes |
| 45 | Luo 2020 (Sci Data) | 30 healthy; irregular/uneven surfaces | 6 Xsens IMUs, 100 Hz; TXT | None | CC BY 4.0 | **unverified** | Low | Yes |
| 46 | Daphnet FoG (Bächlin/Roggen 2010) | 10 PD (**unverified**) | 3 accelerometers (shank, thigh, trunk) | FoG annotations only | CC BY 4.0 (UCI) | 21 MB (zip) | Low | Yes |
| 47 | HuGaDB (Chereshnev 2017) | 18 healthy young adults | 6 IMUs + 2 EMG; activity labels | None | **No licence stated** | small | Low | **No** |
| 48 | PhysioNet multimodal gait dataset 2026 | 59 healthy adults, treadmill 3 speeds | EEG, EMG, 17 Xsens IMUs (60 Hz), Bertec FP | Derivable from FP | CC BY 4.0 | 6.5 GB | Low-medium | Yes |
| 49 | ENABL3S (Hu 2018, Front Robot AI) | 10 able-bodied (**unverified**) | IMU, EMG, goniometers; locomotion modes | Gait-phase labels (**unverified**) | CC BY 4.0 | 6.5 GB | Low | Yes |
| 50 | Human3.6M | 11 subjects incl. "Walking", "WalkDog", "WalkTogether" | 4 × 50 Hz video + mocap | None | Academic use only, no transfer | large | Low | **No** |
| 51 | TotalCapture (Trumble 2017) | 5 subjects; walking is 1 of 4 sequences | 8 HD video 60 Hz + Vicon + IMU | None | Research only, registration, no redistribution | large | Low | **No** |
| 52 | KIT Whole-Body Human Motion DB (Mandery 2016) | many subjects, includes walking | **Vicon** C3D 100 Hz + anonymised video, MMM | None | Free account required; **licence not stated** | per motion | Low | **No** (unclear) |
| 53 | CARE-PD 2025 (NeurIPS D&B) | PD; 9 studies, 8 centres | Unified **SMPL meshes** from video and mocap; UPDRS-gait labels | None | Non-commercial research only | **unverified** | Low (no markers) | **No** |
| 54 | CP gait parameters (Zenodo 12793487, 2024) | 10 CP + 12 TD children | Spreadsheet of gait parameters | n/a | CC BY 4.0 | 134 kB | Low | Yes |

---

## (b) Detailed entries

### B1. Marker-based, healthy or normative

**1. Schreiber C, Moissenet F (2019). A multimodal dataset of human gait at different walking speeds established on injury-free adult participants. *Sci Data* 6:111. doi:10.1038/s41597-019-0124-4**
- Data: figshare doi:10.6084/m9.figshare.7734767 (v8). Licence **CC BY 4.0** (DataCite; the figshare API returns a null licence field).
- 50 injury-free adults, 5 speeds (0–0.4, 0.4–0.8, 0.8–1.2 m/s, spontaneous, fast), 1,145 trials.
- Qualisys Oqus4 ×10, 100 Hz, 52 full-body markers; 2 AMTI OR6-5 FP at 1500 Hz; wireless EMG.
- C3D only (BTK-written). Events (`Right_Foot_Strike1/2`, `Right_Foot_Off` and so on) were **manually detected by one operator** from FP (5 N) or marker trajectories.
- 383 MB. Suitability **high** (already in use). Redistribution: yes.

**2. Fukuchi CA, Fukuchi RK, Duarte M (2018). A public dataset of overground and treadmill walking kinematics and kinetics in healthy individuals. *PeerJ* 6:e4640. doi:10.7717/peerj.4640**
- Data: figshare doi:10.6084/m9.figshare.5722711 (v6, updated 2026-09). **CC BY 4.0**.
- Healthy young and older adults: the paper describes 42; the current release (`WBDSinfo.csv`) lists 51 (27 young, 24 older). Overground at 3 speeds, treadmill at 8 speeds.
- Motion Analysis Raptor-4 ×12, 150 Hz; 5 FP (AMTI Optima, Kistler) at 300 Hz.
- Files: `WBDSc3d.zip`, `WBDSc3dWithGaitEvents.zip`, `WBDSascii.zip`, Visual3D pipeline and model, `WBDSinfo.csv`. 2.2 GB.
- Gait events are shipped inside C3D (`LHS`, `RTO`, `LON`, `LOFF` without context). **Checked by gaitR (2026-12-10):** 1,772 of 50,773 heel strike and toe off events (3.5 %) imply a swing or stance shorter than 250 ms and cannot be right; the 'Visual3D' ground reaction forces in `WBDSascii.zip` are twice body weight on the treadmill for subjects 39 to 42. Overground plates are Kistler (C3D type 3), the treadmill belts type 4 with calibration matrix. See `validation/README.md`.
- Suitability **high**: young vs older, treadmill vs overground. Redistribution: yes.

**3. Fukuchi RK, Fukuchi CA, Duarte M (2017). A public dataset of running biomechanics and the effects of running speed on lower extremity kinematics and kinetics. *PeerJ* 5:e3298. doi:10.7717/peerj.3298**
- Data: figshare doi:10.6084/m9.figshare.4543435. **CC BY 4.0**.
- 28 runners on a Bertec instrumented treadmill at 2.5/3.5/4.5 m/s. Motion Analysis 150 Hz, FP 300 Hz. C3D + TXT; 0.8 GB.
- Foot strike and toe-off from a **20 N vertical GRF threshold**.
- Suitability **medium**: tests running vs walking robustness of event detectors. Redistribution: yes.

**4. Moore JK, Hnat SK, van den Bogert AJ (2015). An elaborate data set on human gait and the effect of mechanical perturbations. *PeerJ* 3:e918. doi:10.7717/peerj.918**
- Data: Zenodo doi:10.5281/zenodo.13030. **CC0**. 2.4 GB (2 tar.gz).
- 15 able-bodied, 3 speeds; instrumented R-Mill treadmill with longitudinal perturbations. Motion Analysis Osprey ×10 (Cortex).
- Full-body markers and GRF as D-Flow text exports, not C3D.
- Events are computed algorithmically by their GaitAnalysisToolKit. Long continuous trials (120 s normal + 480 s perturbed) are good for stride-level statistics.
- Suitability **medium**. Redistribution: yes.

**5. Horst F, Lapuschkin S, Samek W, Müller K-R, Schöllhorn WI (2019). Explaining the unique nature of individual gait patterns with deep learning. *Sci Rep* 9:2391. doi:10.1038/s41598-019-38748-8**
- Data: Mendeley doi:10.17632/svx74xcrjr.3, "A public dataset of overground walking kinetics and full-body kinematics in healthy individuals". **CC BY 4.0**.
- 57 healthy; Qualisys Oqus 310 ×10, 250 Hz, 62 markers; Kistler FP 1000 Hz.
- One stride per trial, defined from right heel strike to left toe-off with a 10 N FP threshold.
- File format and size **unverified** (CSV/MAT expected). Related Mendeley sets from the same group: b48n46bfry, 8kyv4jm759, yrpbd8fhc4, y55wfcsrhz.
- Suitability **medium** (cropped strides limit event testing). Redistribution: yes.

**6. Lencioni T, Carpinella I, Rabuffetti M, Marzegan A, Ferrarin M (2019). Human kinematic, kinetic and EMG data during different walking and stair ascending and descending tasks. *Sci Data* 6:309. doi:10.1038/s41597-019-0323-z**
- Data: figshare collection doi:10.6084/m9.figshare.c.4494755 (54 items: per-subject, "All Subjects" 257 MB, demographics).
- Licence: paper says CC BY 4.0; the figshare items report **CC0**.
- 50 healthy, 6–72 y; level walking at several speeds, toe and heel walking, stairs.
- BTS SMART 9-cam (60 or 200 Hz), LAMB protocol, 2 Kistler FP (800/960 Hz), Cometa EMG.
- Data are MAT structures only; no C3D files are released (checked 2026-12-10). The event method is **unverified**.
- Suitability **high** for age range and BTS/non-Vicon marker protocol. Redistribution: yes.

**7. Camargo J, Ramanathan A, Flanagan W, Young A (2021). A comprehensive, open-source dataset of lower limb biomechanics in multiple conditions of stairs, ramps, and level-ground ambulation and transitions. *J Biomech* 119:110320. doi:10.1016/j.jbiomech.2021.110320**
- Data: Mendeley 3 parts, doi:10.17632/fcgm3chfff.2, k9kvm5tn3f.2, jj3r5f9pnf.2. All **CC BY 4.0**. EPIC lab page has a Dropbox mirror.
- 22 healthy; modified Vicon PiG markers, FP, IMUs, EMG, goniometers. About 1 GB per subject.
- Sampling rates and gait-cycle files **unverified**.
- Suitability **medium-high** (transitions, ramps, stairs). Redistribution: yes.

**8. Reznick E, Embry KR, Neuman R, Bolívar-Nieto E, Fey NP, Gregg RD (2021). Lower-limb kinematics and kinetics during continuously varying human locomotion. *Sci Data* 8:282. doi:10.1038/s41597-021-01057-9**
- Data: figshare doi:10.6084/m9.figshare.c.5175254. **CC BY 4.0**.
- 10 able-bodied; Vicon + Bertec treadmill (1000 Hz, published at 100 Hz). Continuously varying speed and incline, plus walk-run, sit-stand and stair transitions.
- MATLAB `Streaming.mat` + normalised strides. Heel strikes from treadmill FP via Vicon software.
- Suitability **medium-high** for speed-change robustness. Redistribution: yes.

**9. Scherpereel K, Molinaro D, Inan O, Shepherd M, Young A (2023). A human lower-limb biomechanics and wearable sensors dataset during cyclic and non-cyclic activities. *Sci Data* 10:924. doi:10.1038/s41597-023-02840-6**
- Data: SMARTech doi:10.35090/gatech/70296. **CC BY 4.0**.
- 12 participants, 31 tasks. Vicon 200 Hz (29 overhead + 4 ground cameras), modified Helen Hayes; FP, IMU, EMG.
- Folders: raw C3D, processed OpenSim, segmentation. FP steps use a 20 N threshold.
- Size **unverified**. Suitability **medium-high**. Redistribution: yes.

**10. Grouvel G, Carcreff L, Moissenet F, Armand S (2023). A dataset of asymptomatic human gait and movements obtained from markers, IMUs, insoles and force plates. *Sci Data* 10:180. doi:10.1038/s41597-023-02077-3**
- Data: Yareta (UNIGE) doi:10.26037/yareta:xkxgaw6ewjdhfntdhtj7upepxy. Licence **unverified** (not in DataCite).
- 10 asymptomatic adults. Qualisys Oqus 7+ ×12, 100 Hz, 69 markers (CGM1.0 lower body + PiG upper body); 8 Physilog6S IMUs at 256 Hz; insoles; 3 FP.
- C3D + synchronised CSV. Events from the **Zeni algorithm** (FP not used). Systems are synchronised only to about 0.1 s.
- Suitability **medium** (CGM marker names; multi-system). Redistribution: unclear until the licence is checked.

**11. Simonlehner M, Dumphart B, Horsak B (2024). GaitRec-VR: 3D gait analysis for walking overground with and without a head-mounted display in virtual reality. *Sci Data* 11:1099. doi:10.1038/s41597-024-03939-0**
- Data: PHAIDRA (St. Pölten UAS) doi:10.60522/o:5587. **CC BY 4.0**. 2.2 GB.
- 20 healthy adults, 4 conditions. Vicon 12-cam at 150 Hz, extended Cleveland Clinic lower-body + PiG upper-body; Kistler FP at 900 Hz.
- C3D + CSV. C3D `Event` fields RHS/LHS/RTO/LTO come from IntellEvent (deep learning), **then checked and corrected by two experts**.
- Suitability **high**: Vicon Nexus-style C3D with curated events from a clinical gait lab. Redistribution: yes.

**12. Vielemeyer J, et al. (2026). A full-body motion capture gait dataset of healthy young adults walking ramps up and down. *Sci Data* 13:18. doi:10.1038/s41597-025-06535-y**
- Data: figshare doi:10.6084/m9.figshare.29300888. **CC BY 4.0**. 1.3 GB. Code at github.com/jvielemeyer/human-ramp-walking.
- 13 healthy young adults at 0°, 7.5°, 10°. Vicon Vero ×10 at 200 Hz, 2 Vue video cameras, 3 AMTI FP; PiG full body.
- C3D + TXT with an "Events" section. Events from FP (20 N) and markers, **double-checked against video**.
- Suitability **high** (Vicon/PiG, curated events, slopes). Redistribution: yes.

**13. Krumm D, Odenwald S, Maiwald C, Koska D, Wakode J, et al. (2026). Multimodal data on bipedal locomotion during prolonged treadmill recordings at varying speeds. *Sci Data* 13:761. doi:10.1038/s41597-026-07445-3**
- Data: OSF doi:10.17605/OSF.IO/KCQTF (3 components). **CC BY 4.0**.
- Vicon Vantage ×10 at 250 Hz on a Motek treadmill (FP 1000 Hz); pressure insoles 100 Hz; IMUs 1000 Hz.
- Provides `EventList_ViconGRF_AllTrials.csv` **and** `EventList_PressureInsole_AllTrials.csv`: two independent event references. Vicon pipelines and MATLAB scripts use the ISC licence.
- n = 18 adults; 81.8 GB in total (OSF, checked 2026-12-10). Suitability **high** for long-duration stride-level event validation. Redistribution: yes.

**14. Santos G, Wanderley M, Tavares T, Rocha A (2022). A multi-sensor human gait dataset captured through an optical system and inertial measurement units. *Sci Data* 9:545. doi:10.1038/s41597-022-01638-2**
- Data: figshare doi:10.6084/m9.figshare.14727231. **CC BY 4.0**. 1.5 GB.
- Qualisys 18 cams at 100 Hz, 42 markers (IORGait); MPU-9250 IMU; smartphone accelerometer.
- C3D + MAT (MoCap Toolbox). n = 25 (**unverified**; from the search snippet). Events not provided.
- Suitability **medium**. Redistribution: yes.

**15. Yang Z, et al. (2026). A multi-task full-body motion capture and ground reaction force dataset of children and adolescents. *Sci Data* 13:1762. doi:10.1038/s41597-026-08140-z**
- Data: Zenodo doi:10.5281/zenodo.21840566. **CC BY 4.0** for the data (the article itself is CC BY-NC-ND). 3.1 GB.
- 43 participants aged 13–18. Nokov XingYing at 90 Hz; 4,604 C3D + 4,603 `.force` files.
- Tasks include **simulated abnormal gait**. No events stated.
- Suitability **medium**: non-Vicon C3D header variety and adolescent data. Redistribution: yes.

**16. Senden R, et al. (2023). Dataset of 3D gait analysis in typically developing children walking at three different speeds on an instrumented treadmill in virtual reality. *Data in Brief* 48:109142. doi:10.1016/j.dib.2023.109142**
- Data: OSF (licence **unverified**).
- 55 TD children (mean 9.4 y). Vicon 12-cam at 100 Hz, HBM2 lower-limb model, GRAIL split-belt treadmill.
- **Processed kinematic and kinetic curves only**; C3D available on request.
- Suitability **medium** (paediatric normative curves). Redistribution: unclear.

**17. CMU Graphics Lab Motion Capture Database** (mocap.cs.cmu.edu)
- Vicon, 12 MX-40 cameras at 120 Hz, 41 markers. C3D, ASF/AMC, some AVI/MPG.
- Terms (FAQ): "The motion capture data may be copied, modified, or redistributed without permission."
- C3D over 4 GB total. No gait events, no FP. Many "walk" trials, subject count **unverified**.
- Suitability **low-medium**: a C3D parser stress test (extra Bodybuilder model markers) and kinematic event detection without FP. Redistribution: yes.

**18. KIT Whole-Body Human Motion Database** (Mandery et al., 2016; motion-database.humanoids.kit.edu)
- Vicon C3D at 100 Hz, anonymised AVI, MMM-normalised motions. A free account is needed to download.
- **No licence stated** on the site. Suitability **low**. Redistribution: no until the licence is clarified.

**19. AddBiomechanics Dataset v1.0** (Werling K, et al., 2024, ECCV; addbiomechanics.org)
- 273 subjects, more than 70 h, more than 24 M frames of processed kinematics, dynamics and GRF from many contributing labs.
- Core dataset **CC BY 4.0**. Direct download, no registration observed.
- Format (B3D) and activity mix **unverified**.
- Suitability **low-medium** (no raw markers; useful for OpenSim MOT-style inputs). Redistribution: yes.

### B2. Marker-based, clinical or pathological

**20. Van Criekinge T, Saeys W, Truijen S, Vereeck L, Sloot LH, Hallemans A (2023). A full-body motion capture gait dataset of 138 able-bodied adults across the life span and 50 stroke survivors. *Sci Data* 10:852. doi:10.1038/s41597-023-02767-y**
- Data: figshare collection doi:10.6084/m9.figshare.c.6503791. Items are **CC0**.
- C3D items: 138 healthy 463 MB (24192480); 50 stroke 316 MB (24192483). MAT stride-normalised data about 6.2 GB (healthy).
- Vicon T10 ×8 at 100 Hz, PiG full body; 3 AMTI FP at 1000 Hz; 14-channel EMG.
- Foot strike and toe-off set in Nexus from **FP (10 N) and heel/ankle markers, all visually checked**. MAT files contain the events.
- Suitability **high**: the best open Vicon PiG + stroke reference. Redistribution: yes.

**21. Bertaux A, Gueugnon M, Moissenet F, Orliac B, Martz P, Maillefert J-F, Ornetti P, Laroche D (2022). Gait analysis dataset of healthy volunteers and patients before and 6 months after total hip arthroplasty. *Sci Data* 9:399. doi:10.1038/s41597-022-01483-3**
- Data: figshare doi:10.6084/m9.figshare.13656233, 14420645, 14420756, 15022827; metadata 13655975. All **CC BY 4.0**. Parts are 0.8 GB, 4.7 GB and 1.5 GB.
- 80 asymptomatic + hip-OA patients (M0 and M6). Vicon MX-T40 ×8 at 100 Hz, CGM/PiG in Nexus 2.10; 2 AMTI FP at 1000 Hz.
- C3D + AVI video + weka files. Events from a **kinematic algorithm** (heel/toe AP velocity sign change).
- Suitability **high**: orthopaedic pathology, Vicon, plus video. Redistribution: yes.

**22. Hood S, Ishmael MK, Gunnell A, Foreman KB, Lenzi T (2020). A kinematic and kinetic dataset of 18 above-knee amputees walking at various speeds. *Sci Data* 7:150. doi:10.1038/s41597-020-0494-7**
- Data: figshare doi:10.6084/m9.figshare.c.4962305 (item 10308443, 13.0 GB). **CC BY 4.0**.
- 18 unilateral TF amputees at 5 treadmill speeds. Vicon 10-cam at 200 Hz, 61 markers; Bertec split-belt treadmill at 1000 Hz.
- C3D (Nexus) + Visual3D/MAT. Heel strike and toe-off marked in Nexus.
- Suitability **high**: asymmetric prosthetic gait. Redistribution: yes.

**23. Shida TKF, Costa TM, de Oliveira CEN, et al. (2023). A public data set of walking full-body kinematics and kinetics in individuals with Parkinson's disease. *Front Neurosci* 17:992585. doi:10.3389/fnins.2023.992585**
- Data: figshare doi:10.6084/m9.figshare.14896881. **CC BY 4.0**. 1.5 GB (`C3Dfiles.zip`, `Gait cycles.zip`, `PDGinfo.xlsx`).
- 26 idiopathic PD, ON and OFF medication. Motion Analysis Raptor-4 ×12 at 150 Hz, full body; 5 FP at 300 Hz.
- Heel strike and toe-off from the **Zeni heel-velocity method**.
- Suitability **high** (non-Vicon C3D; shuffling gait). Redistribution: yes.

**24. Viglialoro RM, et al. (2025). Dataset on gait analysis of Parkinsonian subjects: effect of Nordic walking. *Sci Data* 12:1937. doi:10.1038/s41597-025-06209-9**
- Data: figshare doi:10.6084/m9.figshare.29371769. **CC BY 4.0**. 1.6 GB.
- PD participants pre and post training, 192 trials. Vicon Vero ×8 at 100 Hz, Nexus 2.16.1; 2 AMTI FP at 1000 Hz; Cometa EMG 16-ch at 2000 Hz.
- C3D, CSV, TRC, MOT. Spatiotemporal parameters and GDI are reported.
- Events: Nexus automatic detection, **manually refined by experts and cross-checked against synchronised video and FP**, with an inter-rater reliability check.
- Suitability **high**: PD events are hard, and the reference labels are curated. Redistribution: yes.

**25. Penedo T, Kalva-Filho CA, Cursiol JA, Faria MH, Coelho DB, Barbieri FA (2024). Spatial-temporal parameters during unobstructed walking in people with Parkinson's disease and healthy older people: a public data set. *Front Aging Neurosci* 16:1354738. doi:10.3389/fnagi.2024.1354738**
- Data: Unesp repository (hdl 11449/306757), `Gait_data-PD_Control.zip`. Repository licence **unverified** (article CC BY).
- 63 PD + 63 matched controls. GAITRite 100 Hz or Vicon 10-cam (foot markers) at 100 Hz.
- Processed step and stride CSV only.
- Suitability **medium**: reference distributions for spatiotemporal output, not raw. Redistribution: unclear.

**26. Kidziński Ł, Yang B, Hicks JL, Rozumalski A, Delp SL, Schwartz MH (2020). Deep neural networks enable quantitative movement analysis using single-camera videos. *Nat Commun* 11:4054. doi:10.1038/s41467-020-17807-z**
- Data: SimTK doi:10.18735/j0rz-0k12 ("Trajectories of body landmarks in videos of cerebral palsy patients and corresponding clinical labels"), 3.2 GB.
- Licence **CC BY-NC** (DataCite: 4.0; repository README: 2.0). Code: github.com/stanfordnmbl/mobile-gaitlab (Apache-2.0).
- OpenPose 2D keypoints from Gillette clinic videos. Labels (speed, cadence, GDI, knee flexion) are derived from Vicon 3DGA. **Raw video and markers are not shared.**
- Suitability **medium**: a MediaPipe/OpenPose reader and cadence estimates in CP. Redistribution: **no** (NC).

**27. Ruth PS, Uhlrich SD, et al. (2024). Kinematics and timed function tests of facioscapulohumeral muscular dystrophy and myotonic dystrophy. Zenodo doi:10.5281/zenodo.13788592**
- **CC BY 4.0**, 1.8 GB.
- 129 participants (28 FSHD, 58 DM, 43 typical). OpenCap kinematics plus video features; **no marker-based reference**.
- Suitability **low-medium** (OpenCap TRC/MOT reader in a clinical population). Redistribution: yes.

**28. Zenodo 12793487 (2024). Gait parameters in children with cerebral palsy and healthy children**
- **CC BY 4.0**. One XLSX, 134 kB. 10 spastic CP + 12 TD children. Parameters only. Suitability **low**.

### B3. Synchronised markerless (video) and marker-based

**29. OpenCap LabValidation: Uhlrich SD, Falisse A, Kidziński Ł, et al. (2023). OpenCap: human movement dynamics from smartphone videos. *PLOS Comput Biol* 19:e1011462. doi:10.1371/journal.pcbi.1011462**
- Data: simtk.org/projects/opencap. Packages: `LabValidation_withoutVideos.zip` (2.9 GB) and `LabValidation_withVideos.zip` (19 GB).
- Licence shown as "Apache 2.0 Use Agreement", © 2022 Stanford University. A SimTK login may be needed (**unverified**).
- 10 healthy; walking, squats, sit-to-stand, drop jumps. Motion Analysis 8-cam at 100 Hz, 31 markers; FP; EMG; 5 synchronised RGB videos (iOS, 60 Hz, 720×1280).
- OpenSim models, IK/ID, OpenCap outputs (TRC/MOT; exact file list **unverified**).
- A SimTK forum thread reports marker-name mismatches with OpenCap's own exports, so expect cleaning.
- Suitability **high** for markerless vs marker comparison. Redistribution: probably yes (Apache-2.0 terms), but confirm the "Use Agreement" wording before shipping.

**30. Kuopio gait dataset: Lavikainen J, Vartiainen P, Stenroth L, Karjalainen PA, Korhonen RK, Liukkonen MK, Mononen ME (2024). Gait data from 51 healthy participants with motion capture, inertial measurement units, and computer vision. *Data in Brief* 56:110841. doi:10.1016/j.dib.2024.110841**
- Data: Zenodo doi:10.5281/zenodo.10559504. **CC BY 4.0**. 23.3 GB (3 zips).
- Checked 2026-12-10: the OpenPose videos cover only about 100–130 frames around the middle-plate stance, and frame rate and Vicon synchronisation are undocumented. Not usable for markerless event or spatiotemporal validation (see validation/README.md).
- 51 healthy, about 60 walking trials each. Vicon Nexus, 42 markers at 100 Hz; FP at 1000 Hz; 7 Xsens MTw Awinda IMUs; sagittal video at 100 Hz processed with **OpenPose (JSON)**, with a MATLAB converter.
- C3D and Vicon-compatible files.
- Caveats: subjects 11, 14, 37, 49 lack keypoints and IMU data; the authors warn of auto-labelling errors in some trials.
- Event files **unverified** (FP present).
- Suitability **high**: the largest open set with Vicon + FP + video keypoints + IMU in the same trials. Redistribution: yes.

**31. Guo Z, Zhao C, Huang Z, et al. (2026). A synchronized dual-system marker-based and markerless motion capture dataset for gait and fundamental fitness activities. *Sci Data* 13:1541. doi:10.1038/s41597-026-07862-4**
- Data: Zenodo doi:10.5281/zenodo.18399031. **CC BY 4.0**. 1.1 GB.
- 21 healthy young men; slow and fast walking, running, squats, lunges, high knees, jumping jacks. 393 valid records.
- OptiTrack ×7 at 120 Hz (PiG-referenced markers) exported as **TRC**; 2 smartphones at 30 Hz with **YOLOv8 2D keypoints (CSV)**. Synchronised by cross-correlation.
- No FP, so events would need deriving from markers.
- Suitability **high** for 2D-keypoint vs TRC comparison. Redistribution: yes.

**32. BioCV: Evans M, Needham L, Wade L, Parsons M, Colyer S, McGuigan P, Bilzon J, Cosker D (2024). Synchronised video, motion capture and force plate dataset for validating markerless human movement analysis. *Sci Data* 11:1300. doi:10.1038/s41597-024-04077-3**
- Data: University of Bath doi:10.15125/BATH-01258. **All rights reserved**; users must accept terms (no sharing outside the dataset).
- 15 healthy; walking, running, CMJ, hopping. Qualisys Oqus ×15 at 200 Hz, 42 markers; 9 JAI cameras at 200 fps HD; 4 Kistler FP at 1000 Hz; photogrammetry.
- C3D (`raw.c3d`, `markers.c3d`) + H.265 video. Touch-down and toe-off from Visual3D `automatic_gait_events` (FP). About 225 GB.
- Suitability **medium** (excellent data, poor licence for redistribution). Redistribution: **no**.

**33. GPJATK: Kwolek B, Michalczuk A, Krzeszowski T, Świtoński A, Josiński H, Wojciechowski K (2019). Calibrated and synchronized multi-view video and motion capture dataset for evaluation of gait recognition. *Multimed Tools Appl* 78:32437–32465. doi:10.1007/s11042-019-07945-y**
- Data: Zenodo record 15130800. **CC BY-NC-ND 4.0** plus a release agreement, scientific use only. 6.1 GB.
- 32 people, 166 sequences. Vicon 10 MX-T40 at 100 Hz; 4 calibrated, synchronised 960×540, 25 fps cameras. No FP.
- A later thesis describes a related Kwolek set with spastic-diplegia gait (C3D + AVI); its availability is **unverified**.
- Suitability **medium**. Redistribution: **no**.

**34. MoVi: Ghorbani S, Mahdaviani K, Thaler A, Kording K, Cook DJ, Blohm G, Troje NF (2021). MoVi: a large multi-purpose human motion and video dataset. *PLOS ONE* 16:e0253157. doi:10.1371/journal.pone.0253157**
- Data: Borealis doi:10.5683/SP2/JRHDRN, under a "for non-commercial and scientific research purposes" licence.
- Qualisys 15-cam, synchronised video, Xsens IMUs. Raw C3D only on request. Walking is one of many actions.
- Suitability **low**. Redistribution: **no**.

**35. Human3.6M** (Ionescu et al., 2014, IEEE TPAMI; vision.imar.ro/human3.6m)
- EULA: "free of charge for academic use only", no transfer.
- 4 × 50 Hz video + mocap; includes "Walking" scenarios. No FP or events.
- Suitability **low**. Redistribution: **no**.

**36. TotalCapture** (Trumble et al., 2017, BMVC; cvssp.org/data/totalcapture)
- Research use only, registration with confirmation by a senior representative, no commercial use or redistribution.
- 5 subjects; 8 HD video at 60 Hz + Vicon + IMU; walking sequences.
- Suitability **low**. Redistribution: **no**.

**37. Toronto Older Adults Gait Archive: Mehdizadeh S, Nabavi H, Sabo A, Arora T, Iaboni A, Taati B (2022). *Sci Data* 9:398. doi:10.1038/s41597-022-01495-z**
- Data: figshare doi:10.6084/m9.figshare.c.5515953. **CC BY 4.0**.
- 14 older adults (mean 86.7 y). 2D video (pose-estimation joints) + 7 Xsens IMUs at 100 Hz. **No optical markers.**
- Suitability **medium**: markerless vs IMU in the very old. Redistribution: yes.

**38. VIDIMU: Martínez-Zarzuela M, et al. (2023). Multimodal video and IMU kinematic dataset on daily life activities using affordable devices. *Sci Data* 10:732 (volume/article **unverified**).**
- Data: Zenodo doi:10.5281/zenodo.7681316 / 8210563. **CC BY 4.0**. 42 GB.
- 54 subjects on video, 16 with 5 IMUs; 13 activities including walking. No marker reference.
- Suitability **low**. Redistribution: yes.

**39. CARE-PD** (Adeli et al., 2025, NeurIPS Datasets & Benchmarks; huggingface.co/datasets/vida-adl/CARE-PD)
- Non-commercial research-only terms. 9 PD cohorts from 8 centres, harmonised to SMPL meshes; UPDRS-gait labels.
- Suitability **low** for gaitR (no markers or C3D). Redistribution: **no**.

### B4. IMU, instrumented walkway, pressure and force-plate-only

**40. GaitRec: Horsak B, Slijepcevic D, Raberger A-M, Schwab C, Worisch M, Zeppelzauer M (2020). GaitRec, a large-scale ground reaction force dataset of healthy and impaired gait. *Sci Data* 7:143. doi:10.1038/s41597-020-0481-z**
- Data: figshare doi:10.6084/m9.figshare.c.4788012. **CC0**.
- 2,084 patients with hip, knee, ankle or calcaneus impairments + 211 controls. Bilateral GRF/COP, raw and processed CSV. No markers.
- Suitability **medium** for FP-threshold stance segmentation tests. Redistribution: yes.

**41. Gutenberg Gait Database: Horst F, Slijepcevic D, Simak M, Schöllhorn WI (2021). *Sci Data* 8:232. doi:10.1038/s41597-021-01014-6**
- Data: figshare doi:10.6084/m9.figshare.c.5311538. **CC0**.
- 350 healthy, 11–64 y. GRF/COP of 2 steps (Kistler, 1000 Hz). Stance from a 25 N threshold; same structure as GaitRec.
- Suitability **low-medium**. Redistribution: yes.

**42. PhysioNet "Gait in Parkinson's Disease" (gaitpdb 1.0.0; Hausdorff, Frenkel-Toledo, Yogev et al.)**
- **ODC-By 1.0**. 288 MB.
- 93 PD + 73 controls. 8 force sensors under each foot at 100 Hz (TXT). Stride and swing timing derivable.
- Suitability **medium** for insole-type event detection. Redistribution: yes.

**43. Mobilise-D Technical Validation Study: Mazzà C, et al. (2021). *BMJ Open* 11:e050785. doi:10.1136/bmjopen-2021-050785. Data: Küderle A, et al., Zenodo doi:10.5281/zenodo.13899386 (also 13987963)**
- **CC BY-NC-ND 4.0**. 52 GB.
- 108 participants (healthy adults, PD, MS, COPD, CHF, proximal femur fracture). Lower-back IMU.
- Reference: marker-based mocap (lab) + INDIP (IMU, distance sensors, pressure insoles) in lab and free-living. Use only recordings with quality ≥ 2.
- A CC BY 4.0 sample (one per cohort): Zenodo 7802795, 1.8 GB.
- Suitability **medium** (IMU events vs reference). Redistribution: **no** for the full set; the 7802795 sample is yes.

**44. WearGait-PD: Anderson et al. (2026). *Sci Data*. doi:10.1038/s41597-026-06806-2. Data: Synapse doi:10.7303/syn52540892**
- Licence and access conditions **unverified** (a Synapse account is required).
- 100 PD + 85 controls. Xsens IMUs + sensorised insoles synchronised to a pressure walkway; FoG and stagger events annotated.
- Suitability **medium**. Redistribution: unclear.

**45. StepUP-P150: Larracy R, et al. (2025). *Sci Data* 12:1415. doi:10.1038/s41597-025-05792-1. Data: FRDR doi:10.20383/103.01285**
- **CC BY 4.0**. High-resolution pressure walkway (240×720 sensors, 100 Hz) + 7 RGB cameras; footwear × speed.
- Suitability **low-medium**. Redistribution: yes.

**46. GaitVibe: Dong Y, Noh HY (2026). *Sci Data*. doi:10.1038/s41597-026-07907-8. Data: Zenodo doi:10.5281/zenodo.14574890**
- **CC BY 4.0** (the article is CC BY-NC-ND).
- 42 adults. Vicon PiG lower body (100 Hz) + 16-sensor insoles + floor geophones at 500 Hz. **Foot strike and foot off manually labelled.** Nexus-style exports with Events and Devices sections.
- Suitability **medium**: small Vicon CSV exports with manual events (Nexus CSV reader test). Redistribution: yes.

**47. Insole pressure dataset vs GAITRite (Dobrescu CC, González Díaz I, Carneros Prado D, et al., 2026). Zenodo doi:10.5281/zenodo.19662017**
- **CC BY 4.0**. 1.7 GB. Insoles at varying cadences with **GAITRite** reference, clip-level segmented. Participant n and journal **unverified**.
- Suitability **medium** (walkway spatiotemporal reference). Redistribution: yes.

**48. Insoles + OptiTrack (Chinarro M, Redondo-Madruga M, Dobrescu CC, 2026). Zenodo doi:10.5281/zenodo.22936249**
- **CC BY 4.0**. 88 MB. Details **unverified**. Suitability **low-medium**.

**49. Luo Y, et al. (2020). A database of human gait performance on irregular and uneven surfaces collected by wearable sensors. *Sci Data* 7:219. doi:10.1038/s41597-020-0563-y**
- Data: figshare doi:10.6084/m9.figshare.c.4892463. **CC BY 4.0**.
- 30 healthy; 6 Xsens MTw at 100 Hz; TXT; 57 trials each. No reference events.
- Suitability **low**. Redistribution: yes.

**50. Daphnet Freezing of Gait: Roggen D, Plotnik M, Hausdorff J (2010). UCI doi:10.24432/C56K78** (Bächlin et al., IEEE TITB 2010)
- **CC BY 4.0**. 21 MB zip. 3 accelerometers; FoG annotations; PD. n = 10 (**unverified**).
- Suitability **low**. Redistribution: yes.

**51. HuGaDB (Chereshnev R, Kertész-Farkas A, 2017; github.com/romanchereshnev/HuGaDB)**
- 18 healthy young adults; 6 IMUs + 2 EMG; activity labels. **No licence in the repository.**
- Suitability **low**. Redistribution: **no**.

**52. PhysioNet "multimodal-gait-dataset" 1.0.0 (2026)**
- **CC BY 4.0**. 6.5 GB.
- 59 healthy adults; Bertec treadmill FP at 1000 Hz, Xsens MVN 17 IMUs at 60 Hz, EMG, EEG; 3 speeds.
- Suitability **low-medium** (FP events vs IMU). Redistribution: yes.

**53. ENABL3S: Hu B, Rouse E, Hargrove L (2018). Benchmark datasets for bilateral lower-limb neuromechanical signals from wearable sensors during unassisted locomotion in able-bodied individuals. *Front Robot AI* 5:14. Data: figshare doi:10.6084/m9.figshare.5362627**
- **CC BY 4.0**. 6.5 GB. IMU, EMG, goniometers; n and labels **unverified**.
- Suitability **low**. Redistribution: yes.

**54. Hossain MSB, et al. (2026). A wearable motion capture dataset for gait analysis using IMUs and shank-mounted egocentric cameras. *Sci Data*. doi:10.1038/s41597-026-07657-7. Data: Figshare+ doi:10.25452/figshare.plus.29328746**
- **CC BY 4.0**. **153 GB**.
- 10 participants. Vicon Vero ×12 at 100 Hz (modified Helen Hayes) + Delsys IMUs + egocentric video; manual heel-strike synchronisation.
- Suitability **low** (size). Redistribution: yes.

### Checked but not usable openly
- **Dumphart B, et al. (2023), *PLOS ONE* 18:e0288555 (IntellEvent).** Raw trajectories are not shared (hospital policy; requests to the Orthopaedic Hospital Vienna-Speising). The trained model is open at github.com/fhstp/IntellEvent and is worth using as a comparator event detector.
- **Kanko/Theia3D vs Vicon comparison studies, and Theia vs marker-based in CP (Sci Rep 2024).** No open data found (**unverified**).
- **Bovi et al. (2011), *Gait Posture* multiple-task reference data.** No open raw-data repository found (**unverified**).
- **Kluge et al., Dumphart et al. clinical sets, Gillette raw 3DGA.** Not public.
- **No open knee-OA marker-based C3D dataset was found**; hip OA is covered by Bertaux 2022.
- **Moreira L, et al. (2021), "Lower limb kinematic, kinetic, and EMG data during walking motion under controlled speeds".** figshare doi:10.6084/m9.figshare.c.4923162, CC BY 4.0. Found too late to verify its details; a candidate for a later pass.
- **LIVE-GaitNeuroKids (2026, *Sci Data*; IMU + video + EMG in CP, ITW and TD children).** Repository not located (**unverified**).

---

## (c) Recommendations

### Top 5 to integrate next for event-detection validation
1. **Van Criekinge 2023** (CC0, Vicon PiG C3D, 188 people including 50 stroke survivors). This is the closest match to gaitR's main use case. Events come from FP plus markers and were all visually checked, and the cohort spans ages 21–86 and hemiparetic gait. CC0 makes it ideal for a companion data package; one healthy and one stroke C3D fit in a few MB.
2. **Viglialoro 2025, Nordic walking in PD** (CC BY 4.0, Vicon Nexus C3D + TRC/MOT + CSV). Shuffling PD gait is the hardest case for kinematic event detectors. Events were manually refined against video and FP, with an inter-rater check. It also exercises the TRC/MOT readers on the same trials.
3. **GaitRec-VR 2024** (CC BY 4.0, Vicon C3D). Its events were curated by two clinical gait-lab experts on top of IntellEvent. That gives a high-quality reference and a direct benchmark against a published deep-learning detector. It is a small (2.2 GB) clean Nexus export.
4. **Hood 2020, transfemoral amputees** (CC BY 4.0, Vicon C3D, instrumented treadmill). Treadmill FP give continuous ground-truth contacts for every stride, not just 1–2 plate hits, and prosthetic asymmetry stresses left/right logic. Download only 1–2 subjects (the full set is 13 GB).
5. **Krumm 2026, prolonged treadmill** (CC BY 4.0, Vicon C3D + insoles). It ships two independent event lists (Vicon/FP and pressure insole) for long recordings, which allows stride-by-stride agreement statistics and insole-vs-FP checks. **Vielemeyer 2026 ramps** is a close runner-up: Vicon PiG, events verified on FP and video.

Honourable mentions: **Bertaux 2022** (orthopaedic hip OA; note its events are algorithmic, so use it for clinical C3D variety, not as event ground truth); **Shida 2023** (non-Vicon Motion Analysis C3D in PD); **Fukuchi 2018** (treadmill vs overground and older adults).

### Top 3 for markerless vs Vicon comparison
1. **Kuopio gait dataset** (CC BY 4.0). It has 51 participants with about 60 trials each, covering Vicon C3D + FP + **OpenPose 2D keypoints from a synchronised sagittal camera** + IMUs. That maps directly onto gaitR's OpenPose reader and 2D event detection. Download one subject-range archive and subset it. Watch for the flagged auto-labelling errors and the 4 subjects without keypoints.
2. **OpenCap LabValidation** (Apache-2.0 use agreement, SimTK). It provides marker mocap + FP + 5 synchronised videos and OpenCap TRC/MOT outputs, so it tests the OpenSim/OpenCap readers against lab truth with FP events. Start with the 2.9 GB package without video. Confirm the redistribution wording before shipping files.
3. **Guo 2026 dual-system dataset** (CC BY 4.0, 1.1 GB). It pairs OptiTrack TRC with smartphone YOLOv8 2D keypoints for walking at two speeds and running in 21 participants. It is small, permissively licensed and directly about markerless vs marker trajectories. Events must be derived from markers because there are no FP.

For pathological markerless work there is no open synchronised set. **Kidziński 2020 (CP, OpenPose + Vicon-derived labels)** is the best available, but it is CC BY-NC, so use it for validation only and do not redistribute it. **BioCV** has the best data quality but cannot be redistributed (all rights reserved).

### Practical notes for packaging
- CC0 and CC BY 4.0 subsets (Van Criekinge, Schreiber, Viglialoro, GaitRec-VR, Vielemeyer, Hood, Kuopio, Guo, Krumm) can go into a companion data package (for example `gaitRdata`, hosted on GitHub or drat rather than CRAN if over 5 MB). Include the source DOI, the licence text, and the authors in `inst/COPYRIGHTS` and in each dataset's Rd `\source{}`.
- Avoid shipping anything NC/ND or research-only: Mobilise-D, GPJATK, Kidziński, MoVi, Human3.6M, TotalCapture, CARE-PD, BioCV. Licences are also unclear for HuGaDB, KIT, Grouvel/Yareta, Senden/OSF, Penedo/Unesp and WearGait-PD.
- Licence discrepancies: Lencioni (paper says CC BY 4.0, figshare items say CC0) and Van Criekinge (articles CC BY, data items CC0). Cite the data-item licence because that is what governs the files.
