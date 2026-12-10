# Preserve existing /dev/ article and reference links after moving the
# unreleased documentation to the root. Run after pkgdown has built the site.
args <- commandArgs(trailingOnly = TRUE)
root <- if (length(args)) args[1] else "docs"
files <- list.files(root, pattern = "\\.html$", recursive = TRUE)
files <- files[!startsWith(files, "dev/")]
for (relative in files) {
  target <- paste0("https://cttir.github.io/gaitR/", relative)
  destination <- file.path(root, "dev", relative)
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  writeLines(c("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">",
    paste0('<script>window.location.replace(', jsonlite::toJSON(target, auto_unbox = TRUE),
           ' + window.location.search + window.location.hash);</script>'),
    paste0('<noscript><meta http-equiv="refresh" content="0; url=', target, '"></noscript>'),
    paste0('<link rel="canonical" href="', target, '">'),
    '<meta name="robots" content="noindex"><title>gaitR documentation moved</title>',
    paste0('</head><body><p>The current documentation is at <a href="', target,
           '">this page</a>.</p></body></html>')), destination)
}
