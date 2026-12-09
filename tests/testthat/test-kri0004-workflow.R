test_that("kri0004 breaks the important PD numerator down by dvdecod (#364)", {
  res <- expect_pd_category_distribution("kri0004", "Yes")
  dist <- res$Analysis_Distributions
  i1 <- dist[dist$GroupID == "I1", ]

  # S1 has two Informed Consent deviations: Count counts deviations,
  # Participants counts subjects.
  ic <- i1[i1$Category == "Informed Consent", ]
  expect_equal(c(ic$Count, ic$Participants), c(2, 1))
  expect_equal(
    dist$Count[dist$GroupID == "I2" & dist$Category == "Not recorded"],
    1
  )
})

test_that("kri0004 metric results are unaffected by the PD category breakdown (#364)", {
  summary <- run_pd_category("kri0004")$Analysis_Summary
  summary <- summary[order(summary$GroupID), ]

  expect_equal(summary$GroupID, c("I1", "I2", "I3"))
  expect_equal(summary$Numerator, c(3, 1, 0))
  expect_equal(summary$Denominator, c(300, 200, 300))
})
