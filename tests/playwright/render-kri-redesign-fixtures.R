# Renders the Site, Country and Cross-Study example pages (pkgdown/menus/examples)
# and a single-snapshot Site report to fixture/, for kri-nothing-lost.spec.js,
# kri-layout.spec.js and capture-kri-screenshots.js.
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

# One snapshot only, so the overview has a single tab (no Flags over Time).
dfLatest <- dplyr::filter(
  gsm.core::reportingResults,
  .data$SnapshotDate == max(.data$SnapshotDate)
)
out <- Report_KRI(
  lCharts = list(),
  dfResults = dfLatest,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = gsm.core::reportingGroups,
  strOutputDir = normalizePath("tests/playwright/fixture"),
  strOutputFile = "Report_KRI_SingleSnapshot.html"
)
cat("Rendered:", out, "\n")
