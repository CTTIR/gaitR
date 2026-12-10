# Builds the animated GIF of a walk for the README and the showcase article
# from the bundled open (CC0) data of Van Criekinge et al. (2023): one stride
# of the right foot (foot strike to foot strike on the force plates), so the
# loop is seamless.
# Run from the package root: Rscript tools/animation.R
devtools::load_all(quiet = TRUE)
x <- gait_events_forceplate(vancriekinge_trials$healthy_1)
gait_animate(x, "man/figures/README-walk.gif", from = 2.76, to = 3.74, fps = 15, speed = 0.4,
             width = 800, height = 390)
file.copy("man/figures/README-walk.gif", "vignettes/figures/walk.gif", overwrite = TRUE)
