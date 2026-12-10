# Normative gait curves of able-bodied adults

Mean and standard deviation over the gait cycle of the 'Plug-in Gait'
angles, moments and powers of 138 able-bodied adults aged 21 to 86
years, walking at self-selected speed (Van Criekinge et al. 2023).
Cycles were taken from the events in the files (force plates and
markers, visually checked by the authors); each person was averaged over
their cycles and both sides before pooling, so everyone counts once.
Built with
[`gait_reference()`](https://cttir.github.io/gaitR/dev/reference/gait_reference.md).

## Usage

``` r
vancriekinge_reference
```

## Format

A `gait_reference` tibble with columns `variable` (for example
`"KneeAngles"`), `component` (`"x"`, `"y"`, `"z"`), `percent` (0 to
100), `mean`, `sd` and `n` (people). Angles in degrees, moments in N
mm/kg, powers in W/kg, as exported by 'Vicon Nexus'.

## Source

Van Criekinge T, et al. (2023). *Scientific Data* 10:852.
[doi:10.1038/s41597-023-02767-y](https://doi.org/10.1038/s41597-023-02767-y)
. Data: figshare collection 6503791, CC0 1.0. Built with
`data-raw/vancriekinge.R`.

## Examples

``` r
vancriekinge_reference
#> <gait_reference> able-bodied adults (21-86 years) 
#> People: 138  Variables: AnkleAngles, AnkleMoment, AnklePower, FootProgressAngles, HipAngles, HipMoment, HipPower, KneeAngles, KneeMoment, KneePower, PelvisAngles 
#> Source: Van Criekinge et al. (2023) Sci Data 10:852, doi:10.1038/s41597-023-02767-y; figshare 6503791 (CC0 1.0) 
tr <- gait_cycles(vancriekinge_trials$stroke_1, source = "file")
nd <- gait_normalise(tr, variables = c("LKneeAngles", "RKneeAngles"))
plot_gait_curves(nd, reference = vancriekinge_reference, x = tr)
```
