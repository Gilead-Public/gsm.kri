# Each site's SAEs, as late ("Y") / on-time ("N") flags in EDC entry order,
# cover the worked examples and boundaries of the SAE Timeliness analytics
# specification (gsm.roadmap#451). An NA flag is an SAE whose lateness can't
# be assessed (e.g. a missing awareness date): it counts in the denominator
# (every SAE the site reported) but is neither late nor on time. S12 has only
# non-serious AEs.
kri0024_sequences <- list(
  S01 = c("N", "N", "N"), # always on time: Green
  S02 = c("N", "Y"), # single late SAE: Yellow
  S03 = c("Y", "N"), # partial recovery: Yellow
  S04 = c("Y", "N", "N"), # recovered: Green
  S05 = c("Y", "Y", "Y", "N", NA), # recurring; NA is not a recovery: Red
  S06 = c("Y", "Y", "Y", "N", "N"), # recovered from Red: Green
  S07 = c("Y", "Y", "N", "N", "Y"), # relapse, counting every late SAE: Red
  S08 = c("Y", "Y"), # 2 late SAEs is not "more than 2": Yellow
  S09 = c("Y", "Y", "Y"), # 3 late SAEs, none on time after: Red
  S11 = c(NA, NA) # no late SAEs: Green
)

kri0024_data <- function() {
  sae <- do.call(rbind, lapply(names(kri0024_sequences), function(site) {
    flags <- kri0024_sequences[[site]]
    n <- length(flags)
    entry <- as.Date("2026-01-01") + 10 * seq_len(n)
    data.frame(
      subjid = paste0(site, "-P", (seq_len(n) - 1) %% 2 + 1),
      aeser = "Y",
      # Late SAEs were entered 3 days after awareness, on-time ones the same day.
      aest_dt = entry - ifelse(flags %in% "Y", 3, 0),
      mincreated_dts = as.POSIXct(format(entry), tz = "UTC"),
      drv_sae_late_flag = flags,
      stringsAsFactors = FALSE
    )
  }))
  other <- data.frame(
    subjid = c("S01-P1", "S12-P1", "S05-P2"),
    aeser = "N",
    aest_dt = as.Date("2026-01-05"),
    mincreated_dts = as.POSIXct("2026-01-05", tz = "UTC"),
    drv_sae_late_flag = NA_character_,
    stringsAsFactors = FALSE
  )
  ae <- rbind(sae, other)
  # Row order must not matter: the KRI orders SAEs itself.
  ae <- ae[rev(seq_len(nrow(ae))), ]
  ae$studyid <- "STUDY-A"

  sites <- sprintf("S%02d", 1:12)
  subj <- data.frame(
    studyid = "STUDY-A",
    subjid = c(paste0(sites, "-P1"), paste0(sites, "-P2")),
    invid = rep(sites, 2),
    drv_sae_exposure_period = c(rep(365L, 12), rep(NA_integer_, 12)),
    stringsAsFactors = FALSE
  )
  list(Mapped_AE = tibble::as_tibble(ae), Mapped_SUBJ = tibble::as_tibble(subj))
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

kri0024_summary <- function(wf = kri0024_workflow(), lData = kri0024_data()) {
  out <- as.data.frame(kri0024_run(wf, lData)$Analysis_Summary)
  out <- out[order(out$GroupID), ]
  rownames(out) <- NULL
  out
}

# Double programming: the specification's status rules applied one SAE at a
# time to each site's flags in entry order.
kri0024_status_naive <- function(flags) {
  late <- 0
  on_time_since_late <- 0
  for (flag in flags[!is.na(flags)]) {
    if (flag == "Y") {
      late <- late + 1
      on_time_since_late <- 0
    } else {
      on_time_since_late <- on_time_since_late + 1
    }
  }
  if (late > 2 && on_time_since_late <= 1) {
    2
  } else if (late >= 1 && on_time_since_late < 2) {
    1
  } else {
    0
  }
}

kri0024_expected <- function(sequences = kri0024_sequences) {
  data.frame(
    GroupID = names(sequences),
    Numerator = vapply(sequences, function(x) sum(x %in% "Y"), numeric(1)),
    # Every SAE the site reported, assessable or not.
    Denominator = vapply(sequences, length, numeric(1)),
    Flag = vapply(sequences, kri0024_status_naive, numeric(1)),
    row.names = NULL
  )
}

test_that("kri0024 reports one row per site with SAEs: late / total SAEs (#407)", {
  TestAtLogLevel()
  out <- kri0024_summary()
  expected <- kri0024_expected()

  expect_equal(out$GroupID, expected$GroupID)
  expect_true(all(out$GroupLevel == "Site"))
  expect_equal(out$Numerator, expected$Numerator)
  expect_equal(out$Denominator, expected$Denominator)
  expect_equal(out$Metric, expected$Numerator / expected$Denominator)
  # SAEs whose lateness can't be assessed still count as reported SAEs.
  expect_equal(out$Metric[out$GroupID == "S05"], 3 / 5)
  expect_equal(out$Denominator[out$GroupID == "S11"], 2)
})

test_that("kri0024 status flags match an independent derivation at each boundary (#407)", {
  TestAtLogLevel()
  out <- kri0024_summary()
  expected <- kri0024_expected()

  expect_equal(out$Flag, expected$Flag)
  expect_equal(out$Score, expected$Flag)
  expect_equal(
    stats::setNames(out$Flag, out$GroupID),
    c(
      S01 = 0, S02 = 1, S03 = 1, S04 = 0, S05 = 2,
      S06 = 0, S07 = 2, S08 = 1, S09 = 2, S11 = 0
    )
  )
})

test_that("kri0024 orders SAEs by EDC entry date, not awareness date (#407)", {
  TestAtLogLevel()
  lData <- kri0024_data()
  # Awareness order L, O, O (Green); entry order O, O, L (Yellow).
  lData$Mapped_AE <- rbind(
    lData$Mapped_AE,
    tibble::tibble(
      subjid = "S10-P1",
      aeser = "Y",
      aest_dt = as.Date(c("2026-03-01", "2026-03-03", "2026-03-04")),
      mincreated_dts = as.POSIXct(c("2026-03-10", "2026-03-03", "2026-03-04"), tz = "UTC"),
      drv_sae_late_flag = c("Y", "N", "N"),
      studyid = "STUDY-A"
    )
  )
  out <- kri0024_summary(lData = lData)

  expect_equal(out$Flag[out$GroupID == "S10"], 1)
  expect_equal(out$Metric[out$GroupID == "S10"], 1 / 3)
})

test_that("SAEs tied on every ordering key get the same status in any row order (#407)", {
  TestAtLogLevel()
  # One participant's late and on-time SAEs share entry and start dates, then
  # one more on-time SAE follows. Tied late SAEs count as reported last, so
  # the site is Yellow (O, L, O), never Green (L, O, O).
  tied <- tibble::tibble(
    subjid = "S10-P1",
    aeser = "Y",
    aest_dt = as.Date(c("2026-03-01", "2026-03-01", "2026-03-05")),
    mincreated_dts = as.POSIXct(c("2026-03-04", "2026-03-04", "2026-03-05"), tz = "UTC"),
    drv_sae_late_flag = c("Y", "N", "N"),
    studyid = "STUDY-A"
  )
  flags <- vapply(
    list(1:3, c(2, 1, 3), c(3, 2, 1), c(3, 1, 2)),
    function(rows) {
      lData <- kri0024_data()
      lData$Mapped_AE <- rbind(tied[rows, ], lData$Mapped_AE)
      out <- kri0024_summary(lData = lData)
      out$Flag[out$GroupID == "S10"]
    },
    numeric(1)
  )

  expect_equal(flags, rep(kri0024_status_naive(c("N", "Y", "N")), 4))
  expect_equal(flags[[1]], 1)
})

test_that("studies without the flag and sites without SAEs get no kri0024 result (#407)", {
  TestAtLogLevel()
  res <- kri0024_run()
  summary <- as.data.frame(res$Analysis_Summary)

  expect_false("S12" %in% summary$GroupID)
  # Non-serious AEs never count, whatever their flag says.
  lData <- kri0024_data()
  lData$Mapped_AE$drv_sae_late_flag[lData$Mapped_AE$aeser == "N"] <- "Y"
  expect_equal(kri0024_summary(lData = lData), kri0024_summary())

  # A study with no flags at all (no SAE awareness date) produces no rows,
  # rather than counting every site's SAEs as on time.
  lData$Mapped_AE$drv_sae_late_flag <- NA_character_
  expect_equal(nrow(kri0024_run(lData = lData)$Analysis_Summary), 0)

  # Only that study drops out when studies are stacked.
  other <- kri0024_data()$Mapped_AE
  other$studyid <- "STUDY-B"
  other$drv_sae_late_flag <- NA_character_
  lData <- kri0024_data()
  lData$Mapped_AE <- rbind(lData$Mapped_AE, other)
  expect_equal(kri0024_summary(lData = lData), kri0024_summary())
})

test_that("kri0024 derives the status with Detect_LateReportingStatus() and meta cut-offs (#407)", {
  TestAtLogLevel()
  wf <- kri0024_workflow()
  expect_true(
    "gsm.kri::Detect_LateReportingStatus" %in%
      vapply(wf$steps, function(step) step$name, character(1))
  )
  expect_equal(wf$meta$RedLateCount, 2)
  expect_equal(wf$meta$RecoveryCount, 2)

  transformed <- as.data.frame(kri0024_run(wf)$Analysis_Transformed)
  transformed <- transformed[order(transformed$GroupID), ]
  expect_equal(transformed$Status, kri0024_expected()$Flag)
  expect_equal(transformed$LateCount, kri0024_expected()$Numerator)

  # A study can move the cut-offs: Red needs more than 3 late SAEs...
  wf$meta$RedLateCount <- 3
  out <- kri0024_summary(wf)
  expect_equal(
    stats::setNames(out$Flag, out$GroupID),
    c(
      S01 = 0, S02 = 1, S03 = 1, S04 = 0, S05 = 1,
      S06 = 0, S07 = 1, S08 = 1, S09 = 1, S11 = 0
    )
  )

  # ...or 3 on-time SAEs to recover.
  wf <- kri0024_workflow()
  wf$meta$RecoveryCount <- 3
  out <- kri0024_summary(wf)
  expect_equal(out$Flag[out$GroupID %in% c("S04", "S06")], c(1, 2))
})

test_that("kri0024 weights Yellow 2 and Red 4 in the Site Risk Score (#407)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  wf <- kri0024_workflow()
  wf$meta$Active <- TRUE
  weights <- MakeWeights(gsm.reporting::MakeMetric(list(kri0024 = wf)))

  expect_equal(weights$Flag, c(0, 1, 2))
  expect_equal(weights$Weight, c(0, 2, 4))
  expect_equal(unique(weights$WeightMax), 4)

  out <- kri0024_summary(wf)
  out$MetricID <- "Analysis_kri0024"
  score <- CalculateRiskScore(out, weights)
  score <- score[order(score$GroupID), ]
  expect_equal(score$GroupID, kri0024_expected()$GroupID)
  expect_equal(score$Numerator, c(0, 2, 2, 0, 4, 0, 4, 2, 4, 0))
})

test_that("kri0024 ships inactive as a coverage-aware Site Risk Score KRI distinct from kri0002 (#407)", {
  meta <- kri0024_workflow()$meta
  expect_false(meta$Active)
  expect_false(meta$GenerateRiskSignal)
  expect_match(meta$ID, "^kri")
  expect_equal(meta$GroupLevel, "Site")
  expect_equal(meta$Threshold, "1,2")
  expect_equal(meta$Flag, "0,1,2")
  expect_equal(meta$RiskScoreWeight, "0,2,4")
  expect_true(meta$RiskScoreCoverageAware)

  sae_rate <- workr::MakeWorkflowList(
    strNames = "kri0002",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE
  )[["kri0002"]]$meta
  expect_false(meta$Metric == sae_rate$Metric)
  expect_false(meta$Abbreviation == sae_rate$Abbreviation)

  expect_false("kri0024" %in% names(workr::MakeWorkflowList(
    strNames = "kri0024",
    strPath = GetDefaultKRIPath(),
    bExact = TRUE
  )))
})
