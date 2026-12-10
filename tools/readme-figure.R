# Builds man/figures/README-curves.png from the bundled open (CC0) data.
# Run from the package root: Rscript tools/readme-figure.R
devtools::load_all(quiet = TRUE)
x <- gait_cycles(vancriekinge_trials$stroke_1, source = "file")
vars <- paste0(rep(c("L", "R"), 3), rep(c("HipAngles", "KneeAngles", "AnkleAngles"), each = 2))
curves <- do.call(rbind, lapply(seq_along(vancriekinge_trials[4:6]), function(i) {
  d <- gait_normalise(gait_cycles(vancriekinge_trials[[3 + i]], source = "file"),
                      variables = vars)
  d$cycle <- paste(i, d$cycle)
  d
}))
p <- plot_gait_curves(curves, variables = vars, reference = vancriekinge_reference, x = x)
ggplot2::ggsave("man/figures/README-curves.png", p, width = 8, height = 3.6, dpi = 150,
                bg = "white")
