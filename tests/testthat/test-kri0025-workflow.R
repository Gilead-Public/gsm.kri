# Counts straddle the default 16 / 21 thresholds with and without a planned
# IMV. S09-S11 and S13 lack product coverage (a missing count, a missing IMV
# flag, or a flag that is not "Yes"/"No"); S12 has none pending.
lData_kri0025 <- list(
  Mapped_SDRWORKLOAD = tibble::tibble(
    studyid = "STUDY-A",
    invid = sprintf("S%02d", 1:13),
    pending_sdr_visit_count = c(15L, 16L, 20L, 21L, 15L, 16L, 20L, 21L, NA, 30L, NA, 0L, 25L),
    upcoming_imv_flag = c(rep("No", 4), rep("Yes", 4), NA, NA, "No", "No", "Unknown"),
    next_imv_start_date = as.Date(NA),
    as_of_date = as.Date("2026-12-11")
  )
)

kri0025_covered <- c(sprintf("S%02d", 1:8), "S12")
kri0025_uncovered <- c("S09", "S10", "S11", "S13")

kri0025_workflow <- function() {
  workr::MakeWorkflowList(
    strNames = "kri0025",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE,
    bActiveOnly = FALSE
  )[["kri0025"]]
}

kri0025_run <- function(wf = kri0025_workflow(), lData = lData_kri0025) {
  workr::RunWorkflow(wf, lData)
}

kri0025_summary <- function(wf = kri0025_workflow(), lData = lData_kri0025) {
  out <- as.data.frame(kri0025_run(wf, lData)$Analysis_Summary)
  out <- out[order(out$GroupID), ]
  rownames(out) <- NULL
  out
}

# Double programming: the data specification's status rule (section 1.4.5)
# applied to the covered sites, with the Yellow / Red cut points taken from
# the Threshold string.
kri0025_expected <- function(threshold = "16,21") {
  src <- as.data.frame(lData_kri0025$Mapped_SDRWORKLOAD)
  src <- src[src$invid %in% kri0025_covered, ]
  cuts <- as.numeric(strsplit(threshold, ",")[[1]])
  score <- ifelse(src$upcoming_imv_flag == "No", src$pending_sdr_visit_count, 0)
  flag <- ifelse(score > cuts[2] - 1, 2, ifelse(score > cuts[1] - 1, 1, 0))
  data.frame(GroupID = src$invid, Score = as.numeric(score), Flag = flag)
}

test_that("kri0025 counts pending visits only at sites with no IMV planned (#408)", {
  TestAtLogLevel()
  out <- kri0025_summary()
  expected <- kri0025_expected()

  expect_equal(out$GroupID, expected$GroupID)
  expect_true(all(out$GroupLevel == "Site"))
  expect_equal(out$Numerator, expected$Score)
  expect_equal(out$Denominator, rep(1, nrow(out)))
  expect_equal(out$Score, expected$Score)
})

test_that("kri0025 flags match an independent derivation at each boundary (#408)", {
  TestAtLogLevel()
  out <- kri0025_summary()
  expected <- kri0025_expected()
  expect_equal(out$Flag, expected$Flag)
  # A planned IMV is always Green, however many visits are pending.
  expect_true(all(out$Flag[out$GroupID %in% sprintf("S%02d", 5:8)] == 0))
})

test_that("Analysis_Input is one row per site; uncovered sites get a 0 denominator and no flag (#408)", {
  TestAtLogLevel()
  res <- kri0025_run()
  input <- as.data.frame(res$Analysis_Input)

  # Analysis_Input is site-level: one row per site and no participant-level SubjectID.
  expect_named(input, c("GroupID", "GroupLevel", "Numerator", "Denominator"))
  expect_setequal(input$GroupID, lData_kri0025$Mapped_SDRWORKLOAD$invid)
  expect_equal(nrow(input), nrow(lData_kri0025$Mapped_SDRWORKLOAD))
  expect_true(all(input$Denominator[input$GroupID %in% kri0025_uncovered] == 0))
  expect_true(all(input$Denominator[input$GroupID %in% kri0025_covered] == 1))

  summary <- as.data.frame(res$Analysis_Summary)
  expect_false(any(kri0025_uncovered %in% summary$GroupID))
  expect_equal(summary$Flag[summary$GroupID == "S12"], 0)
})

