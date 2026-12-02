# Disposition labels are opaque upstream values; the workflow only counts them.
kri0006_fixture <- function(bDisposition = TRUE) {
  subj <- data.frame(
    studyid = "S",
    subjid = paste0("S", 1:9),
    invid = c("I1", "I1", "I1", "I1", "I2", "I2", "I2", "I3", "I3"),
    drv_study_disposition = c(
      "Withdrawal by Participant", "Lost to Follow-Up", "Ongoing", NA,
      "Withdrawal by Participant", "Study Discontinuation: Other", "Ongoing",
      "Ongoing", "Study Completion"
    ),
    stringsAsFactors = FALSE
  )
  if (!bDisposition) {
    subj$drv_study_disposition <- NULL
  }
  studcomp <- data.frame(
    studyid = "S",
    subjid = c("S1", "S2", "S4", "S5", "S6", "S9"),
    compyn = c("N", "N", "N", "N", "N", "Y"),
    stringsAsFactors = FALSE
  )
  list(Mapped_SUBJ = subj, Mapped_STUDCOMP = studcomp)
}

run_kri0006 <- function(lData) {
  wf <- workr::MakeWorkflowList(
    strNames = "kri0006",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri")
  )
  workr::RunWorkflows(wf, lData)$Analysis_kri0006
}

# Double programming: counts derived directly from the fixture.
expected_disposition_counts <- function(lData, bNumerator) {
  subj <- lData$Mapped_SUBJ
  # Every site gets a row for every category, including zero counts.
  sites <- sort(unique(subj$invid))
  if (bNumerator) {
    dropped <- lData$Mapped_STUDCOMP$subjid[lData$Mapped_STUDCOMP$compyn == "N"]
    subj <- subj[subj$subjid %in% dropped, ]
  }
  category <- subj$drv_study_disposition
  category[is.na(category) | category == ""] <- "Not recorded"
  counts <- table(
    GroupID = factor(subj$invid, levels = sites),
    Category = category
  )
  out <- as.data.frame(counts, stringsAsFactors = FALSE)
  out$Freq <- as.numeric(out$Freq)
  out[order(out$GroupID, out$Category), ]
}

observed_disposition_counts <- function(dist, strSource) {
  out <- dist[dist$Source == strSource, c("GroupID", "Category", "Count")]
  out <- out[order(out$GroupID, out$Category), ]
  names(out)[3] <- "Freq"
  out
}

test_that("kri0006 breaks the numerator and denominator down by drv_study_disposition (#326)", {
  TestAtLogLevel()
  lData <- kri0006_fixture()
  res <- run_kri0006(lData)
  dist <- res$Analysis_Distributions

  expect_setequal(unique(dist$Variable), "drv_study_disposition")
  expect_true(all(dist$GroupLevel == "Site"))
  for (src in c("Numerator", "Denominator")) {
    expect_equal(
      observed_disposition_counts(dist, src),
      expected_disposition_counts(lData, src == "Numerator"),
      ignore_attr = TRUE
    )
  }
})

test_that("kri0006 disposition breakdowns reconcile with the metric (#326)", {
  TestAtLogLevel()
  res <- run_kri0006(kri0006_fixture())
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary

  for (src in c("Numerator", "Denominator")) {
    totals <- tapply(dist$Count[dist$Source == src], dist$GroupID[dist$Source == src], sum)
    expect_equal(
      as.numeric(totals[summary$GroupID]),
      summary[[src]]
    )
    side <- dist[dist$Source == src, ]
    expect_equal(side$Total, summary[[src]][match(side$GroupID, summary$GroupID)])
  }
})

test_that("kri0006 metric results are unaffected by the disposition breakdown (#326)", {
  TestAtLogLevel()
  lData <- kri0006_fixture()
  summary <- run_kri0006(lData)$Analysis_Summary
  summary <- summary[order(summary$GroupID), ]

  # Independent derivation of the existing metric definition.
  dropped <- lData$Mapped_STUDCOMP$subjid[lData$Mapped_STUDCOMP$compyn == "N"]
  subj <- lData$Mapped_SUBJ
  expect_equal(summary$GroupID, c("I1", "I2", "I3"))
  expect_equal(summary$Numerator, as.numeric(tapply(subj$subjid %in% dropped, subj$invid, sum)))
  expect_equal(summary$Denominator, as.numeric(table(subj$invid)))

  without <- run_kri0006(kri0006_fixture(bDisposition = FALSE))$Analysis_Summary
  expect_equal(without[order(without$GroupID), ], summary, ignore_attr = TRUE)
})

test_that("kri0006 still runs when drv_study_disposition is not delivered (#326)", {
  TestAtLogLevel()
  res <- run_kri0006(kri0006_fixture(bDisposition = FALSE))
  dist <- res$Analysis_Distributions

  expect_gt(nrow(dist), 0)
  expect_true(all(dist$Category == "Not recorded"))
  expect_false(any(grepl("__disposition_template__", c(dist$GroupID, dist$Category))))
  expect_equal(
    dist$Count[dist$Source == "Denominator"],
    dist$Total[dist$Source == "Denominator"]
  )
})

test_that("kri0006 disposition breakdowns stack into Reporting_Distributions (#326)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  lAnalysis <- list(Analysis_kri0006 = run_kri0006(kri0006_fixture()))
  dist <- gsm.reporting::BindResults(
    lAnalysis,
    strName = "Analysis_Distributions",
    strStudyID = "S",
    dSnapshotDate = as.Date("2026-11-30")
  )

  expect_true(all(dist$MetricID == "Analysis_kri0006"))
  expect_true(all(c("Source", "Variable", "Category", "Count", "Total") %in% names(dist)))
  expect_equal(nrow(dist), nrow(lAnalysis$Analysis_kri0006$Analysis_Distributions))
})