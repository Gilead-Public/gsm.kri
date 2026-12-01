# Analysis_Distributions breakdowns read by the gsm.dash study-page cards
# (gsm.roadmap#617). Each card is keyed by Source:Variable, so these keys are
# a contract with gsm.dash.
dist_fixture <- function() {
  subjid <- sprintf("S%02d", 1:12)
  invid <- rep(c("I1", "I2", "I3"), each = 4)
  subj <- data.frame(
    studyid = "S",
    subjid = subjid,
    subjectid = paste0("SUB", subjid),
    invid = invid,
    timeonstudy = 100,
    drv_ip_dosed = c(rep("Y", 10), "N", "N"),
    drv_drg_completion = c("N", "N", "Y", "Potential No", "N", "Y", "Y", "Y", "N", "", NA, NA),
    # gsm.mapping joins a pair of reasons with ", ".
    drv_premature_discontinuation_reason = c(
      "Adverse Event", "Adverse Event, Physician Decision", NA, NA,
      "Withdrawal by Subject", NA, NA, NA, NA, NA, NA, NA
    ),
    stringsAsFactors = FALSE
  )
  pd <- data.frame(
    subjid = c("S01", "S01", "S02", "S05", "S09", "S10"),
    invid = c("I1", "I1", "I1", "I2", "I3", "I3"),
    deemedimportant = c("Yes", "No", "Yes", "Yes", "No", "Yes"),
    dvdecod = c(
      "Stratification error", "Visit window", "Informed consent",
      "Stratification error", "Visit window", NA
    ),
    stringsAsFactors = FALSE
  )
  ipns <- data.frame(
    subjid = subjid,
    invid = invid,
    drv_ip_nonstarter_status = c(
      rep("Dosed", 8), "Potential Non-Starter within window",
      "Potential Non-Starter outside window", "Confirmed Non-Starter",
      "Confirmed Non-Starter"
    ),
    stringsAsFactors = FALSE
  )
  ipns$ipns_status_ord <- match(
    ipns$drv_ip_nonstarter_status,
    c(
      "Dosed", "Potential Non-Starter within window",
      "Potential Non-Starter outside window", "Confirmed Non-Starter"
    )
  ) - 1
  exclusion <- data.frame(
    studyid = "S",
    subjid = subjid,
    subjectid = paste0("SUB", subjid),
    invid = invid,
    Source = c(
      "Neither", "EDC I/E only", "Neither", "Ineligible, Both Criteria",
      rep("Neither", 7), "Eligibility PD only"
    ),
    ietestcd_concat = c(NA, "incl7,excl3", NA, "excl3", rep(NA, 7), "incl2"),
    stringsAsFactors = FALSE
  )
  enroll <- data.frame(
    studyid = "S",
    subjectid = paste0("SCR", 1:9),
    invid = rep(c("I1", "I2", "I3"), each = 3),
    enrollyn = c("Y", "N", "N", "Y", "Y", "N", "Y", NA, "N"),
    stringsAsFactors = FALSE
  )
  death <- data.frame(
    subjid = c("S01", "S04", "S06", "S12"),
    death_dy = c(10, 45, 200, 80),
    deathcls = c("Adverse Event", "Progressive Disease", "Adverse Event", "Adverse Event"),
    stringsAsFactors = FALSE
  )
  list(
    Mapped_SUBJ = subj,
    Mapped_PD = pd,
    Mapped_IPNS = ipns,
    Mapped_EXCLUSION = exclusion,
    Mapped_ENROLL = enroll,
    Mapped_Death = death
  )
}

run_dist <- function(id, lData = dist_fixture()) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = id,
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri")
  )
  suppressMessages(workr::RunWorkflows(wf, lData))[[paste0("Analysis_", id)]]
}

dist_keys <- function(dist) {
  sort(unique(paste0(dist$Source, ":", dist$Variable)))
}

# Non-zero category counts for one site/source/variable as a named vector.
# Input_Rate_Dist gives every site every observed category, mostly with 0.
dist_counts <- function(dist, group, source, variable) {
  d <- dist[
    dist$GroupID == group & dist$Source == source & dist$Variable == variable &
      dist$Count > 0,
  ]
  stats::setNames(d$Count, d$Category)[sort(d$Category)]
}

# Single-valued breakdowns partition the metric's input, so per-site category
# totals must equal the metric's numerator/denominator.
expect_reconciles <- function(res, source, variable) {
  dist <- res$Analysis_Distributions
  dist <- dist[dist$Source == source & dist$Variable == variable, ]
  totals <- tapply(dist$Count, dist$GroupID, sum)
  summary <- res$Analysis_Summary
  expect_equal(
    as.numeric(totals[summary$GroupID]),
    as.numeric(summary[[source]]),
    label = paste(source, variable, "category totals")
  )
}

