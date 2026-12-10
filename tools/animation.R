# Builds the animated GIF of a walk for the README and the articles from the
# bundled open (CC0) data of Van Criekinge et al. (2023): one stride of the
# right foot (foot strike to foot strike on the force plates), so the loop is
# seamless. The same reconstruction is shown from four points of view at once
# (side, front, left oblique, right oblique), with aligned curves below.
# Run from the package root: Rscript tools/animation.R
devtools::load_all(quiet = TRUE)
source("vignettes/figure-recipes.R")
x <- gait_events_forceplate(vancriekinge_trials$healthy_1)
gait_animate(x, "man/figures/README-walk.gif", from = 2.76, to = 3.74, fps = 12, speed = 0.4,
             views = .article_views(), width = 1280, height = 760)
file.copy("man/figures/README-walk.gif", "vignettes/figures/walk.gif", overwrite = TRUE)
