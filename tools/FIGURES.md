# Rebuilding the visual examples

Run commands from the package root with the documented suggested packages
installed. All plotted inputs are bundled CC0 recordings or seeded simulations.

```r
source("tools/showcase-figures.R")
source("tools/animation.R")
```

The first script writes SVG and PNG assets, the underlying profile table,
`figure-manifest.csv` and exact input hashes in `figure-inputs.csv`.
`vignettes/figure-recipes.R` supplies the same recipes to the articles. The
manifest states when its source is an uncommitted working tree; the hashes
identify that source without implying a clean commit. The animation uses four
equal camera tiles and the same recording window as the static hero.

The historical `readme-figure.R` script generates the older curve-only asset;
the current README uses `showcase-figures.R`.

## App screenshots

Open `gait_app()` at a 1440 × 1000 CSS-pixel viewport, 100% browser zoom, light
theme. Select the bundled able-bodied example, trial 1, default heel-velocity
method, residual-analysis cutoff, force-plate events and algorithm cycles.
The recorded example resolves to a 9.5 Hz cutoff. If this changes after an
analysis update, update the caption and replay evidence together.

- `vignettes/figures/app-curves.png`: select **Gait curves**; retain the six
  default sagittal hip/knee/ankle variables, normative band and cycle SD;
  capture the top 1440 × 700 pixels.
- `vignettes/figures/app-3d.png`: select **Interactive 3D**, explicitly open
  the player, choose **Right oblique** and scrub to 3.30 seconds; capture the
  viewport with the linked curves visible.
- `vignettes/figures/app-export.png`: select **Export** and capture the
  result downloads beside the resolved script. Test the script download and
  replay before replacing this screenshot.

Screenshots are real application states, not rendered mock-ups. Use only the
bundled open examples for public assets. Check every figure at its actual
README/article display size, including a narrow screen, and keep meaningful
alternative text and source/processing captions with the images.
