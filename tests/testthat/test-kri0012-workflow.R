# Eight screened participants over three sites. Mapped_ENROLL holds every
# screened participant, with drv_study_disposition from gsm.mapping
# (gsm.mapping#197); enrolled participants carry their own study disposition
# rather than "Enrolled".
kri0012_fixture <- function() {
  subjid <- paste0("S", 1:8)
  invid <- c("I1", "I1", "I1", "I1", "I2", "I2", "I2", "I3")
  enrollyn <- c("Y", "N", "N", "N", "Y", "Y", "N", "Y")
  list(
    Mapped_ENROLL = data.frame(
      studyid = "S",
      subjid = subjid,
      subjectid = paste0("P", 1:8),
      invid = invid,
      enrollyn = enrollyn,
      sf_reason = c(
        NA, "Inclusion/Exclusion criteria not met", "Withdrew consent",
        "Inclusion/Exclusion criteria not met", NA, NA, NA, NA
      ),
      drv_study_disposition = c(
        "Ongoing", "Screen Failure", "Screen Failure", "Screen Failure",
        "Death", "Ongoing", "In Screening", "Ongoing"
      ),
      stringsAsFactors = FALSE
    )
  )
}

run_kri0012 <- function(lData = kri0012_fixture()) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = "kri0012",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri"),
    bExact = TRUE
  )
  workr::RunWorkflows(wf, lData)$Analysis_kri0012
}

# Double programming: per-site counts straight from the fixture.
expect_dist_counts <- function(dist, strSource, df, strCol) {
  df[[strCol]][is.na(df[[strCol]])] <- "Not recorded"
  expected <- as.data.frame(
    table(GroupID = df$invid, Category = df[[strCol]]),
    stringsAsFactors = FALSE
  )
  actual <- merge(
    expected,
    dist[dist$Source == strSource, c("GroupID", "Category", "Count")],
    all.x = TRUE
  )
  expect_equal(actual$Count, as.numeric(actual$Freq), info = strCol)
}

test_that("kri0012 breaks screen failures down by sf_reason (#363)", {
  dist <- run_kri0012()$Analysis_Distributions
  enroll <- kri0012_fixture()$Mapped_ENROLL

  num <- dist[dist$Source == "Numerator", ]
  expect_setequal(unique(num$Variable), "sf_reason")
  expect_dist_counts(dist, "Numerator", enroll[enroll$enrollyn == "N", ], "sf_reason")
  # I2's only screen failure has no recorded reason.
  expect_equal(num$Count[num$GroupID == "I2" & num$Category == "Not recorded"], 1)
  expect_true(all(num$Count[num$GroupID == "I3"] == 0))
})

test_that("kri0012 breaks screened participants down by drv_study_disposition (#363)", {
  dist <- run_kri0012()$Analysis_Distributions
  enroll <- kri0012_fixture()$Mapped_ENROLL

  den <- dist[dist$Source == "Denominator", ]
  expect_setequal(unique(den$Variable), "drv_study_disposition")
  expect_dist_counts(dist, "Denominator", enroll, "drv_study_disposition")
})

test_that("kri0012 counts Yes/No enrollyn like Y/N (Gilead-Public/gsm.mapping#207)", {
  lYesNo <- kri0012_fixture()
  lYesNo$Mapped_ENROLL$enrollyn <- unname(
    c(Y = "Yes", N = "No")[lYesNo$Mapped_ENROLL$enrollyn]
  )

  expect_equal(
    run_kri0012(lYesNo)$Analysis_Summary,
    run_kri0012()$Analysis_Summary
  )
})

test_that("kri0012 distribution totals reconcile with the KRI (#363)", {
  res <- run_kri0012()
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary
  summary <- summary[order(summary$GroupID), ]
  enroll <- kri0012_fixture()$Mapped_ENROLL

  # The metric itself still reads Mapped_ENROLL by subjectid.
  expect_equal(summary$GroupID, c("I1", "I2", "I3"))
  expect_equal(summary$Numerator, c(3, 1, 0))
  expect_equal(summary$Denominator, as.numeric(table(enroll$invid)))

  for (side in c("Numerator", "Denominator")) {
    rows <- dist[dist$Source == side, ]
    expect_equal(
      rows$Total,
      summary[[side]][match(rows$GroupID, summary$GroupID)],
      info = side
    )
  }
  expect_equal(
    names(res),
    c(
      "ID", "Analysis_Input", "Analysis_Distributions", "Analysis_Transformed",
      "Analysis_Analyzed", "Analysis_Flagged", "Analysis_Summary"
    )
  )
})
