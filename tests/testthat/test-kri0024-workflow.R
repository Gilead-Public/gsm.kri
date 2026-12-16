kri0024_data <- function() {
  flags <- list(
    S01 = c("N", "N", "N"),
    S02 = c("Y", "N", NA),
    S03 = c("Y", "Y", "Y", "Y"),
    S04 = c(NA, NA)
  )
  ae <- do.call(rbind, lapply(names(flags), function(site) {
    data.frame(
      studyid = "STUDY-A",
      subjid = paste0(site, "-P1"),
      aeser = "Y",
      drv_sae_late_flag = flags[[site]],
      aest_dt = as.Date("2024-01-01") + seq_along(flags[[site]]) * 120,
      stringsAsFactors = FALSE
    )
  }))
  other <- data.frame(
    studyid = "STUDY-A",
    subjid = c("S01-P1", "S05-P1"),
    aeser = "N",
    drv_sae_late_flag = "Y",
    aest_dt = as.Date("2026-01-01"),
    stringsAsFactors = FALSE
  )
  subjects <- data.frame(
    studyid = "STUDY-A",
    subjid = paste0(sprintf("S%02d", 1:5), "-P1"),
    invid = sprintf("S%02d", 1:5),
    drv_sae_exposure_period = 365L,
    stringsAsFactors = FALSE
  )
  list(Mapped_AE = rbind(ae, other), Mapped_SUBJ = subjects)
}

kri0024_workflow <- function() {
  workr::MakeWorkflowList(
    strNames = "kri0024",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE,
    bActiveOnly = FALSE
  )[["kri0024"]]
}

kri0024_run <- function(wf = kri0024_workflow(), lData = kri0024_data()) {
  workr::RunWorkflow(wf, lData)
}

kri0024_sorted <- function(df) {
  df <- as.data.frame(df)
  df <- df[order(df$GroupID), ]
  rownames(df) <- NULL
  df
}

test_that("kri0024 counts late SAEs over all SAEs without a date window (#407)", {
  TestAtLogLevel()
  out <- kri0024_sorted(kri0024_run()$Analysis_Transformed)
  expect_equal(out$GroupID, sprintf("S%02d", 1:4))
  expect_equal(out$Numerator, c(0, 1, 4, 0))
  expect_equal(out$Denominator, c(3, 3, 4, 2))
  expect_equal(out$Metric, c(0, 1 / 3, 1, 0))
  expect_true(all(out$GroupLevel == "Site"))

  data <- kri0024_data()
  data$Mapped_AE$aest_dt <- as.Date("1990-01-01")
  expect_equal(kri0024_sorted(kri0024_run(lData = data)$Analysis_Transformed), out)
  data$Mapped_AE <- data$Mapped_AE[rev(seq_len(nrow(data$Mapped_AE))), ]
  expect_equal(kri0024_sorted(kri0024_run(lData = data)$Analysis_Transformed), out)
})

test_that("kri0024 computes binary adjusted z-scores and upper-tail flags (#407)", {
  TestAtLogLevel()
  wf <- kri0024_workflow()
  wf$meta$Threshold <- "0.1,1"
  result <- kri0024_run(wf)
  analyzed <- kri0024_sorted(result$Analysis_Analyzed)
  flagged <- kri0024_sorted(result$Analysis_Flagged)

  p <- sum(analyzed$Numerator) / sum(analyzed$Denominator)
  z <- (analyzed$Metric - p) / sqrt(p * (1 - p) / analyzed$Denominator)
  phi <- mean(z^2)
  expected <- z / sqrt(phi)
  expect_equal(analyzed$OverallMetric, rep(p, nrow(analyzed)))
  expect_equal(analyzed$Factor, rep(phi, nrow(analyzed)))
  expect_equal(analyzed$Score, expected)
  expect_equal(flagged$Flag[1:3], ifelse(expected[1:3] >= 1, 2, ifelse(expected[1:3] >= 0.1, 1, 0)))
  expect_equal(flagged$Weight[1:3], c(0, 0, 4))
  expect_true(is.na(flagged$Score[4]))
  expect_true(is.na(flagged$Flag[4]))
})

test_that("kri0024 accrual threshold is inclusive and configurable (#407)", {
  TestAtLogLevel()
  wf <- kri0024_workflow()
  out <- kri0024_sorted(kri0024_run(wf)$Analysis_Flagged)
  expect_true(all(!is.na(out$Flag[out$Denominator >= 3])))
  expect_true(all(is.na(out$Flag[out$Denominator < 3])))
  wf$meta$AccrualThreshold <- 2
  out <- kri0024_sorted(kri0024_run(wf)$Analysis_Flagged)
  expect_false(is.na(out$Flag[out$GroupID == "S04"]))
})

