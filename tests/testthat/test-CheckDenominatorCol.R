denominator_subj <- function() {
  data.frame(
    subjid = c("S1", "S2", "S3"),
    timeonstudy = c(100L, 50L, 20L),
    drv_time_on_treatment = c(80L, NA, 10L),
    drv_flag = c("Y", "N", "Y"),
    stringsAsFactors = FALSE
  )
}

ae_allowed <- c("timeonstudy", "drv_time_on_study", "drv_time_on_treatment")

test_that("CheckDenominatorCol returns an allowed, declared and present column (#395)", {
  expect_identical(
    CheckDenominatorCol(
      "drv_time_on_treatment",
      vAllowedCols = ae_allowed,
      dfDenominator = denominator_subj(),
      strDenominatorLabel = "Days on Treatment",
      lSpec = list(Mapped_SUBJ = list(drv_time_on_treatment = list(type = "integer")))
    ),
    "drv_time_on_treatment"
  )
})

test_that("CheckDenominatorCol rejects a column the metric does not allow (#395)", {
  expect_error(
    CheckDenominatorCol(
      "drv_sae_exposure_period",
      vAllowedCols = ae_allowed,
      dfDenominator = denominator_subj()
    ),
    "not allowed for this metric"
  )
})

test_that("CheckDenominatorCol requires a single, non-missing column name (#395)", {
  for (bad in list(NULL, NA_character_, "", c("timeonstudy", "drv_time_on_study"), 1L)) {
    expect_error(
      CheckDenominatorCol(bad, ae_allowed, denominator_subj()),
      "must be a single column name"
    )
  }
})

test_that("CheckDenominatorCol requires the column in the spec only when a spec is given (#395)", {
  expect_error(
    CheckDenominatorCol(
      "drv_time_on_treatment",
      ae_allowed,
      denominator_subj(),
      lSpec = list(Mapped_SUBJ = list(timeonstudy = list(type = "integer")))
    ),
    "not declared in the"
  )
  expect_identical(
    CheckDenominatorCol("drv_time_on_treatment", ae_allowed, denominator_subj()),
    "drv_time_on_treatment"
  )
})

test_that("CheckDenominatorCol uses strDomain to find the spec (#395)", {
  expect_identical(
    CheckDenominatorCol(
      "timeonstudy",
      ae_allowed,
      denominator_subj(),
      lSpec = list(Temp_SUBJ = list(timeonstudy = list(type = "integer"))),
      strDomain = "Temp_SUBJ"
    ),
    "timeonstudy"
  )
})

test_that("CheckDenominatorCol rejects a column missing from the data or not numeric (#395)", {
  expect_error(
    CheckDenominatorCol("drv_time_on_study", ae_allowed, denominator_subj()),
    "is missing from"
  )
  expect_error(
    CheckDenominatorCol("drv_flag", "drv_flag", denominator_subj()),
    "must be numeric"
  )
})

test_that("CheckDenominatorCol requires the standard Denominator label for known columns (#395)", {
  expect_error(
    CheckDenominatorCol(
      "drv_time_on_treatment",
      ae_allowed,
      denominator_subj(),
      strDenominatorLabel = "Days on Study"
    ),
    "does not match denominator column"
  )
  expect_identical(
    CheckDenominatorCol("timeonstudy", ae_allowed, denominator_subj(), "Days on Study"),
    "timeonstudy"
  )
  # Columns without a standard label accept any label.
  subj <- denominator_subj()
  subj$exposure <- c(1, 2, 3)
  expect_identical(
    CheckDenominatorCol("exposure", "exposure", subj, "Custom Exposure"),
    "exposure"
  )
})
