test_that("kri0003 breaks the non-important PD numerator down by dvdecod (#364)", {
  res <- expect_pd_category_distribution("kri0003", "No")
  dist <- res$Analysis_Distributions
  i2 <- dist[dist$GroupID == "I2", ]

  expect_equal(
    i2$Count[match(c("Visit Schedule", "Not recorded"), i2$Category)],
    c(1, 1)
  )
})

test_that("kri0003 metric results are unaffected by the PD category breakdown (#364)", {
  summary <- run_pd_category("kri0003")$Analysis_Summary
  summary <- summary[order(summary$GroupID), ]

  expect_equal(summary$GroupID, c("I1", "I2", "I3"))
  expect_equal(summary$Numerator, c(1, 2, 0))
  expect_equal(summary$Denominator, c(300, 200, 300))
})
