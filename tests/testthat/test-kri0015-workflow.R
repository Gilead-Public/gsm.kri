# Six enrolled participants over three sites. gsm.mapping carries each death's
# upstream categories on Mapped_Death. S1, S2 and S4 have statuses that agree
# with death_dy; S5 died on day 85 without an upstream status, and S3's day-120
# death is outside the 90-day window.
kri0015_fixture <- function() {
  list(
    Mapped_SUBJ = data.frame(
      subjid = paste0("S", 1:6),
      invid = c("I1", "I1", "I1", "I2", "I2", "I3"),
      stringsAsFactors = FALSE
    ),
    Mapped_Death = data.frame(
      subjid = c("S1", "S2", "S3", "S4", "S5"),
      death_dy = c(20, 50, 120, 10, 85),
      drv_premature_death_status = c(
        "Premature Death (1-30 days)",
        "Premature Death (31-90 days)",
        "Ongoing",
        "Premature Death (1-30 days)",
        NA
      ),
      drv_eligibility_status = c(
        "Ineligible", "Eligible", "Eligible", "Eligible", "Ineligible"
      ),
      drv_treatment_related_death = c(
        "Y", "No related fatal AE recorded", "No related fatal AE recorded",
        "Y", "No related fatal AE recorded"
      ),
      stringsAsFactors = FALSE
    )
  )
}

run_kri0015 <- function(lData = kri0015_fixture(), nWindowDays = NULL) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = "kri0015",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri"),
    bExact = TRUE
  )[["kri0015"]]
  if (!is.null(nWindowDays)) {
    wf$meta$WindowDays <- nWindowDays
  }
  workr::RunWorkflow(wf, lData)
}

kri0015_vars <- c(
  "drv_premature_death_status",
  "drv_eligibility_status",
  "drv_treatment_related_death"
)

# Double programming: per-site counts of the deaths within the window.
expected_kri0015_counts <- function(nWindowDays, lData = kri0015_fixture()) {
  deaths <- lData$Mapped_Death[lData$Mapped_Death$death_dy <= nWindowDays, ]
  deaths$invid <- lData$Mapped_SUBJ$invid[match(deaths$subjid, lData$Mapped_SUBJ$subjid)]
  out <- lapply(kri0015_vars, function(var) {
    category <- deaths[[var]]
    category[is.na(category)] <- "Not recorded"
    counts <- as.data.frame(
      table(GroupID = deaths$invid, Category = category),
      stringsAsFactors = FALSE
    )
    counts$Variable <- var
    counts
  })
  do.call(rbind, out)
}

expect_kri0015_counts <- function(dist, nWindowDays) {
  expected <- expected_kri0015_counts(nWindowDays)
  actual <- merge(
    expected,
    dist[c("Variable", "GroupID", "Category", "Count")],
    by = c("Variable", "GroupID", "Category"),
    all.x = TRUE
  )
  expect_equal(actual$Count, as.numeric(actual$Freq))
  # No counts outside the expected categories.
  expect_equal(sum(dist$Count), sum(expected$Freq))
}

test_that("kri0015 breaks the KRI's deaths down by window, eligibility and relatedness (#362)", {
  dist <- run_kri0015()$Analysis_Distributions

  expect_setequal(unique(dist$Source), "Numerator")
  expect_setequal(unique(dist$Variable), kri0015_vars)
  expect_kri0015_counts(dist, 90)
  expect_true(all(dist$Count[dist$GroupID == "I3"] == 0))
})

test_that("kri0015 distribution totals reconcile with the KRI numerator (#362)", {
  res <- run_kri0015()
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary

  expect_equal(summary$Numerator[order(summary$GroupID)], c(2, 2, 0))
  expect_equal(
    dist$Total,
    summary$Numerator[match(dist$GroupID, summary$GroupID)]
  )
  sums <- aggregate(Count ~ GroupID + Variable, data = dist, FUN = sum)
  expect_equal(
    sums$Count,
    summary$Numerator[match(sums$GroupID, summary$GroupID)]
  )
  expect_equal(
    names(res),
    c(
      "ID", "Analysis_Input", "Analysis_Distributions", "Analysis_Transformed",
      "Analysis_Analyzed", "Analysis_Flagged", "Analysis_Summary"
    )
  )
})

test_that("a death without a premature upstream status stays in the breakdown (#362)", {
  dist <- run_kri0015()$Analysis_Distributions
  status <- dist[dist$Variable == "drv_premature_death_status" & dist$GroupID == "I2", ]

  # S5 (day 85) counts towards the KRI, so it is shown rather than dropped.
  expect_equal(
    status$Count[match(c("Premature Death (1-30 days)", "Not recorded"), status$Category)],
    c(1, 1)
  )
  expect_equal(sum(status$Count), 2)
})

test_that("kri0015 distributions follow WindowDays with the metric (#362)", {
  res <- run_kri0015(nWindowDays = 30)
  dist <- res$Analysis_Distributions

  # Only the day-10 and day-20 deaths are in the 30-day window.
  expect_equal(sum(res$Analysis_Summary$Numerator), 2)
  status <- dist[dist$Variable == "drv_premature_death_status", ]
  expect_equal(sum(status$Count), 2)
  expect_kri0015_counts(dist, 30)
})
