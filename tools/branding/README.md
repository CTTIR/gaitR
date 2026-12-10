# Branding

`render.R` draws the gaitR logo, a CTTIR v5 hex, entirely in R with the shared
CTTIR renderer bundled in `R/` and `design_tokens.csv` (from CTTIR/.github
`tools/branding`). The motif is a gait cycle curve (knee flexion over 0 to
100 % of the stride, with its normal band and the toe-off line) above a
sequence of alternating footprints.

gaitR opens the topic family `gait` ("Gait & movement", terracotta `#A4583A`),
recorded in `design_tokens.csv`. It is a warm neighbour of the `clinical`
family of pressR (CIEDE2000 13.6 from `#D55E00`) and was chosen by an HCL grid
search for the largest minimum CIEDE2000 distance to all other families under
normal vision and simulated deutan, protan and tritan vision (closest
neighbour 10.2; Okabe-Ito's own closest pair is 11.1), with contrast 5.0:1 on
the light and 3.1:1 on the dark page.

```sh
Rscript tools/branding/render.R /path/to/review   # review copy
Rscript tools/branding/render.R --apply           # update man/figures
```

`--apply` writes `man/figures/logo.svg` and `logo.png` (light), `logo-dark.svg`
and `logo-dark.png`, `logo-mono.svg`, the artwork-only `logo-symbol.svg` and
the icons `icon-64.png` and `icon-256.png`. The name is set in the installed
JetBrains Mono ExtraBold, the closest cut to the supplied v5 hex names, so
rendering needs that font. Re-rendering produces identical files.
