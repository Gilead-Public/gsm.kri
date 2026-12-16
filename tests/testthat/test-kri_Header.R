test_that("kri_Header shows title, study, snapshot and flag counts as pills (#410)", {
  lSetup <- Report_Setup(
    gsm.core::reportingGroups,
    gsm.core::reportingMetrics,
    gsm.core::reportingResults
  )
  html <- as.character(kri_Header(lSetup, gsm.core::reportingGroups))
  expect_match(html, 'class="rm-header"', fixed = TRUE)
  expect_match(
    html,
    "<h1 class=\"toc-ignore\">Site KRI Overview</h1>",
    fixed = TRUE
  )
  expect_match(html, paste0(lSetup$red_kris, " Red KRIs"), fixed = TRUE)
  expect_match(html, paste0(lSetup$amber_kris, " Amber KRIs"), fixed = TRUE)
  expect_match(html, as.character(lSetup$SnapshotDate), fixed = TRUE)
  expect_match(html, 'id="study_table_hide"', fixed = TRUE) # full study table opens from the card
  expect_no_match(html, "rm-ctx")
  expect_no_match(html, "How to read")
})

test_that("kri_Header adds the context line and How to read panel when given (#410)", {
  lSetup <- Report_Setup(
    gsm.core::reportingGroups,
    gsm.core::reportingMetrics,
    gsm.core::reportingResults
  )
  html <- as.character(kri_Header(
    lSetup,
    gsm.core::reportingGroups,
    strContext = "<a href='#example-code'>Example code</a>",
    strHowToRead = "<p>Caveat</p>"
  ))
  expect_match(
    html,
    "<div class=\"rm-ctx\"><a href='#example-code'>Example code</a></div>",
    fixed = TRUE
  )
  expect_match(html, "<button[^>]*>How to read</button>")
  expect_match(html, "<div[^>]*hidden[^>]*>\\s*<p>Caveat</p>")
})

test_that("kri_Header omits pills it has no value for (#410)", {
  dfGroups <- gsm.core::reportingGroups
  dfGroups <- dfGroups[
    dfGroups$GroupLevel == "Study" & dfGroups$Param %in% c("studyid"),
  ]
  lSetup <- Report_Setup(
    dfGroups,
    gsm.core::reportingMetrics,
    gsm.core::reportingResults
  )
  html <- as.character(kri_Header(lSetup, dfGroups))
  expect_match(html, "Site KRI Overview", fixed = TRUE)
  expect_no_match(html, "<b>Sites</b>")
  expect_no_match(html, "<b>Participants</b>")
})
