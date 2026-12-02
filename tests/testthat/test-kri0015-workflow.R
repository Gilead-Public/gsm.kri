# Six enrolled participants over three sites. S1, S2 and S4 died within 90
# days of enrollment; their upstream statuses match death_dy.
kri0015_fixture <- function() {
  list(
    Mapped_SUBJ = data.frame(
      subjid = paste0("S", 1:6),
      invid = c("I1", "I1", "I1", "I2", "I2", "I3"),
      drv_premature_death_status = c(
        "Premature Death (1-30 days)",
        "Premature Death (31-90 days)",
        "Ongoing",
        "Premature Death (1-30 days)",
        "Non-Death Study Completion <= 90 Days",
        "Ongoing"
      ),
      drv_eligibility_status = c(
        "Ineligible", "Eligible", "Eligible", "Eligible", "Ineligible",
        "Eligible"
      ),
      drv_treatment_related_death = c("Y", NA, NA, "Y", NA, NA),
      stringsAsFactors = FALSE
    ),
    Mapped_Death = data.frame(
      subjid = c("S1", "S2", "S4"),
      death_dy = c(20, 50, 10),
      stringsAsFactors = FALSE
    )
  )
}

run_kri0015 <- function(lData = kri0015_fixture()) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = "kri0015",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri"),
    bExact = TRUE
  )
  workr::RunWorkflows(wf, lData)$Analysis_kri0015
}

test_that("kri0015 breaks premature deaths down by window, eligibility and relatedness (#362)", {
  dist <- run_kri0015()$Analysis_Distributions

  expect_setequal(unique(dist$Source), "Numerator")
  expect_setequal(
    unique(dist$Variable),
    c(
      "drv_premature_death_status",
      "drv_eligibility_status",
      "drv_treatment_related_death"
    )
  )

  # Double programming: count statuses 1-2 per site straight from the fixture.
  subj <- kri0015_fixture()$Mapped_SUBJ
  deaths <- subj[grepl("^Premature Death", subj$drv_premature_death_status), ]
  deaths$drv_treatment_related_death[is.na(
    deaths$drv_treatment_related_death
  )] <- "Not recorded"
  for (var in unique(dist$Variable)) {
    expected <- as.data.frame(
      table(GroupID = deaths$invid, Category = deaths[[var]]),
      stringsAsFactors = FALSE
    )
    actual <- dist[dist$Variable == var & dist$GroupID %in% deaths$invid, ]
    actual <- actual[actual$Category %in% expected$Category, ]
    actual <- actual[order(actual$GroupID, actual$Category), ]
    expected <- expected[order(expected$GroupID, expected$Category), ]
    expect_equal(actual$Count, as.numeric(expected$Freq), info = var)
  }
  expect_true(all(dist$Count[dist$GroupID == "I3"] == 0))
})

test_that("kri0015 death status totals reconcile with the KRI numerator (#362)", {
  res <- run_kri0015()
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary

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

test_that("kri0015 distributions keep statuses 1-2 even when WindowDays narrows the metric (#362)", {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = "kri0015",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri"),
    bExact = TRUE
  )[["kri0015"]]
  wf$meta$WindowDays <- 30
  res <- workr::RunWorkflow(wf, kri0015_fixture())

  # The metric drops S2's day-50 death; the upstream status still counts it.
  expect_equal(sum(res$Analysis_Summary$Numerator), 2)
  status <- res$Analysis_Distributions
  status <- status[status$Variable == "drv_premature_death_status", ]
  expect_equal(sum(status$Count), 3)
})
