# Counts straddle the default 16 / 21 thresholds with and without a planned
# IMV. S09-S11 lack a count or an IMV flag (no product coverage); S12 has none
# pending.
lData_kri0025 <- list(
  Mapped_SDRWORKLOAD = tibble::tibble(
    studyid = "STUDY-A",
    invid = sprintf("S%02d", 1:12),
    pending_sdr_visit_count = c(15L, 16L, 20L, 21L, 15L, 16L, 20L, 21L, NA, 30L, NA, 0L),
    upcoming_imv_flag = c(rep("No", 4), rep("Yes", 4), NA, NA, "No", "No"),
    next_imv_start_date = as.Date(NA),
    as_of_date = as.Date("2026-12-11")
  )
)

kri0025_workflow <- function() {
  workr::MakeWorkflowList(
    strNames = "kri0025",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE,
    bActiveOnly = FALSE
  )[["kri0025"]]
}

kri0025_summary <- function(wf = kri0025_workflow(), lData = lData_kri0025) {
  out <- workr::RunWorkflow(wf, lData)$Analysis_Summary
  out <- as.data.frame(out)
  out <- out[order(out$GroupID), ]
  rownames(out) <- NULL
  out
}

# Double programming: the data specification's status rule (section 1.4.5),
# with the Yellow / Red cut points taken from the Threshold string.
kri0025_expected_flag <- function(count, imv, threshold = "16,21") {
  cuts <- as.numeric(strsplit(threshold, ",")[[1]])
  flag <- rep(0, length(count))
  no_imv <- imv %in% "No"
  flag[no_imv & count >= cuts[1]] <- 1
  flag[no_imv & count >= cuts[2]] <- 2
  flag[is.na(count) | is.na(imv)] <- NA
  flag
}

test_that("kri0025 reports one row per site, gating the pending count on a planned IMV (#408)", {
  TestAtLogLevel()
  out <- kri0025_summary()
  src <- lData_kri0025$Mapped_SDRWORKLOAD

  expect_equal(out$GroupID, src$invid)
  expect_true(all(out$GroupLevel == "Site"))
  expect_equal(out$Numerator, as.numeric(src$pending_sdr_visit_count))
  expect_equal(out$Denominator, rep(1, nrow(out)))
  expected_score <- ifelse(
    is.na(src$upcoming_imv_flag),
    NA,
    ifelse(src$upcoming_imv_flag == "No", src$pending_sdr_visit_count, 0)
  )
  expected_score[is.na(src$pending_sdr_visit_count)] <- NA
  expect_equal(out$Score, as.numeric(expected_score))
})

test_that("kri0025 flags match an independent derivation at each boundary (#408)", {
  TestAtLogLevel()
  out <- kri0025_summary()
  src <- lData_kri0025$Mapped_SDRWORKLOAD
  expect_equal(
    out$Flag,
    kri0025_expected_flag(src$pending_sdr_visit_count, src$upcoming_imv_flag)
  )
  # A planned IMV is always Green, however many visits are pending.
  expect_true(all(out$Flag[src$upcoming_imv_flag %in% "Yes"] == 0))
})

test_that("sites without product coverage keep an NA flag, never 0 (#408)", {
  TestAtLogLevel()
  out <- kri0025_summary()
  expect_true(all(is.na(out$Flag[out$GroupID %in% c("S09", "S10", "S11")])))
  expect_true(all(is.na(out$Score[out$GroupID %in% c("S09", "S10", "S11")])))
  expect_equal(out$Flag[out$GroupID == "S12"], 0)
})

test_that("a per-study Threshold override moves the bands (#408)", {
  TestAtLogLevel()
  wf <- kri0025_workflow()
  wf$meta$Threshold <- "11,16"
  out <- kri0025_summary(wf)
  src <- lData_kri0025$Mapped_SDRWORKLOAD
  expect_equal(
    out$Flag,
    kri0025_expected_flag(src$pending_sdr_visit_count, src$upcoming_imv_flag, "11,16")
  )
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
  score <- suppressWarnings(CalculateRiskScore(out, weights))
  score <- score[order(score$GroupID), ]
  expect_equal(
    score$GroupID,
    c("S01", "S02", "S03", "S04", "S05", "S06", "S07", "S08", "S12")
  )
  expect_equal(score$Numerator, c(0, 2, 2, 4, 0, 0, 0, 0, 0))
})

test_that("kri0025 ships inactive with a Site Risk Score ID (#408)", {
  meta <- kri0025_workflow()$meta
  expect_false(meta$Active)
  expect_match(meta$ID, "^kri")
  expect_equal(meta$GroupLevel, "Site")
  expect_equal(meta$Threshold, "16,21")
  expect_equal(meta$Flag, "0,1,2")
  expect_equal(meta$RiskScoreWeight, "0,2,4")
  expect_false("kri0025" %in% names(workr::MakeWorkflowList(
    strNames = "kri0025",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE
  )))
})
