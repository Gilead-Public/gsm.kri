# Detect_LateReportingStatus() derives the SAE Timeliness site status
# (Gilead-BioStats/gsm.roadmap#451) from each group's late / on-time flags in
# reporting order.

lrs_subjects <- function(sites = sprintf("S%02d", 1:3)) {
  data.frame(
    subjid = c(paste0(sites, "-P1"), paste0(sites, "-P2")),
    invid = rep(sites, 2),
    stringsAsFactors = FALSE
  )
}

# One record per flag for `site`, 10 days apart, alternating participants.
lrs_records <- function(site, flags, start = as.Date("2026-01-01")) {
  n <- length(flags)
  data.frame(
    subjid = paste0(site, "-P", (seq_len(n) - 1) %% 2 + 1),
    drv_sae_late_flag = flags,
    mincreated_dts = as.POSIXct(format(start + 10 * seq_len(n)), tz = "UTC"),
    aest_dt = start + 10 * seq_len(n) - ifelse(flags %in% "Y", 3, 0),
    stringsAsFactors = FALSE
  )
}

lrs_status <- function(sequences, ...) {
  dfRecords <- do.call(rbind, Map(lrs_records, names(sequences), sequences))
  # Row order must not matter.
  dfRecords <- dfRecords[rev(seq_len(nrow(dfRecords))), ]
  Detect_LateReportingStatus(dfRecords, lrs_subjects(names(sequences)), ...)
}

# Double programming: the status rules applied one record at a time, written
# from the analytics specification rather than from the function.
lrs_status_naive <- function(flags, nRedLateCount = 2, nRecoveryCount = 2) {
  late <- 0
  on_time_since_late <- 0
  for (flag in flags[flags %in% c("Y", "N")]) {
    if (flag == "Y") {
      late <- late + 1
      on_time_since_late <- 0
    } else {
      on_time_since_late <- on_time_since_late + 1
    }
  }
  if (late > nRedLateCount && on_time_since_late < nRecoveryCount) {
    2L
  } else if (late >= 1 && on_time_since_late < nRecoveryCount) {
    1L
  } else {
    0L
  }
}

test_that("the analytics specification's worked examples get the listed status (#407)", {
  sequences <- list(
    S01 = c("N", "N", "N"), # always on time: Green
    S02 = c("N", "Y"), # single late SAE: Yellow
    S03 = c("Y", "N"), # partial recovery: Yellow
    S04 = c("Y", "N", "N"), # recovered: Green
    S05 = c("Y", "Y", "Y", "N"), # recurring late reporting: Red
    S06 = c("Y", "Y", "Y", "N", "N"), # recovered from Red: Green
    S07 = c("Y", "Y", "N", "N", "Y"), # relapse, counting every late SAE: Red
    S08 = c("Y", "Y"), # 2 late is not "more than 2": Yellow
    S09 = c("Y", "Y", "Y") # 3 late, none on time after: Red
  )
  res <- lrs_status(sequences)

  expect_s3_class(res, "data.frame")
  expect_named(res, c("GroupID", "LateCount", "OnTimeAfterLastLate", "Status"))
  expect_identical(res$GroupID, names(sequences))
  expect_identical(
    res$Status,
    c(0L, 1L, 1L, 0L, 2L, 0L, 2L, 1L, 2L)
  )
  expect_identical(res$LateCount, c(0L, 1L, 1L, 1L, 3L, 3L, 3L, 2L, 3L))
  expect_identical(
    res$OnTimeAfterLastLate,
    c(3L, 0L, 1L, 2L, 1L, 2L, 0L, 0L, 0L)
  )
})

test_that("statuses match an independent derivation on random sequences (#407)", {
  set.seed(407)
  sites <- sprintf("S%03d", 1:300)
  sequences <- stats::setNames(
    lapply(sites, function(site) {
      sample(c("Y", "N", NA), sample(1:9, 1), replace = TRUE, prob = c(0.35, 0.55, 0.1))
    }),
    sites
  )
  res <- lrs_status(sequences)

  expect_identical(res$GroupID, sites)
  expect_identical(
    res$Status,
    unname(vapply(sequences, lrs_status_naive, integer(1)))
  )
  expect_true(all(c(0L, 1L, 2L) %in% res$Status))
})

test_that("records are ordered by strOrderCol, then late records last within ties (#407)", {
  # By awareness date the site is L, O, O (Green); by entry date O, O, L.
  dfRecords <- data.frame(
    subjid = "S01-P1",
    drv_sae_late_flag = c("Y", "N", "N"),
    mincreated_dts = as.POSIXct(c("2026-03-10", "2026-03-03", "2026-03-04"), tz = "UTC"),
    aest_dt = as.Date(c("2026-03-01", "2026-03-03", "2026-03-04")),
    stringsAsFactors = FALSE
  )
  subj <- lrs_subjects("S01")
  expect_identical(Detect_LateReportingStatus(dfRecords, subj)$Status, 1L)
  expect_identical(
    Detect_LateReportingStatus(dfRecords, subj, strOrderCol = "aest_dt")$Status,
    0L
  )

  # A late and an on-time record tied on every key, then an on-time record:
  # O, L, O (Yellow) in every row order, never L, O, O (Green).
  tied <- data.frame(
    subjid = "S01-P1",
    drv_sae_late_flag = c("Y", "N", "N"),
    mincreated_dts = as.POSIXct(c("2026-03-04", "2026-03-04", "2026-03-05"), tz = "UTC"),
    aest_dt = as.Date(c("2026-03-01", "2026-03-01", "2026-03-05")),
    stringsAsFactors = FALSE
  )
  for (rows in list(1:3, c(2, 1, 3), c(3, 2, 1), c(3, 1, 2))) {
    res <- Detect_LateReportingStatus(tied[rows, ], subj)
    expect_identical(res$Status, 1L)
    expect_identical(res$OnTimeAfterLastLate, 1L)
  }
})