test_that("each card metric emits the Source:Variable keys gsm.dash reads (gsm.roadmap#617)", {
  contract <- list(
    "kri0003" = "Numerator:dvdecod",
    "kri0004" = "Numerator:dvdecod",
    "kri0007-2" = c(
      "Denominator:drv_drg_completion",
      "Numerator:drv_premature_discontinuation_reason"
    ),
    "kri0012" = c("Denominator:drv_study_disposition", "Numerator:sf_reason"),
    "kri0014" = c("Denominator:eligibility_status", "Numerator:ietestcd_concat"),
    "kri0015" = c(
      "Numerator:death_window", "Numerator:eligibility_status",
      "Numerator:treatment_related"
    ),
    "kri0019" = "Denominator:drv_ip_nonstarter_status"
  )
  for (id in names(contract)) {
    res <- run_dist(id)
    expect_equal(dist_keys(res$Analysis_Distributions), sort(contract[[id]]), label = id)
    expect_true(all(res$Analysis_Distributions$GroupLevel == "Site"), label = id)
  }
})

test_that("single-valued breakdowns reconcile with the metric (gsm.roadmap#617)", {
  expect_reconciles(run_dist("kri0004"), "Numerator", "dvdecod")
  expect_reconciles(run_dist("kri0003"), "Numerator", "dvdecod")
  expect_reconciles(run_dist("kri0007-2"), "Denominator", "drv_drg_completion")
  expect_reconciles(run_dist("kri0012"), "Denominator", "drv_study_disposition")
  expect_reconciles(run_dist("kri0012"), "Numerator", "sf_reason")
  expect_reconciles(run_dist("kri0014"), "Denominator", "eligibility_status")
  res15 <- run_dist("kri0015")
  for (v in c("death_window", "eligibility_status", "treatment_related")) {
    expect_reconciles(res15, "Numerator", v)
  }
  expect_reconciles(run_dist("kri0019"), "Denominator", "drv_ip_nonstarter_status")
})

test_that("kri0004 counts important PD categories, including Stratification error (gsm.roadmap#617)", {
  dist <- run_dist("kri0004")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "dvdecod"),
    c("Informed consent" = 1, "Stratification error" = 1)
  )
  expect_equal(dist_counts(dist, "I3", "Numerator", "dvdecod")[["Not recorded"]], 1)
})

test_that("kri0007-2 splits ', '-joined discontinuation reasons into atomic categories (gsm.roadmap#617)", {
  dist <- run_dist("kri0007-2")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "drv_premature_discontinuation_reason"),
    c("Adverse Event" = 2, "Physician Decision" = 1)
  )
  expect_false(any(grepl("^\\s|\\s$", dist$Category)))
  expect_equal(
    dist_counts(dist, "I1", "Denominator", "drv_drg_completion"),
    c("N" = 2, "Potential No" = 1, "Y" = 1)
  )
  # A blank completion is reported as "Not recorded".
  expect_equal(
    dist_counts(dist, "I3", "Denominator", "drv_drg_completion")[["Not recorded"]],
    1
  )
})

test_that("kri0012 derives screening disposition and tolerates a missing sf_reason (gsm.roadmap#617, gsm.mapping#179)", {
  dist <- run_dist("kri0012")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I3", "Denominator", "drv_study_disposition"),
    c("Enrolled" = 1, "In Screening" = 1, "Screen Failure" = 1)
  )
  expect_true(all(
    dist$Category[dist$Variable == "sf_reason" & dist$Count > 0] == "Not recorded"
  ))

  lData <- dist_fixture()
  lData$Mapped_ENROLL$sf_reason <- ifelse(
    lData$Mapped_ENROLL$enrollyn %in% "N",
    c(NA, "Inclusion/Exclusion criteria not met", "Withdrew consent", NA, NA, "Lost to follow-up", NA, NA, "Other"),
    NA
  )
  dist <- run_dist("kri0012", lData)$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "sf_reason"),
    c("Inclusion/Exclusion criteria not met" = 1, "Withdrew consent" = 1)
  )
})

test_that("kri0014 maps Source to eligibility status and splits IE codes (gsm.roadmap#617)", {
  dist <- run_dist("kri0014")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I1", "Denominator", "eligibility_status"),
    c("Eligible" = 2, "Ineligible" = 2)
  )
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "ietestcd_concat"),
    c("excl3" = 2, "incl7" = 1)
  )
})

test_that("kri0015 breaks deaths in the window down by window, eligibility and relatedness (gsm.roadmap#617)", {
  dist <- run_dist("kri0015")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "death_window"),
    c("1-30 days" = 1, "31-90 days" = 1)
  )
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "eligibility_status"),
    c("Eligible" = 1, "Ineligible" = 1)
  )
  expect_equal(
    dist_counts(dist, "I1", "Numerator", "treatment_related"),
    c("Not treatment related" = 1, "Treatment related" = 1)
  )
  # Day 200 is outside the 90-day window, so S06 is not counted.
  expect_equal(sum(dist_counts(dist, "I2", "Numerator", "death_window")), 0)
})

test_that("kri0019 breaks enrolled subjects down by IP status (gsm.roadmap#617)", {
  dist <- run_dist("kri0019")$Analysis_Distributions
  expect_equal(
    dist_counts(dist, "I3", "Denominator", "drv_ip_nonstarter_status"),
    c(
      "Confirmed Non-Starter" = 2,
      "Potential Non-Starter outside window" = 1,
      "Potential Non-Starter within window" = 1
    )
  )
})
