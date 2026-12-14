# Renders the Site, Country and Cross-Study example pages (pkgdown/menus/examples)
# to fixture/, for kri-nothing-lost.spec.js and capture-kri-screenshots.js.
# Run from the gsm.kri package root:
#   R --quiet -e 'devtools::load_all("."); source("tests/playwright/render-kri-redesign-fixtures.R")'
dir.create("tests/playwright/fixture", showWarnings = FALSE, recursive = TRUE)

# Rendered from a copy, so no intermediate files land next to the examples.
strCopy <- tempfile()
dir.create(strCopy)
file.copy("pkgdown/menus/examples", strCopy, recursive = TRUE)

for (strExample in c("Example_SiteReport", "Example_CountryReport", "Example_CrossStudySRS")) {
  out <- rmarkdown::render(
    file.path(strCopy, "examples", paste0(strExample, ".Rmd")),
    output_dir = normalizePath("tests/playwright/fixture"),
    envir = new.env(),
    quiet = TRUE
  )
  cat("Rendered:", out, "\n")
}
