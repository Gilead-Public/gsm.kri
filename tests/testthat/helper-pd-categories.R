# dvdecod is the mapped PD category; S9 is not in Mapped_SUBJ, so its
# deviation counts towards neither the metric nor the breakdown.
pd_category_fixture <- function() {
  list(
    Mapped_SUBJ = data.frame(
      studyid = "S",
      subjid = paste0("S", 1:5),
      invid = c("I1", "I1", "I2", "I2", "I3"),
      timeonstudy = c(100L, 200L, 50L, 150L, 300L),
      stringsAsFactors = FALSE
    ),
    Mapped_PD = data.frame(
      studyid = "S",
      subjid = c("S1", "S1", "S1", "S2", "S3", "S3", "S4", "S9"),
      deemedimportant = c("Yes", "Yes", "No", "Yes", "No", "No", "Yes", "Yes"),
      dvdecod = c(
        "Informed Consent", "Informed Consent", "Visit Schedule", "Eligibility",
        "Visit Schedule", NA, "", "Eligibility"
      ),
      stringsAsFactors = FALSE
    )
  )
}

run_pd_category <- function(id, lData = pd_category_fixture()) {
  TestAtLogLevel()
  wf <- workr::MakeWorkflowList(
    strNames = id,
    strPath = system.file("workflow", "2_metrics", package = "gsm.kri"),
    bExact = TRUE
  )
  workr::RunWorkflows(wf, lData)[[paste0("Analysis_", id)]]
}

# Double programming: deviation counts by site and category from the fixture.
expected_pd_category_counts <- function(strImportant, lData = pd_category_fixture()) {
  subj <- lData$Mapped_SUBJ
  pd <- lData$Mapped_PD
  pd <- pd[pd$deemedimportant == strImportant & pd$subjid %in% subj$subjid, ]
  category <- pd$dvdecod
  category[is.na(category) | category == ""] <- "Not recorded"
  counts <- table(
    GroupID = factor(subj$invid[match(pd$subjid, subj$subjid)], levels = sort(unique(subj$invid))),
    Category = category
  )
  out <- as.data.frame(counts, stringsAsFactors = FALSE)
  out$Freq <- as.numeric(out$Freq)
  out[order(out$GroupID, out$Category), ]
}

observed_pd_category_counts <- function(dist) {
  out <- dist[, c("GroupID", "Category", "Count")]
  out <- out[order(out$GroupID, out$Category), ]
  names(out)[3] <- "Freq"
  out
}

expect_pd_category_distribution <- function(id, strImportant) {
  res <- run_pd_category(id)
  dist <- res$Analysis_Distributions
  summary <- res$Analysis_Summary

  expect_setequal(unique(dist$Source), "Numerator")
  expect_setequal(unique(dist$Variable), "dvdecod")
  expect_true(all(dist$GroupLevel == "Site"))
  expect_equal(
    observed_pd_category_counts(dist),
    expected_pd_category_counts(strImportant),
    ignore_attr = TRUE
  )

  # Deviations are counted, so categories sum to the numerator.
  totals <- tapply(dist$Count, dist$GroupID, sum)
  expect_equal(as.numeric(totals[summary$GroupID]), summary$Numerator)
  expect_equal(dist$Total, summary$Numerator[match(dist$GroupID, summary$GroupID)])
  expect_equal(
    names(res),
    c(
      "ID", "Analysis_Input", "Analysis_Distributions", "Analysis_Transformed",
      "Analysis_Analyzed", "Analysis_Flagged", "Analysis_Summary"
    )
  )
  invisible(res)
}
