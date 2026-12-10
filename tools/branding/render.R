# The gaitR logo: a CTTIR v5 hex drawn entirely in R with the shared CTTIR
# renderer in R/ (primitives, palette, tokens). Family `gait` (Gait & movement,
# terracotta #A4583A), a warm neighbour of the clinical family of pressR.
# Motif: a gait cycle curve (knee flexion over 0-100 % of the stride, with its
# normal band and the toe-off line) above a sequence of alternating footprints.
#
#   Rscript tools/branding/render.R /path/to/review   # review copy
#   Rscript tools/branding/render.R --apply           # update man/figures
#
# Requires the installed JetBrains Mono ExtraBold for the name: the supplied
# v5 names are heavier than the bundled SemiBold cut, and ExtraBold is the
# closest measured match.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !nzchar(args)) stop("Supply an output directory or --apply.")
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
branding <- dirname(normalizePath(script, mustWork = TRUE))
repository <- dirname(dirname(branding))
Sys.setenv(CTTIR_FONTCONFIG = "off")
source(file.path(branding, "R", "cttir_hex.R"))
if (!capabilities("cairo")) stop("Cairo graphics are required.")

installed <- systemfonts::system_fonts()
if (!any(installed$family == "JetBrains Mono" & installed$style == "ExtraBold")) {
  stop("Install JetBrains Mono ExtraBold.")
}
name_font <- "JetBrains Mono ExtraBold"
cttir_name <- function(name, y = .049, max_width = .90, size = 34, colour = "#212121",
                       font = name_font) {
  repeat {
    g <- grid::textGrob(name, gp = grid::gpar(fontfamily = name_font, fontsize = size))
    if (grid::convertWidth(grid::grobWidth(g), "npc", valueOnly = TRUE) <= max_width ||
        size <= 12) break
    size <- size - .25
  }
  grid::grid.text(name, .5, y, gp = grid::gpar(fontfamily = name_font, fontsize = size,
                                               col = colour))
  invisible(size)
}

gaitR_motif <- function(s, small = FALSE) {
  g <- cttir_primitives(s, small)
  a <- s$mid; p <- s$paper; l <- s$light; d <- s$deep
  # Gait cycle curve: knee flexion with a loading peak and the swing peak.
  u <- seq(0, 1, length.out = 120)
  knee <- 5 + 13 * exp(-((u - .15) / .07)^2) + 55 * exp(-((u - .72) / .11)^2)
  x <- .15 + .70 * u
  y <- .53 + .32 * (knee - 5) / 55
  if (!small) {
    g$P(c(x, rev(x)), c(y + .045, rev(y - .045)), cttir_alpha(l, .85))
    g$L(c(.15 + .70 * .60, .15 + .70 * .60), c(.50, .88), l, 2.5, lty = 2)
    g$L(c(.15, .85), c(.50, .50), l, 3)
  }
  g$L(x, y, a, if (small) 14 else 7)
  # Alternating footprints walking to the right: soles with a narrow arch
  # and separate toes, left and right mirrored.
  foot <- function(cx, cy, fill, medial = -1, len = .19) {
    ell <- function(x0, y0, rx, ry, shadow = TRUE) {
      t <- seq(0, 2 * pi, length.out = 80)
      g$P(x0 + rx * cos(t), y0 + ry * sin(t), fill, shadow = shadow)
    }
    lat <- -medial
    ell(cx - .30 * len, cy + .01 * lat * len, .17 * len, .13 * len)
    ell(cx - .05 * len, cy + .055 * lat * len, .21 * len, .10 * len, shadow = FALSE)
    ell(cx + .20 * len, cy + .01 * len * lat, .15 * len, .19 * len)
    if (!small) {
      th <- c(52, 24, 2, -20, -40) * pi / 180
      rr <- c(.075, .052, .046, .041, .035) * len
      R <- c(.36, .37, .36, .34, .31) * len
      for (k in 1:5) g$C(cx + .20 * len + R[k] * cos(th[k]),
                         cy + medial * R[k] * sin(th[k]), rr[k], fill)
    }
  }
  f1 <- a
  f2 <- if (s$mode == "dark") l else d
  fl <- if (small) .28 else .27
  foot(.20, .32, f2, medial = -1, len = fl)
  foot(.48, .15, f1, medial = 1, len = fl)
  foot(.76, .32, f2, medial = -1, len = fl)
}
v5_motif <- cttir_motif
cttir_motif <- function(name, s, small = FALSE) {
  if (name == "gaitR") gaitR_motif(s, small) else v5_motif(name, s, small)
}

