test_that("the KRI table stylesheet hides the red and amber flag count columns (#416)", {
  css <- paste(
    readLines(system.file("htmlwidgets", "lib", "kriTable.css", package = "gsm.kri")),
    collapse = "\n"
  )
  expect_match(
    css,
    "group-overview--nRedFlags[^}]*group-overview--nAmberFlags[^{]*\\{\\s*display:\\s*none"
  )
  expect_false(grepl("gsm-count-zero", css, fixed = TRUE))
})
