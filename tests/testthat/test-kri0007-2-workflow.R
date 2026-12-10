run_ptd <- function(id) {
  TestAtLogLevel()
  suppressMessages(
    workr::RunWorkflows(ptd_workflow(id), ptd_fixture())
  )[[paste0("Analysis_", id)]]
}

read_meta <- function(id) {
  yaml::read_yaml(file.path(
    system.file(package = "gsm.kri"),
    "workflow",
    "2_metrics",
    paste0(id, ".yaml")
  ))
}

test_that("kri0007-2 scores dosed subjects by site: I1 8/10 amber, the rest below accrual (#301)", {
  res <- run_ptd("kri0007-2")$Analysis_Summary
  res <- res[order(res$GroupID), ]

  expect_equal(res$Numerator, c(8, 1, 1, 1, 1, 1))
  expect_equal(res$Denominator, rep(10, 6))
  expect_equal(res$Score[[1]], 2.24, tolerance = 0.01)
  expect_equal(res$Flag[[1]], 1)
  expect_true(all(is.na(res$Flag[-1])))
})

test_that("cou0007-2 scores dosed subjects by country (#301)", {
  res <- run_ptd("cou0007-2")$Analysis_Summary
  res <- res[order(res$GroupID), ]

  expect_equal(res$GroupID, c("DE", "US"))
  expect_equal(res$Numerator, c(3, 10))
  expect_equal(res$Denominator, c(30, 30))
  expect_equal(res$Score, c(-1, 1), tolerance = 0.01)
  expect_equal(res$Flag, c(0, 0))
})

test_that("kri0007-2 excludes non-dosed subjects from numerator and denominator whatever their drv_drg_completion (#301, #331)", {
  input <- run_ptd("kri0007-2")$Analysis_Input

  expect_false(any(c("S61", "S62") %in% input$SubjectID))
})

test_that("kri0007-2 counts a discontinuation date with a null reason (#301)", {
  input <- run_ptd("kri0007-2")$Analysis_Input

  expect_equal(input$Numerator[input$SubjectID == "S01"], 1)
})

test_that("kri0007-2 counts drv_drg_completion N without a discontinuation date (#331)", {
  input <- run_ptd("kri0007-2")$Analysis_Input

  expect_equal(input$Numerator[input$SubjectID == "S09"], 1)
})

test_that("kri0007-2 does not count Potential No, Y, NA or blank, even with a discontinuation date (#331)", {
  input <- run_ptd("kri0007-2")$Analysis_Input
  ids <- c("S08", "S12", "S22", "S32")

  expect_equal(input$Numerator[match(ids, input$SubjectID)], rep(0, 4))
  expect_equal(input$Denominator[match(ids, input$SubjectID)], rep(1, 4))
})

test_that("kri0007-2 counts a discontinued subject who also completed the study (#301)", {
  input <- run_ptd("kri0007-2")$Analysis_Input

  expect_equal(input$Numerator[input$SubjectID == "S03"], 1)
})

test_that("kri0007-2/cou0007-2 read only Mapped_SUBJ, count drv_drg_completion and keep the PTDC calibration (#301, #331)", {
  kri <- read_meta("kri0007-2")
  cou <- read_meta("cou0007-2")

  for (wf in list(kri, cou)) {
    expect_named(wf$spec, "Mapped_SUBJ")
    expect_false("phase" %in% names(wf$spec$Mapped_SUBJ))
    expect_equal(wf$spec$Mapped_SUBJ$drv_drg_completion$type, "character")
    expect_false(
      "drv_treatment_discontinuation_dt" %in% names(wf$spec$Mapped_SUBJ)
    )
    expect_equal(wf$meta$Abbreviation, "PTDC")
    expect_equal(wf$meta$Metric, "Premature Treatment Discontinuation Rate")
    expect_equal(
      wf$meta$Numerator,
      "Enrolled and dosed participants who did not complete study drug per protocol"
    )
    expect_equal(wf$meta$Denominator, "Enrolled & Dosed Subjects")
    expect_equal(wf$meta$Threshold, "2,3")
    expect_equal(wf$meta$Flag, "0,1,2")
    expect_equal(wf$meta$AccrualThreshold, 3)
    expect_equal(wf$meta$AccrualMetric, "Numerator")
    expect_true(wf$meta$GenerateRiskSignal)
  }
  expect_equal(kri$meta$RiskScoreWeight, "0,16,32")
  expect_null(cou$meta$RiskScoreWeight)
})

