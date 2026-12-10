# Compact README evidence panel, drawn from the published aggregate table.
# Run from the package root after publish.R: Rscript validation/figure.R
validation_figure <- function(evidence, method = "velocity", event = "foot strike") {
  d <- evidence[evidence$method == method & evidence$event == event &
                  evidence$reference != "file (algorithmic)", ]
  if (!nrow(d)) stop("No matching validation summaries.")
  short_ref <- sub("^file \\((.*)\\)$", "\\1", d$reference)
  short_ref[short_ref == "force plates"] <- "plates"
  short_ref[short_ref == "plates and video"] <- "plates + video"
  d$label <- paste(d$dataset, short_ref, sep = " · ")
  d$label <- factor(d$label, levels = rev(unique(d$label)))
  d$denominator <- paste0(format(d$n, big.mark = ",", trim = TRUE), " refs")
  theme <- theme_gait(base_size = 13) + ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = "white", colour = NA),
    panel.grid.major.y = ggplot2::element_line(colour = "#EDEDED"),
    plot.title = ggplot2::element_text(size = 14),
    plot.title.position = "plot", plot.caption.position = "plot")
  bias <- ggplot2::ggplot(d, ggplot2::aes(y = label, x = participant_bias_ms)) +
    ggplot2::geom_vline(xintercept = 0, linetype = 2, colour = "#9B9B9B") +
    ggplot2::geom_segment(ggplot2::aes(x = participant_bias_low_ms,
      xend = participant_bias_high_ms, yend = label), linewidth = 0.9, colour = "#424242") +
    ggplot2::geom_point(size = 3, colour = "#424242") +
    ggplot2::labs(title = "Timing bias", x = "Detected − reference (ms)", y = NULL) + theme
  coverage <- ggplot2::ggplot(d, ggplot2::aes(y = label)) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = all_reference_within_20ms_pct,
      yend = label), linewidth = 2.4, colour = "#D8D8D8") +
    ggplot2::geom_point(ggplot2::aes(x = all_reference_within_20ms_pct),
      colour = gait_colours()[["accent"]], size = 3) +
    ggplot2::geom_text(ggplot2::aes(x = 115, label = denominator), hjust = 0,
      size = 3.4, colour = "#565656") +
    ggplot2::scale_x_continuous(breaks = c(0, 50, 100), limits = c(0, 175)) +
    ggplot2::labs(title = "Within 20 ms, including misses", x = "All reference events (%)", y = NULL) +
    theme + ggplot2::theme(axis.text.y = ggplot2::element_blank(), axis.ticks.y = ggplot2::element_blank())
  patchwork::wrap_plots(bias, coverage, widths = c(1.55, 1)) +
    patchwork::plot_annotation(
      title = "Event detection across nine datasets",
      subtitle = paste0("Default ", method, " method · ", event, " · checked file events and force-plate contacts"),
      caption = "Bias: equal participant weights; bars: 95% participant bootstrap intervals. Accuracy includes missed events.\nReference-specific results; no universal timing offset or clinical acceptance threshold is implied.",
      theme = theme + ggplot2::theme(plot.title = ggplot2::element_text(size = 18),
        plot.subtitle = ggplot2::element_text(size = 11),
        plot.caption = ggplot2::element_text(hjust = 0, size = 10)))
}

if (sys.nframe() == 0L) {
  devtools::load_all(".", quiet = TRUE)
  data_file <- file.path("vignettes", "validation-data.csv")
  d <- utils::read.csv(data_file)
  p <- validation_figure(d)
  paths <- file.path("man", "figures", paste0("showcase-validation", c(".png", ".svg")))
  for (path in paths) ggplot2::ggsave(path, p, width = 11.5, height = 5.9, dpi = 160, bg = "white")
  manifest <- data.frame(id = "validation", file = paths,
    sha256 = vapply(paths, digest::digest, "", file = TRUE, algo = "sha256"),
    recipe = "validation/figure.R", recipe_sha256 = digest::digest(file = "validation/figure.R", algo = "sha256"),
    data = data_file, data_sha256 = digest::digest(file = data_file, algo = "sha256"),
    method = "velocity", event = "foot strike", reference_scope = "checked file events and force plates",
    uncertainty = "equal-participant bootstrap, 2000 replicates, seed 20261210",
    width_in = 11.5, height_in = 5.9)
  utils::write.csv(manifest, "validation/figure-manifest.csv", row.names = FALSE)
}