test_that("later order columns break ties on earlier ones (#407)", {
  dfRecords <- data.frame(
    subjid = c("S01-P2", "S01-P1", "S01-P1"),
    drv_sae_late_flag = c("N", "Y", "N"),
    mincreated_dts = as.POSIXct("2026-03-04", tz = "UTC"),
    aest_dt = as.Date(c("2026-03-01", "2026-03-02", "2026-03-03")),
    stringsAsFactors = FALSE
  )
  subj <- lrs_subjects("S01")
  # Entry date ties; awareness date gives O, L, O: Yellow.
  expect_identical(Detect_LateReportingStatus(dfRecords, subj)$Status, 1L)
  # Ordering by participant first gives L, O (P1) then O (P2): Green.
  expect_identical(
    Detect_LateReportingStatus(dfRecords, subj, strOrderCol = c("subjid", "aest_dt"))$Status,
    0L
  )
})

test_that("records whose flag is neither late nor on time are skipped (#407)", {
  res <- lrs_status(list(
    S01 = c("Y", "Y", "Y", "N", NA), # NA is no recovery: still Red
    S02 = c("Y", "N", "U", "N"), # unrecognised value is skipped: Green
    S03 = c(NA, NA) # nothing assessable: Green, with a row
  ))

  expect_identical(res$Status, c(2L, 0L, 0L))
  expect_identical(res$LateCount, c(3L, 1L, 0L))
  expect_identical(res$OnTimeAfterLastLate, c(1L, 2L, 0L))
})

test_that("groups come from dfSubjects; unmatched records and groups without records drop out (#407)", {
  dfRecords <- rbind(
    lrs_records("S01", c("Y", "N")),
    lrs_records("S99", c("Y", "Y", "Y"))
  )
  # A stale group column on the records is ignored in favour of dfSubjects.
  dfRecords$invid <- "WRONG"
  subj <- lrs_subjects(c("S01", "S02"))
  subj$invid[subj$subjid == "S01-P2"] <- NA
  res <- Detect_LateReportingStatus(dfRecords, subj)

  # S99's participants aren't in dfSubjects, S01-P2 has no site, and S02 has
  # no records.
  expect_identical(res$GroupID, "S01")
  expect_identical(res$LateCount, 1L)
  expect_identical(res$Status, 1L)
})

test_that("the Red and recovery cut-offs are configurable (#407)", {
  sequences <- list(
    S01 = c("Y", "Y", "Y"),
    S02 = c("Y", "Y", "Y", "Y"),
    S03 = c("Y", "N", "N"),
    S04 = c("Y", "N", "N", "N")
  )
  res <- lrs_status(sequences, nRedLateCount = 3, nRecoveryCount = 3)
  expect_identical(
    res$Status,
    unname(vapply(sequences, lrs_status_naive, integer(1), nRedLateCount = 3, nRecoveryCount = 3))
  )
  expect_identical(res$Status, c(1L, 2L, 1L, 0L))

  # 0 makes any late record Red while it is recent.
  expect_identical(lrs_status(list(S01 = "Y"), nRedLateCount = 0)$Status, 2L)
})

test_that("custom flag columns and values are supported (#407)", {
  dfRecords <- lrs_records("S01", c("Y", "Y", "Y", "N"))
  dfRecords$late <- ifelse(dfRecords$drv_sae_late_flag == "Y", "Late", "On time")
  dfRecords$drv_sae_late_flag <- NULL
  res <- Detect_LateReportingStatus(
    dfRecords,
    lrs_subjects("S01"),
    strFlagCol = "late",
    strLateValue = "Late",
    strOnTimeValue = "On time"
  )

  expect_identical(res$Status, 2L)
})

test_that("empty input returns a typed zero-row data frame (#407)", {
  res <- Detect_LateReportingStatus(lrs_records("S01", "Y")[0, ], lrs_subjects("S01"))

  expect_identical(nrow(res), 0L)
  expect_named(res, c("GroupID", "LateCount", "OnTimeAfterLastLate", "Status"))
  expect_type(res$GroupID, "character")
  expect_type(res$Status, "integer")
})

test_that("invalid arguments are rejected (#407)", {
  dfRecords <- lrs_records("S01", c("Y", "N"))
  subj <- lrs_subjects("S01")

  expect_error(Detect_LateReportingStatus(list(), subj), "dfRecords")
  expect_error(Detect_LateReportingStatus(dfRecords, NULL), "dfSubjects")
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, strFlagCol = "nope"),
    "nope"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, strOrderCol = c("aest_dt", "nope")),
    "nope"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, strGroupCol = "siteid"),
    "siteid"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, nRedLateCount = -1),
    "nRedLateCount"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, nRecoveryCount = 0),
    "nRecoveryCount"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, nRecoveryCount = 1.5),
    "nRecoveryCount"
  )
  expect_error(
    Detect_LateReportingStatus(dfRecords, subj, strLateValue = "N"),
    "strOnTimeValue"
  )

  # A participant in two groups is ambiguous.
  subj <- rbind(subj, data.frame(subjid = "S01-P1", invid = "S02"))
  expect_error(Detect_LateReportingStatus(dfRecords, subj), "S01-P1")
})