test_that("kri0024 thresholds and weights apply at z-score boundaries (#407)", {
  TestAtLogLevel()
  wf <- kri0024_workflow()
  analyzed <- kri0024_sorted(kri0024_run(wf)$Analysis_Analyzed)
  analyzed$Score <- c(1.999, 2, 2.999, 3)
  analyzed$Denominator <- 3
  flagged <- gsm.core::Flag_NormalApprox(
    analyzed,
    vThreshold = gsm.core::ParseThreshold(wf$meta$Threshold),
    vFlag = gsm.core::ParseThreshold(wf$meta$Flag, bSort = FALSE),
    vRiskScoreWeight = gsm.core::ParseThreshold(wf$meta$RiskScoreWeight, bSort = FALSE),
    nAccrualThreshold = wf$meta$AccrualThreshold,
    strAccrualMetric = wf$meta$AccrualMetric
  )
  flagged <- kri0024_sorted(flagged)
  expect_equal(flagged$Flag, c(0, 1, 1, 2))
  expect_equal(flagged$Weight, c(0, 2, 2, 4))
})

test_that("kri0024 integrates its weights into the Site Risk Score (#407)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  wf <- kri0024_workflow()
  wf$meta$Active <- TRUE
  wf$meta$Threshold <- "0.1,1"
  weights <- MakeWeights(gsm.reporting::MakeMetric(list(kri0024 = wf)))
  expect_equal(weights$Flag, c(0, 1, 2))
  expect_equal(weights$Weight, c(0, 2, 4))
  expect_true(all(weights$CoverageAware))

  out <- as.data.frame(kri0024_run(wf)$Analysis_Summary)
  out <- out[!is.na(out$Flag), ]
  out$MetricID <- "Analysis_kri0024"
  score <- kri0024_sorted(CalculateRiskScore(out, weights))
  expect_equal(score$GroupID, c("S01", "S02", "S03"))
  expect_equal(score$Numerator, c(0, 0, 4))
  expect_equal(score$Denominator, c(4, 4, 4))
})

test_that("uniform late or on-time outcomes have finite zero scores (#407)", {
  TestAtLogLevel()
  for (flag in c("Y", "N")) {
    data <- kri0024_data()
    data$Mapped_AE$drv_sae_late_flag[data$Mapped_AE$aeser == "Y"] <- flag
    analyzed <- kri0024_run(lData = data)$Analysis_Analyzed
    expect_true(all(is.finite(analyzed$Score)))
    expect_true(all(analyzed$Score == 0))
  }
})

test_that("unassessable studies and sites without SAEs have no result (#407)", {
  TestAtLogLevel()
  data <- kri0024_data()
  original <- kri0024_sorted(kri0024_run(lData = data)$Analysis_Transformed)
  expect_false("S05" %in% original$GroupID)
  data$Mapped_AE$drv_sae_late_flag <- NA_character_
  expect_equal(nrow(kri0024_run(lData = data)$Analysis_Summary), 0)

  data <- kri0024_data()
  other_ae <- data$Mapped_AE
  other_ae$studyid <- "STUDY-B"
  other_ae$subjid <- paste0("B-", other_ae$subjid)
  other_ae$drv_sae_late_flag <- NA_character_
  other_subjects <- data$Mapped_SUBJ
  other_subjects$studyid <- "STUDY-B"
  other_subjects$subjid <- paste0("B-", other_subjects$subjid)
  other_subjects$invid <- paste0("B-", other_subjects$invid)
  data$Mapped_AE <- rbind(data$Mapped_AE, other_ae)
  data$Mapped_SUBJ <- rbind(data$Mapped_SUBJ, other_subjects)
  expect_equal(kri0024_sorted(kri0024_run(lData = data)$Analysis_Transformed), original)
})

test_that("kri0024 configuration is inactive, coverage-aware and internally consistent (#407)", {
  wf <- kri0024_workflow()
  meta <- wf$meta
  expect_false(meta$Active)
  expect_false(meta$GenerateRiskSignal)
  expect_true(meta$RiskScoreCoverageAware)
  expect_equal(meta$AnalysisType, "binary")
  expect_equal(meta$Threshold, "2,3")
  expect_equal(meta$Flag, "0,1,2")
  expect_equal(meta$RiskScoreWeight, "0,2,4")
  expect_equal(meta$AccrualThreshold, 3)
  expect_equal(meta$AccrualMetric, "Denominator")
  steps <- vapply(wf$steps, function(step) step$name, character(1))
  expect_true(all(c("gsm.core::Analyze_NormalApprox", "gsm.core::Flag_NormalApprox") %in% steps))
  expect_false("gsm.kri::Detect_LateReportingStatus" %in% steps)
  expect_equal(length(strsplit(meta$Flag, ",")[[1]]), length(strsplit(meta$Threshold, ",")[[1]]) + 1)
  expect_equal(length(strsplit(meta$Flag, ",")[[1]]), length(strsplit(meta$RiskScoreWeight, ",")[[1]]))
})
