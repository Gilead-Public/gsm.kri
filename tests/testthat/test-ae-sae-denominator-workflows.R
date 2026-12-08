# Standard labels, restated here so the tests double-program the mapping.
rate_labels <- c(
  timeonstudy = "Days on Study",
  drv_time_on_study = "Days on Study",
  drv_time_on_treatment = "Days on Treatment",
  drv_sae_exposure_period = "Days in SAE Exposure Period"
)
ae_cols <- c("timeonstudy", "drv_time_on_study", "drv_time_on_treatment")
sae_cols <- c(ae_cols, "drv_sae_exposure_period")
rate_metrics <- list(
  kri0001 = list(cols = ae_cols, group = "invid", serious = FALSE),
  cou0001 = list(cols = ae_cols, group = "country", serious = FALSE),
  kri0002 = list(cols = sae_cols, group = "invid", serious = TRUE),
  cou0002 = list(cols = sae_cols, group = "country", serious = TRUE)
)

rate_fixture <- function() {
  subj <- data.frame(
    studyid = "S",
    subjid = paste0("S", 1:9),
    invid = rep(c("I1", "I2", "I3"), each = 3),
    country = c("US", "US", "US", "US", "CA", "CA", "CA", "CA", "CA"),
    timeonstudy = c(100L, 200L, 150L, 120L, 90L, 60L, 300L, 250L, 30L),
    drv_time_on_study = c(101L, 201L, 151L, 121L, 91L, 61L, 301L, 251L, 31L),
    # S3 never dosed.
    drv_time_on_treatment = c(80L, 150L, NA, 100L, 85L, 40L, 280L, 200L, 10L),
    drv_sae_exposure_period = c(110L, 215L, 160L, 130L, 100L, 70L, 320L, 260L, 40L),
    stringsAsFactors = FALSE
  )
  ae <- data.frame(
    subjid = c("S1", "S1", "S2", "S3", "S4", "S5", "S5", "S5", "S7", "S8", "S9"),
    aeser = c("Y", "N", "N", "Y", "N", "Y", "N", "N", "Y", "N", "N"),
    stringsAsFactors = FALSE
  )
  list(Mapped_SUBJ = subj, Mapped_AE = ae)
}

rate_workflows <- function(strIDs) {
  workr::MakeWorkflowList(
    strNames = strIDs,
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri")
  )[strIDs]
}

select_denominator <- function(wf, strCol, strLabel = rate_labels[[strCol]], bDeclare = TRUE) {
  wf$meta$DenominatorCol <- strCol
  wf$meta$Denominator <- strLabel
  if (bDeclare) {
    wf$spec$Mapped_SUBJ[[strCol]] <- list(type = "integer")
  }
  wf
}

run_rate <- function(strID, strCol = NULL, ..., lData = rate_fixture()) {
  wf <- rate_workflows(strID)
  if (!is.null(strCol)) {
    wf[[strID]] <- select_denominator(wf[[strID]], strCol, ...)
  }
  workr::RunWorkflows(wf, lData)[[paste0("Analysis_", strID)]]
}

# The workflow as released before #395: no check step, timeonstudy hard-coded.
run_legacy_rate <- function(strID, lData = rate_fixture()) {
  wf <- rate_workflows(strID)
  steps <- purrr::discard(wf[[strID]]$steps, ~ .x$name == "gsm.kri::CheckDenominatorCol")
  wf[[strID]]$steps <- purrr::map(steps, function(step) {
    if (step$name == "gsm.core::Input_Rate") {
      step$params$strDenominatorCol <- "timeonstudy"
    }
    step
  })
  wf[[strID]]$meta$DenominatorCol <- NULL
  workr::RunWorkflows(wf, lData)[[paste0("Analysis_", strID)]]
}

# Double programming: AEs counted per group over the selected exposure days;
# a never-dosed subject contributes no days but keeps their events.
expected_rate <- function(lData, strCol, strGroup, bSerious) {
  subj <- lData$Mapped_SUBJ
  ae <- lData$Mapped_AE
  if (bSerious) {
    ae <- ae[ae$aeser == "Y", ]
  }
  events <- as.numeric(table(factor(ae$subjid, levels = subj$subjid)))
  numerator <- tapply(events, subj[[strGroup]], sum)
  denominator <- tapply(subj[[strCol]], subj[[strGroup]], sum, na.rm = TRUE)
  out <- data.frame(
    GroupID = names(numerator),
    Numerator = as.numeric(numerator),
    Denominator = as.numeric(denominator[names(numerator)]),
    stringsAsFactors = FALSE
  )
  out$Metric <- out$Numerator / out$Denominator
  out[order(out$GroupID), ]
}