test_that("kri0007-2/cou0007-2 are active and kri0007/cou0007 inactive, so default workflow lists run only the -2 pair (#301)", {
  wf <- workr::MakeWorkflowList(
    strPath = file.path(
      system.file(package = "gsm.kri"),
      "workflow",
      "2_metrics"
    )
  )

  expect_true(all(c("kri0007-2", "cou0007-2") %in% names(wf)))
  expect_false(any(c("kri0007", "cou0007") %in% names(wf)))
  for (id in c("kri0007-2", "cou0007-2")) {
    expect_true(read_meta(id)$meta$Active)
  }
  for (id in c("kri0007", "cou0007")) {
    expect_false(read_meta(id)$meta$Active)
  }
})

test_that("kri0007/cou0007 generate no risk signals (#301)", {
  # Still runnable by exact name, so the flag must be off too.
  for (id in c("kri0007", "cou0007")) {
    expect_false(read_meta(id)$meta$GenerateRiskSignal)
  }
})

test_that("kri0007/cou0007 are still selectable by exact name with inactive workflows included (#301)", {
  # The default name match is a pattern and skips inactive workflows, so
  # "kri0007" alone returns kri0007-2.
  expect_named(kri_workflow("kri0007"), "kri0007-2")
  expect_named(kri_workflow("cou0007"), "cou0007-2")
  expect_named(ptd_workflow("kri0007"), "kri0007")
  expect_named(ptd_workflow("cou0007"), "cou0007")
})

test_that("kri0007/cou0007 keep the Treatment Discontinuation Rate definition (#301)", {
  for (id in c("kri0007", "cou0007")) {
    wf <- read_meta(id)
    expect_equal(wf$meta$Abbreviation, "TDSC")
    expect_equal(wf$meta$Metric, "Treatment Discontinuation Rate")
    expect_true("Mapped_SDRGCOMP" %in% names(wf$spec))
  }
})

test_that("kri0007-2 breaks the numerator down by comma-separated drv_premature_discontinuation_reason (#361)", {
  dist <- run_ptd("kri0007-2")$Analysis_Distributions
  num <- dist[dist$Source == "Numerator" & dist$GroupID == "I1", ]

  expect_setequal(
    unique(dist$Variable[dist$Source == "Numerator"]),
    "drv_premature_discontinuation_reason"
  )
  # I1 numerator: S01-S07 and S09. S02 lists two reasons; S01 has none.
  expect_equal(
    num$Count[match(
      c("Adverse Event", "Physician Decision", "Not recorded"),
      num$Category
    )],
    c(7, 1, 1)
  )
  expect_true(all(num$Total == 8))
})

test_that("kri0007-2 breaks the dosed denominator down by drv_drg_completion (#361)", {
  dist <- run_ptd("kri0007-2")$Analysis_Distributions
  den <- dist[dist$Source == "Denominator", ]
  subj <- ptd_fixture()$Mapped_SUBJ
  dosed <- subj[subj$drv_ip_dosed %in% "Y", ]
  category <- dosed$drv_drg_completion
  category[is.na(category) | category == ""] <- "Not recorded"
  expected <- as.data.frame(
    table(GroupID = dosed$invid, Category = category),
    stringsAsFactors = FALSE
  )
  observed <- merge(
    expected,
    den[, c("GroupID", "Category", "Count")],
    by = c("GroupID", "Category")
  )

  expect_setequal(unique(den$Variable), "drv_drg_completion")
  expect_equal(nrow(observed), nrow(den))
  expect_equal(observed$Count, as.numeric(observed$Freq))
})

test_that("kri0007-2 distributions reconcile with the metric, which is unchanged (#361)", {
  res <- run_ptd("kri0007-2")
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary

  for (src in c("Numerator", "Denominator")) {
    side <- dist[dist$Source == src, ]
    expect_equal(side$Total, summary[[src]][match(side$GroupID, summary$GroupID)])
  }
  den <- dist[dist$Source == "Denominator", ]
  totals <- tapply(den$Count, den$GroupID, sum)
  expect_equal(as.numeric(totals[summary$GroupID]), summary$Denominator)
  expect_equal(
    names(res),
    c(
      "ID", "Analysis_Input", "Analysis_Distributions", "Analysis_Transformed",
      "Analysis_Analyzed", "Analysis_Flagged", "Analysis_Summary"
    )
  )
})
