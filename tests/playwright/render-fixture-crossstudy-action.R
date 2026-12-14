# Render a deterministic cross-study widget that explicitly selects srs0002.
source("pkgdown/menus/examples/util/Sim_Studies.R")

sim_data <- Sim_Studies(
  dfMetrics = gsm.core::reportingMetrics,
  n_studies = 2,
  n_sites = 4,
  n_sites_per_study = c(2, 3),
  snapshot_date = as.Date("2025-06-01"),
  seed = 280
)

action_scores <- sim_data$dfResults |>
  dplyr::filter(.data$MetricID == "Analysis_srs0001") |>
  dplyr::mutate(
    MetricID = "Analysis_srs0002",
    Numerator = 5,
    Denominator = 100,
    Metric = 5,
    Score = 5
  )
sim_data$dfResults <- dplyr::bind_rows(sim_data$dfResults, action_scores)

metrics <- gsm.core::reportingMetrics
action_metric <- metrics |>
  dplyr::filter(.data$MetricID == "Analysis_srs0001") |>
  dplyr::mutate(
    ID = "srs0002",
    MetricID = "Analysis_srs0002",
    Abbreviation = "Action-weighted SRS",
    Metric = "Action-weighted Site Risk Score"
  )
metrics <- dplyr::bind_rows(metrics, action_metric)

widget <- Widget_CrossStudyRiskScore(
  dfResults = sim_data$dfResults,
  dfMetrics = metrics,
  dfGroups = sim_data$dfGroups,
  strRiskScoreMetric = "Analysis_srs0002"
)

dir.create("tests/playwright/fixture", showWarnings = FALSE, recursive = TRUE)
htmlwidgets::saveWidget(
  widget,
  file.path(
    normalizePath("tests/playwright/fixture"),
    "CrossStudyActionSRS.html"
  ),
  selfcontained = TRUE
)
cat("Rendered: tests/playwright/fixture/CrossStudyActionSRS.html\n")
# Render the default srs0001 view with srs0002 as the adjacent comparison
# column and dated action detail for the recent-action highlights.
comparison_results <- dplyr::bind_rows(
  dplyr::filter(sim_data$dfResults, .data$MetricID != "Analysis_srs0002"),
  dplyr::mutate(action_scores, Score = 125 / 3, Metric = 125 / 3)
)
flagged <- sim_data$dfResults |>
  dplyr::filter(grepl("^Analysis_kri", .data$MetricID), .data$Flag %in% c(-2, 2)) |>
  dplyr::arrange(.data$StudyID, .data$GroupID, .data$MetricID) |>
  dplyr::slice_head(n = 3)
detail <- flagged |>
  dplyr::transmute(
    .data$StudyID, .data$GroupID, .data$MetricID,
    ActionState = c("Closed Action", "Open Action", "No Action"),
    DaysSinceAction = c(20L, 10L, 120L),
    LastActionedDate = .data$SnapshotDate - .data$DaysSinceAction,
    ActionWindowDays = 90L
  )
write.csv(detail[c("StudyID", "GroupID", "MetricID", "ActionState")],
  file.path(normalizePath("tests/playwright/fixture"), "CrossStudyActionHighlight.csv"),
  row.names = FALSE)

highlight_widget <- Widget_CrossStudyRiskScore(
  dfResults = comparison_results,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = sim_data$dfGroups,
  dfComparisonRiskDetail = detail
)
htmlwidgets::saveWidget(
  highlight_widget,
  file.path(
    normalizePath("tests/playwright/fixture"),
    "CrossStudyActionHighlight.html"
  ),
  selfcontained = TRUE
)
cat("Rendered: tests/playwright/fixture/CrossStudyActionHighlight.html\n")

# Five flagged cells, one per mark state; the first two are the same site in
# two studies. Other flagged cells have no detail row.
flagged_cells <- sim_data$dfResults |>
  dplyr::filter(grepl("^Analysis_kri", .data$MetricID), .data$Flag %in% c(-2, -1, 1, 2)) |>
  dplyr::arrange(.data$GroupID, .data$StudyID, .data$MetricID)
shared_site <- flagged_cells |>
  dplyr::distinct(.data$GroupID, .data$StudyID) |>
  dplyr::count(.data$GroupID) |>
  dplyr::filter(.data$n >= 2) |>
  dplyr::slice_head(n = 1) |>
  dplyr::pull(.data$GroupID)
shared_cells <- flagged_cells |>
  dplyr::filter(.data$GroupID == shared_site) |>
  dplyr::group_by(.data$StudyID) |>
  dplyr::slice_head(n = 1) |>
  dplyr::ungroup() |>
  dplyr::slice_head(n = 2)
other_cells <- flagged_cells |>
  dplyr::anti_join(shared_cells, by = c("StudyID", "GroupID", "MetricID")) |>
  dplyr::slice_head(n = 3)
marks_detail <- dplyr::bind_rows(shared_cells, other_cells) |>
  dplyr::transmute(
    .data$StudyID, .data$GroupID, .data$MetricID,
    ActionState = c("Closed Action", "Open Action", "No Action", "Awaiting Triage", "No Action"),
    DaysSinceAction = c(20L, 10L, 30L, 5L, 120L),
    LastActionedDate = .data$SnapshotDate - .data$DaysSinceAction,
    ActionWindowDays = 90L,
    Weight = c(8, 2, 16, 32, 1),
    EffectiveWeight = c(8, 2, 0, 32, 1),
    Expected = c("closed", "open", "none", "open", "unaddressed")
  )
stopifnot(nrow(marks_detail) == 5, length(unique(marks_detail$StudyID[1:2])) == 2)
# The two studies of the shared site report different adjusted-score totals.
marks_results <- comparison_results |>
  dplyr::mutate(Denominator = dplyr::if_else(
    .data$MetricID == "Analysis_srs0002" & .data$StudyID == marks_detail$StudyID[1], 218, 100
  ))
write.csv(marks_detail[c("StudyID", "GroupID", "MetricID", "Expected", "Weight", "EffectiveWeight")],
  file.path(normalizePath("tests/playwright/fixture"), "CrossStudyMarks.csv"),
  row.names = FALSE)

marks_widget <- Widget_CrossStudyRiskScore(
  dfResults = marks_results,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = sim_data$dfGroups,
  dfComparisonRiskDetail = marks_detail[setdiff(names(marks_detail), "Expected")]
)
htmlwidgets::saveWidget(
  marks_widget,
  file.path(normalizePath("tests/playwright/fixture"), "CrossStudyMarks.html"),
  selfcontained = TRUE
)
cat("Rendered: tests/playwright/fixture/CrossStudyMarks.html\n")

# Points without action dates: the module shows the points controls only.
points_widget <- Widget_CrossStudyRiskScore(
  dfResults = marks_results,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = sim_data$dfGroups,
  dfComparisonRiskDetail = marks_detail[c("StudyID", "GroupID", "MetricID", "Weight", "EffectiveWeight")]
)
htmlwidgets::saveWidget(
  points_widget,
  file.path(normalizePath("tests/playwright/fixture"), "CrossStudyPointsOnly.html"),
  selfcontained = TRUE
)
cat("Rendered: tests/playwright/fixture/CrossStudyPointsOnly.html\n")