output <- if (identical(args, "--apply")) tempfile("gaitR-logo-") else args
dir.create(output, recursive = TRUE, showWarnings = FALSE)
font <- cttir_token("type", "brand_font")
for (mode in c("light", "dark", "mono")) for (layout in c("hex", "lockup")) {
  stem <- paste0(layout, if (mode == "light") "" else paste0("-", mode))
  d <- cttir_dimensions(layout)
  draw <- function() cttir_draw("gaitR", "gait", mode, layout)
  cttir_device(function() grDevices::svg(file.path(output, paste0(stem, ".svg")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
  cttir_device(function() grDevices::png(file.path(output, paste0(stem, ".png")),
    width = 1600L, height = 1848L, res = 1600 / d$width, bg = "transparent",
    type = "cairo", antialias = "gray"), draw)
  cttir_device(function() grDevices::cairo_pdf(file.path(output, paste0(stem, ".pdf")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
}
for (px in c(16L, 32L, 48L, 64L, 96L, 128L, 180L, 192L, 256L, 512L)) {
  cttir_device(function() grDevices::png(file.path(output, paste0("icon-", px, ".png")),
    width = px, height = px, res = px / 6, bg = "transparent", type = "cairo",
    antialias = "gray"), function() {
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(width = sqrt(3) / 2, height = 1))
      cttir_draw("gaitR", "gait", mode = "dark", layout = "hex", small = TRUE,
                 newpage = FALSE)
      grid::popViewport()
    })
}

# favicon.ico with PNG frames, as in the other CTTIR packages.
ico_sizes <- c(16L, 32L, 48L, 256L)
ico_images <- lapply(ico_sizes, function(size) {
  path <- file.path(output, paste0("icon-", size, ".png"))
  readBin(path, "raw", n = file.info(path)$size)
})
con <- file(file.path(output, "favicon.ico"), "wb")
writeBin(as.integer(c(0, 1, length(ico_images))), con, size = 2L, endian = "little")
offset <- 6L + 16L * length(ico_images)
for (i in seq_along(ico_images)) {
  size <- if (ico_sizes[i] == 256L) 0L else ico_sizes[i]
  writeBin(as.raw(c(size, size, 0, 0)), con)
  writeBin(as.integer(c(1, 32)), con, size = 2L, endian = "little")
  writeBin(as.integer(c(length(ico_images[[i]]), offset)), con, size = 4L, endian = "little")
  offset <- offset + length(ico_images[[i]])
}
for (raw in ico_images) writeBin(raw, con)
close(con)

if (identical(args, "--apply")) {
  map <- utils::read.csv(file.path(branding, "assets.csv"), stringsAsFactors = FALSE)
  targets <- stats::setNames(map$destination, map$rendered)
  for (d in unique(dirname(map$destination))) {
    dir.create(file.path(repository, d), recursive = TRUE, showWarnings = FALSE)
  }
  for (i in seq_along(targets)) {
    if (!file.copy(file.path(output, names(targets)[i]), file.path(repository, targets[[i]]),
                   overwrite = TRUE)) stop("Could not update ", targets[[i]])
  }
  unlink(output, recursive = TRUE)
  message("Updated the gaitR logo, icons and favicons.")
} else message("gaitR logo rendered into ", normalizePath(output))
