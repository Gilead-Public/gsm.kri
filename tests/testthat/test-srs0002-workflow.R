test_that("srs0002 workflow consumes persisted KRI and ActionLog domains (#280)", {
  workflow_path <- system.file(
    "workflow",
    "2_metrics",
    "srs0002.yaml",
    package = "gsm.kri"
  )
  expect_true(nzchar(workflow_path))
  workflow <- yaml::read_yaml(workflow_path)

  expect_setequal(names(workflow$spec), c("Analysis_Summary", "Reporting_ActionLog"))
  expect_equal(workflow$meta$ActionWindowDays, 90)
  expect_identical(workflow$meta$ActionHistoryComplete, FALSE)
  expect_true("ActionAsOfDate" %in% names(workflow$meta))
  expect_true("ActionExtractionDate" %in% names(workflow$meta))
  # Unset dates are "" rather than null: MakeMetric() tabulates every meta value.
  expect_identical(workflow$meta$ActionAsOfDate, "")
  expect_identical(workflow$meta$ActionExtractionDate, "")
  expect_equal(workflow$meta$Metric, "Adjusted Site Risk Score")
  expect_true(workflow$meta$UseSnapshotDate)
  expect_true(workflow$meta$ScoreSnapshotNoAction)
  expect_equal(workflow$meta$ActionPolicy, "disposition")
  expect_equal(length(workflow$steps), 5L)
  expect_equal(workflow$steps[[5]]$name, "gsm.kri::Analyze_ActionRiskScore")
  skip_if_not_installed("gsm.reporting")
  dfMetrics <- gsm.reporting::MakeMetric(list(srs0002 = workflow))
  expect_equal(dfMetrics$MetricID, "Analysis_srs0002")
})

test_that("srs0002 workflow produces canonical action-weighted rows (#280)", {
  TestAtLogLevel()
  workflow <- yaml::read_yaml(system.file(
    "workflow",
    "2_metrics",
    "srs0002.yaml",
    package = "gsm.kri"
  ))
  results <- data.frame(
    StudyID = "AA-AA-000-0000",
    SnapshotDate = as.Date("2025-02-28"),
    GroupLevel = "Site",
    GroupID = "1001",
    MetricID = c("Analysis_kri0001", "Analysis_kri0002"),
    Flag = 1,
    stringsAsFactors = FALSE
  )
  action_log <- data.frame(
    StudyID = results$StudyID,
    SnapshotDate = results$SnapshotDate,
    GroupLevel = results$GroupLevel,
    GroupID = results$GroupID,
    MetricID = results$MetricID,
    State = c("No Action", "Open Action"),
    ExtractionDate = results$SnapshotDate,
    stringsAsFactors = FALSE
  )
  action_log$ActionedDate <- as.Date(c("2025-02-28", NA))
  action_log$ActionedDateSource <- c("Monitoring decision", NA_character_)
  action_log$ActionedFlag <- c(1, NA_real_)
  action_log$ActionScope <- c("SiteMetric", NA_character_)
  workflow$meta$ActionHistoryComplete <- TRUE
  metrics <- data.frame(
    MetricID = results$MetricID,
    Flag = "1",
    RiskScoreWeight = c("4", "8"),
    stringsAsFactors = FALSE
  )

  testthat::local_mocked_bindings(
    MakeWorkflowList = function(...) list(),
    .package = "workr"
  )
  testthat::local_mocked_bindings(
    MakeMetric = function(...) metrics,
    .package = "gsm.reporting"
  )
  output <- workr::RunWorkflow(
    workflow,
    lData = list(
      Analysis_Summary = results,
      Reporting_ActionLog = action_log
    )
  )

  expect_named(output, c("Analysis_Summary", "Analysis_ActionRiskScoreDetail"))
  expect_named(output$Analysis_Summary, c(
    "GroupLevel", "GroupID", "MetricID", "Numerator", "Denominator",
    "Metric", "Score", "Flag"
  ))
  expect_equal(output$Analysis_Summary$MetricID, "Analysis_srs0002")
  expect_equal(output$Analysis_Summary$Numerator, 8)
  expect_equal(output$Analysis_Summary$Denominator, 12)
  expect_equal(nrow(output$Analysis_ActionRiskScoreDetail), 2)
  expect_equal(output$Analysis_ActionRiskScoreDetail$RecentlyAddressed, c(TRUE, FALSE))

  workflow$meta$ActionExtractionDate <- "2025-03-07"
  action_log$ExtractionDate <- as.Date("2025-03-07")
  frozen <- workr::RunWorkflow(
    workflow,
    lData = list(Analysis_Summary = results, Reporting_ActionLog = action_log)
  )
  expect_equal(frozen$Analysis_Summary$Numerator, 8)
  missing <- workr::RunWorkflow(
    workflow,
    lData = list(Analysis_Summary = results, Reporting_ActionLog = action_log[0, ])
  )
  expect_equal(missing$Analysis_Summary$Numerator, 12)

  action_log$ActionedDate <- NULL
  action_log$ActionedDateSource <- NULL
  action_log$ActionedFlag <- NULL
  action_log$ActionScope <- NULL
  workflow$meta$ActionHistoryComplete <- FALSE
  snapshot <- workr::RunWorkflow(workflow, lData = list(Analysis_Summary = results,
    Reporting_ActionLog = action_log))
  expect_equal(snapshot$Analysis_Summary$Numerator, 8)
  expect_true(all(snapshot$Analysis_ActionRiskScoreDetail$ActionDateIsProxy))
  workflow$meta$ScoreSnapshotNoAction <- FALSE
  display_only <- workr::RunWorkflow(workflow, lData = list(Analysis_Summary = results,
    Reporting_ActionLog = action_log))
  expect_equal(display_only$Analysis_Summary$Numerator, 12)
})