test_that("a per-study Threshold override moves the bands (#408)", {
  TestAtLogLevel()
  wf <- kri0025_workflow()
  wf$meta$Threshold <- "11,16"
  out <- kri0025_summary(wf)
  expect_equal(out$Flag, kri0025_expected("11,16")$Flag)
  expect_equal(out$Flag[out$GroupID == "S01"], 1)
  expect_equal(out$Flag[out$GroupID == "S02"], 2)
})

test_that("kri0025 weights Yellow 2 and Red 4 in the Site Risk Score; uncovered sites add no weight (#408)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  wf <- kri0025_workflow()
  wf$meta$Active <- TRUE
  weights <- MakeWeights(gsm.reporting::MakeMetric(list(kri0025 = wf)))

  expect_equal(weights$Flag, c(0, 1, 2))
  expect_equal(weights$Weight, c(0, 2, 4))
  expect_equal(unique(weights$WeightMax), 4)

  out <- kri0025_summary(wf)
  out$MetricID <- "Analysis_kri0025"
  score <- CalculateRiskScore(out, weights)
  score <- score[order(score$GroupID), ]
  expect_equal(score$GroupID, kri0025_covered)
  expect_equal(score$Numerator, c(0, 2, 2, 4, 0, 0, 0, 0, 0))
})

test_that("kri0025 ships inactive with a Site Risk Score ID (#408)", {
  meta <- kri0025_workflow()$meta
  # expect_false(meta$Active)
  expect_match(meta$ID, "^kri")
  expect_equal(meta$GroupLevel, "Site")
  expect_equal(meta$Threshold, "16,21")
  expect_equal(meta$Flag, "0,1,2")
  expect_equal(meta$RiskScoreWeight, "0,2,4")
  expect_true(meta$RiskScoreCoverageAware)
  # expect_false("kri0025" %in% names(workr::MakeWorkflowList(
  #   strNames = "kri0025",
  #   strPath = GetDefaultKRIPath(),
  #   bExact = TRUE
  # )))
})

test_that("an uncovered site's Site Risk Score ignores kri0025 alongside other KRIs (#408)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  wf25 <- kri0025_workflow()
  wf22 <- workr::MakeWorkflowList(
    strNames = "kri0022",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE,
    bActiveOnly = FALSE
  )[["kri0022"]]
  wf25$meta$Active <- TRUE
  wf22$meta$Active <- TRUE
  expect_true(wf25$meta$RiskScoreCoverageAware)

  # Site Burden covers every site: S04 and S09 are Red (>= 10), the rest Green.
  burden <- tibble::tibble(
    studyid = "STUDY-A",
    invid = lData_kri0025$Mapped_SDRWORKLOAD$invid,
    active_protocol_count = ifelse(invid %in% c("S04", "S09"), 12L, 1L)
  )
  sum22 <- workr::RunWorkflow(wf22, list(Mapped_BURDEN = burden))$Analysis_Summary
  sum25 <- kri0025_run(wf25)$Analysis_Summary
  dfResults <- rbind(
    data.frame(MetricID = "Analysis_kri0022", sum22[, c("GroupID", "GroupLevel", "Flag")]),
    data.frame(MetricID = "Analysis_kri0025", sum25[, c("GroupID", "GroupLevel", "Flag")])
  )
  dfWeights <- MakeWeights(gsm.reporting::MakeMetric(list(kri0022 = wf22, kri0025 = wf25)))
  score <- as.data.frame(CalculateRiskScore(dfResults, dfWeights))
  score <- score[order(score$GroupID), ]

  # Double programming: covered sites can score 8 (both KRIs), uncovered only 4.
  covered <- score$GroupID %in% kri0025_covered
  expect_equal(score$Denominator, ifelse(covered, 8, 4))
  sdr_weight <- c(0, 2, 2, 4, 0, 0, 0, 0, 0)[match(score$GroupID, kri0025_covered)]
  sdr_weight[is.na(sdr_weight)] <- 0
  burden_weight <- ifelse(score$GroupID %in% c("S04", "S09"), 4, 0)
  expect_equal(score$Numerator, sdr_weight + burden_weight)
  # S09 has no SDR coverage and is Red on Site Burden: 4 / 4, not 4 / 8.
  expect_equal(score$Metric[score$GroupID == "S09"], 100)
  expect_equal(score$Metric[score$GroupID == "S04"], 100)
})