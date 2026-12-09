# Seven enrolled participants over three sites. Mapped_IE has one row per
# violated criterion: S1 violates three, S2 and S6 one each, S3 is ineligible
# only through an eligibility PD (no Mapped_IE row), and S9 was never enrolled.
kri0014_fixture <- function() {
  subjid <- paste0("S", 1:7)
  invid <- c("I1", "I1", "I1", "I1", "I2", "I2", "I3")
  source <- c(
    "EDC I/E only", "Ineligible, Both Criteria", "Eligibility PD only",
    "Neither", "Neither", "EDC I/E only", "Neither"
  )
  list(
    Mapped_EXCLUSION = data.frame(
      studyid = "S",
      subjid = subjid,
      subjectid = paste0("P", 1:7),
      invid = invid,
      country = "US",
      Source = source,
      eligibility_criteria = c(NA, "PD", "PD", NA, NA, NA, NA),
      ie_violation = c("Y", "Y", NA, NA, NA, "Y", NA),
      stringsAsFactors = FALSE
    ),
    Mapped_SUBJ = data.frame(
      subjid = subjid,
      invid = invid,
      drv_eligibility_status = ifelse(
        source == "Neither",
        "Eligible",
        "Ineligible"
      ),
      stringsAsFactors = FALSE
    ),
    Mapped_IE = data.frame(
      subjid = c("S1", "S1", "S1", "S2", "S6", "S9"),
      ietestcd = c("IN01", "EX02", "EX05", "EX02", "IN01", "IN01"),
      stringsAsFactors = FALSE
    )
  )
}

run_kri0014 <- function(lData = kri0014_fixture()) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = "kri0014",
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri")
  )
  workr::RunWorkflows(wf, lData)$Analysis_kri0014
}

dist_counts <- function(dist, strSource, strGroupID) {
  rows <- dist[dist$Source == strSource & dist$GroupID == strGroupID, ]
  stats::setNames(rows$Count, rows$Category)
}

test_that("kri0014 counts violated I/E criteria from Mapped_IE in the numerator (#361)", {
  dist <- run_kri0014()$Analysis_Distributions
  num <- dist[dist$Source == "Numerator", ]

  expect_setequal(unique(num$Variable), "ietestcd")
  expect_true(all(dist$GroupLevel == "Site"))
  expect_equal(
    dist_counts(dist, "Numerator", "I1")[c("EX02", "EX05", "IN01")],
    c(EX02 = 2, EX05 = 1, IN01 = 1)
  )
  expect_equal(dist_counts(dist, "Numerator", "I2")[["IN01"]], 1)
  expect_true(all(num$Count[num$GroupID == "I3"] == 0))
  # S9 was never enrolled, so its criterion doesn't reach any site.
  expect_equal(sum(num$Count[num$Category == "IN01"]), 2)
})

test_that("kri0014 criteria Total differs from the participant numerator (#361)", {
  res <- run_kri0014()
  num <- res$Analysis_Distributions
  num <- num[num$Source == "Numerator", ]
  summary <- res$Analysis_Summary

  # I1: three ineligible participants (one PD-only) but four criteria rows.
  expect_equal(summary$Numerator[summary$GroupID == "I1"], 3)
  expect_equal(unique(num$Total[num$GroupID == "I1"]), 4)
  expect_equal(sum(num$Count[num$GroupID == "I1"]), 4)
})

test_that("kri0014 breaks enrolled participants down by drv_eligibility_status (#361)", {
  res <- run_kri0014()
  dist <- res$Analysis_Distributions
  den <- dist[dist$Source == "Denominator", ]
  summary <- res$Analysis_Summary
  subj <- kri0014_fixture()$Mapped_SUBJ

  expect_setequal(unique(den$Variable), "drv_eligibility_status")
  expected <- table(subj$invid, subj$drv_eligibility_status)
  for (site in rownames(expected)) {
    counts <- dist_counts(dist, "Denominator", site)
    expect_equal(
      counts[colnames(expected)],
      stats::setNames(as.numeric(expected[site, ]), colnames(expected))
    )
  }
  # Every enrolled participant has one status, so Total is the denominator.
  expect_equal(
    den$Total,
    summary$Denominator[match(den$GroupID, summary$GroupID)]
  )
  expect_equal(
    as.numeric(tapply(den$Count, den$GroupID, sum)),
    summary$Denominator[match(sort(unique(den$GroupID)), summary$GroupID)]
  )
})

test_that("kri0014 metric results are unaffected by the distributions (#361)", {
  res <- run_kri0014()
  summary <- res$Analysis_Summary
  summary <- summary[order(summary$GroupID), ]
  excl <- kri0014_fixture()$Mapped_EXCLUSION

  expect_equal(summary$GroupID, c("I1", "I2", "I3"))
  expect_equal(
    summary$Numerator,
    as.numeric(tapply(excl$Source != "Neither", excl$invid, sum))
  )
  expect_equal(summary$Denominator, as.numeric(table(excl$invid)))
  expect_equal(
    names(res),
    c(
      "ID", "Analysis_Input", "Analysis_Distributions", "Analysis_Transformed",
      "Analysis_Analyzed", "Analysis_Flagged", "Analysis_Summary"
    )
  )
})
