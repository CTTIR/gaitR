Numerical verification fixture

`bland-altman-2007.csv` contains the 60 numerical measurement pairs used in:

- Bland JM, Altman DG (1999), *Measuring agreement in method comparison studies*,
  Statistical Methods in Medical Research 8:135–160, Table 4.
  DOI: https://doi.org/10.1177/096228029900800204
- Bland JM, Altman DG (2007), *Agreement between methods of measurement with
  multiple observations per individual*, Journal of Biopharmaceutical Statistics
  17:571–582, Tables 1–2. DOI: https://doi.org/10.1080/10543400701329422
  Author-hosted source: https://www-users.york.ac.uk/~mb55/meas/bland2007.pdf

`subject` uses the participant IDs in the original 1999 Table 4.
`subject_2007_printed` preserves the IDs printed in the 2007 Table 1. Three IDs
are different between these tables: pairs (3.12,2.43), (6.27,5.76) and
(6.93,5.09) belong to subjects 5,6,7 in 1999 and 6,7,8 in the printed 2007 table.
The 1999 IDs reproduce the 2007 numerical analysis (sum of squared repeat
counts312, within variance0.170714, between variance0.810622). The 2007 printed
IDs give count-squares314 and within variance0.227649. Both versions are kept
explicitly so this difference cannot be mistaken for an implementation error.

These historical measurements are a numerical statistical oracle, not gait
validation or package demo data. The paper's displayed numerical precision
requires a tolerance of1e-6 for variance-component comparisons. Independent
R ANOVA and Python/SciPy calculations corroborate the fixture arithmetic.