observed_rate <- function(res) {
  out <- as.data.frame(res$Analysis_Transformed)[
    c("GroupID", "Numerator", "Denominator", "Metric")
  ]
  out[order(out$GroupID), ]
}

test_that("the AE / SAE Rate workflows default to timeonstudy with the allowed options per metric (#395)", {
  for (strID in names(rate_metrics)) {
    wf <- rate_workflows(strID)[[strID]]
    check <- purrr::keep(wf$steps, ~ .x$name == "gsm.kri::CheckDenominatorCol")

    expect_identical(wf$meta$DenominatorCol, "timeonstudy", label = strID)
    expect_identical(wf$meta$Denominator, "Days on Study", label = strID)
    expect_true("timeonstudy" %in% names(wf$spec$Mapped_SUBJ), label = strID)
    expect_length(check, 1)
    expect_identical(check[[1]]$params$vAllowedCols, rate_metrics[[strID]]$cols, label = strID)
  }
})

test_that("with the default DenominatorCol the four workflows match the pre-#395 release (#395)", {
  TestAtLogLevel()
  for (strID in names(rate_metrics)) {
    expect_identical(run_rate(strID), run_legacy_rate(strID), label = strID)
  }
})

test_that("each allowed denominator matches a hand calculation and leaves the numerator unchanged (#395)", {
  TestAtLogLevel()
  lData <- rate_fixture()
  for (strID in names(rate_metrics)) {
    metric <- rate_metrics[[strID]]
    for (strCol in metric$cols) {
      res <- run_rate(strID, strCol, lData = lData)
      expect_equal(
        observed_rate(res),
        expected_rate(lData, strCol, metric$group, metric$serious),
        ignore_attr = TRUE,
        label = paste(strID, strCol)
      )
    }
  }
})

test_that("a disallowed, undeclared, missing or mislabelled denominator fails informatively (#395)", {
  TestAtLogLevel()
  expect_error(run_rate("kri0001", "drv_sae_exposure_period"), "not allowed for this metric")
  expect_error(run_rate("cou0001", "drv_sae_exposure_period"), "not allowed for this metric")
  expect_error(run_rate("kri0002", "timeontreatment", strLabel = "Days on Treatment"), "not allowed")
  expect_error(
    run_rate("kri0002", "drv_time_on_treatment", bDeclare = FALSE),
    "not declared in the"
  )
  lData <- rate_fixture()
  lData$Mapped_SUBJ$drv_time_on_treatment <- NULL
  expect_error(run_rate("cou0002", "drv_time_on_treatment", lData = lData), "is missing from")
  expect_error(
    run_rate("kri0002", "drv_sae_exposure_period", strLabel = "Days on Study"),
    "does not match denominator column"
  )
})

test_that("Reporting_Metrics carries the selected Denominator label and column (#395)", {
  skip_if_not_installed("gsm.reporting")
  wf <- rate_workflows(c("kri0001", "kri0002"))
  wf$kri0002 <- select_denominator(wf$kri0002, "drv_sae_exposure_period")
  dfMetrics <- gsm.reporting::MakeMetric(wf)

  expect_identical(dfMetrics$Denominator, c("Days on Study", "Days in SAE Exposure Period"))
  expect_identical(dfMetrics$DenominatorCol, c("timeonstudy", "drv_sae_exposure_period"))
})

test_that("the Site Risk Score runs for every denominator selection (#395)", {
  skip_if_not_installed("gsm.reporting")
  TestAtLogLevel()
  for (strCol in ae_cols) {
    wf <- rate_workflows(c("kri0001", "kri0002", "srs0001"))
    wf$kri0001 <- select_denominator(wf$kri0001, strCol)
    wf$kri0002 <- select_denominator(wf$kri0002, strCol)
    res <- suppressWarnings(workr::RunWorkflows(
      wf,
      c(rate_fixture(), list(lWorkflows = wf))
    ))
    summary <- res$Analysis_srs0001$Analysis_Summary

    expect_s3_class(summary, "data.frame")
    expect_setequal(summary$GroupID, c("I1", "I2", "I3"))
  }
})
