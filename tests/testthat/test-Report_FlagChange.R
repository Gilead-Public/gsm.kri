dfResults <- data.frame(
  StudyID = "S1",
  GroupLevel = "Site",
  GroupID = "G1",
  MetricID = "M1",
  Flag = 1,
  Flag_Previous = 0,
  Flag_Change = 1,
  SnapshotDate = as.Date("2024-01-01"),
  Score = 1.2,
  Score_Previous = 0.9,
  Score_Change = 0.3,
  Numerator = 4,
  Denominator = 5,
  Metric = 0.8,
  Numerator_Previous = 3,
  Denominator_Previous = 5,
  Metric_Previous = 0.6
)

test_that("returns NULL if required columns are missing (#75)", {
  df <- dfResults[, !grepl("_(Previous|Change)$", names(dfResults))]
  expect_output(result <- expect_invisible(Report_FlagChange(df)), NA)
  expect_null(result)
})

test_that("returns NULL when delta columns have no previous snapshot (#280)", {
  df <- dfResults
  df[grepl("_(Previous|Change)$", names(df))] <- NA
  expect_output(result <- expect_invisible(Report_FlagChange(df)), NA)
  expect_null(result)
})

# The section's data, as the page script reads it.
payload <- function(df) {
  output <- paste(capture.output(Report_FlagChange(df)), collapse = "\n")
  json <- regmatches(output, regexpr("(?s)(?<=<script type=\"application/json\">).*?(?=</script>)", output, perl = TRUE))
  jsonlite::fromJSON(json)
}

test_that("GroupLabel and MetricLabel default to IDs when missing (#75)", {
  rows <- payload(dfResults)$rows
  expect_identical(rows$g, "G1")
  expect_identical(rows$m, "M1")
  expect_identical(rows$a, "M1")
})

test_that("labels and abbreviation are used when present (#415)", {
  df <- dfResults
  df$GroupLabel <- "G1 (Smith)"
  df$MetricLabel <- "Adverse Event Rate"
  df$Abbreviation <- "AE"
  rows <- payload(df)$rows
  expect_identical(rows$g, "G1 (Smith)")
  expect_identical(rows$m, "Adverse Event Rate")
  expect_identical(rows$a, "AE")
})

test_that("No rows if only change is NA -> 0 (green) (#75)", {
  df <- dfResults
  df$Flag <- 0
  df[grepl("_Previous$", names(df))] <- NA
  # An unchanged row with history, so the results are not history-free.
  unchanged <- dfResults
  unchanged$GroupID <- "G2"
  unchanged$Flag_Previous <- unchanged$Flag
  output <- capture.output(Report_FlagChange(rbind(df, unchanged)))
  expect_true(any(grepl("No flags changed since the previous snapshot", output)))
  expect_false(any(grepl("application/json", output)))
})

test_that("each changed flag is passed to the page with both snapshots (#415)", {
  first <- dfResults
  first$GroupID <- "G3"
  first$Flag <- 2
  first[grepl("_Previous$", names(first))] <- NA
  unchanged <- dfResults
  unchanged$GroupID <- "G2"
  unchanged$Flag_Previous <- unchanged$Flag
  p <- payload(rbind(dfResults, first, unchanged))
  expect_identical(p$level, "Site")
  expect_setequal(p$rows$g, c("G1", "G3"))
  row <- p$rows[p$rows$g == "G1", ]
  expect_equal(c(row$fp, row$f, row$sp, row$s, row$np, row$n, row$dp, row$d), c(0, 1, 0.9, 1.2, 3, 4, 5, 5))
  expect_equal(c(row$rp, row$r), c(0.6, 0.8))
  expect_true(is.na(p$rows$fp[p$rows$g == "G3"]))
  expect_setequal(names(p$icons), c("-2", "-1", "0", "1", "2", "NA"))
})

test_that("scores and rates reach the page unrounded (#415)", {
  # The page works out the change between snapshots from these values.
  df <- dfResults
  df$Score_Previous <- 1.226
  df$Score <- 1.234
  df$Metric_Previous <- 0.12341
  df$Metric <- 0.12349
  row <- payload(df)$rows
  expect_equal(c(row$sp, row$s, row$rp, row$r), c(1.226, 1.234, 0.12341, 0.12349))
})

test_that("output is a raw HTML block the page script can read (#415)", {
  # Pandoc's markdown reader stalls on large inline HTML (pkgdown build).
  df <- dfResults
  df$GroupLabel <- "</script><b>x"
  output <- paste(capture.output(Report_FlagChange(df)), collapse = "\n")
  expect_match(output, "```{=html}", fixed = TRUE)
  expect_match(output, "\n```\n?$")
  expect_match(output, "<h3>Flag changes</h3>", fixed = TRUE)
  expect_match(output, 'class="gsm-flag-changes"', fixed = TRUE)
  expect_identical(lengths(regmatches(output, gregexpr("</script>", output, fixed = TRUE))), 1L)
})
