# Run from the repository root. Regenerates static README/article assets and
# an auditable manifest from the same recipes used by the installed articles.
devtools::load_all(quiet = TRUE)
source("vignettes/figure-recipes.R")
stopifnot(requireNamespace("patchwork", quietly = TRUE),
           requireNamespace("svglite", quietly = TRUE))
figures <- list(
  hero = list(plot = .article_hero(), width = 12, height = 7.5,
              source = "vancriekinge_trials$healthy_1; force plates, pose at 3.30 s"),
  profile = list(plot = .article_profile(), width = 9, height = 3.6,
                 source = "three stroke trials; file cycles; reference mean +/- SD, 138 adults"),
  processing = list(plot = .article_qc(), width = 8, height = 6,
                    source = "gait_simulate seed 41; 6/21 frame gaps; max_gap 10; cutoff 6 Hz"),
  events = list(plot = .article_event_anatomy(), width = 8, height = 5,
                source = "healthy_1, 6 Hz marker filter, nearest clean plate strike to 3.30 s; 20 N threshold"),
  treadmill = list(plot = .article_treadmill(), width = 8, height = 5,
                   source = "gait_simulate seed 14; known speed 1.20 m/s"),
  projection = list(plot = .article_projection(), width = 9, height = 4.5,
                    source = "gait_simulate seed 7; orthographic projection, 30 Hz"),
  fidelity = list(plot = .article_fidelity(), width = 8, height = 3.5,
                  source = "bundled walk_sim.c3d, walk_sim.trc, walk_sim_nexus.csv"))
sha <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE)
inputs <- c("vignettes/figure-recipes.R", "tools/showcase-figures.R",
             list.files("R", pattern = "\\.R$", full.names = TRUE),
             list.files("data", pattern = "\\.(rda|rds|RData)$", full.names = TRUE),
             list.files("inst/extdata", pattern = "^walk_sim", full.names = TRUE))
input_hashes <- data.frame(file = inputs, md5 = unname(tools::md5sum(inputs)))
utils::write.csv(input_hashes, "tools/figure-inputs.csv", row.names = FALSE)
state <- if (length(system2("git", c("status", "--porcelain", "--", "R", "vignettes/figure-recipes.R",
                                    "tools/showcase-figures.R", "data", "inst/extdata"), stdout = TRUE)))
  "working tree; exact input hashes in figure-inputs.csv" else "committed source"
manifest <- lapply(names(figures), function(id) {
  f <- figures[[id]]
  paths <- file.path("man/figures", paste0("showcase-", id, c(".png", ".svg")))
  for (path in paths) ggplot2::ggsave(path, f$plot, width = f$width,
    height = f$height, dpi = 160, bg = "white", limitsize = FALSE)
  data.frame(id = id, file = paths, md5 = unname(tools::md5sum(paths)),
    recipe = "vignettes/figure-recipes.R", recipe_md5 = unname(tools::md5sum("vignettes/figure-recipes.R")),
    source_commit = sha, source_state = state, source = f$source,
    width_in = f$width, height_in = f$height)
})
utils::write.csv(do.call(rbind, manifest), "tools/figure-manifest.csv", row.names = FALSE)
utils::write.csv(.article_curves(), "man/figures/showcase-profile-data.csv", row.names = FALSE)
