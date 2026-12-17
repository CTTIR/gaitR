## Submission

This is a new submission of gaitR 0.2.0.

## Test environments

* Ubuntu 26.04.1, x86_64, R 4.6.2: full `R CMD build` and
  `R CMD check --as-cran`, 16 December 2026 UTC. This includes examples,
  tests, vignette rebuilding and both PDF and HTML manuals, with all
  suggested packages available.
* The optional Python bridge was checked separately with Python 3.12.13
  and NumPy 2.5.5: all 25 interchange assertions passed.

* R 4.6.2 with only hard dependencies and test infrastructure: the full
  test suite and explicit missing-integration errors pass with shiny,
  htmlwidgets, plotly, reticulate and gifski absent.

## R CMD check results

0 errors | 0 warnings | 1 note

* New submission.

## Notes for CRAN

* Examples, tests and vignettes use bundled or simulated data. Optional
  interactive applications and Python integrations have explicit dependency
  checks; Python environments are not installed implicitly.
* The Insole-GAITRite fixture is distributed under CC BY 4.0, with its source
  and attribution in `inst/extdata/insole-gaitrite/README.md` and a pointer
  in the DESCRIPTION Copyright field.
* The Robinson, Herzog and Nigg (1987) reference is given as a complete
  bibliographic citation with PMID 2958572. The bibliographic record lists
  no DOI. Its PubMed link was replaced because automated checks encountered
  an access challenge.
