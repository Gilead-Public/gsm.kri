# Package index

## Reports

Render HTML reports from the reporting data model.

- [`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md)
  : Report_KRI function
- [`Report_Eligibility()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_Eligibility.md)
  : Report_Eligibility function
- [`Report_IPMonitoring()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_IPMonitoring.md)
  : Report_IPMonitoring function
- [`Report_PrematureDeaths()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_PrematureDeaths.md)
  : Report_PrematureDeaths function
- [`Report_RepeatMeasurements()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_Classify()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_Header()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_Seg()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_Toolbar()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_DataTableWide()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_DataTable()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_ParticipantTiles()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_SiteFlagRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_SiteRule()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_VitalRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_VitalsListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_Vitals()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  [`rep_FlagThresholds()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  : Report_RepeatMeasurements function
- [`RenderRmd()`](https://gilead-public.github.io/gsm.kri/dev/reference/RenderRmd.md)
  : Custom Rmarkdown render function

## Report sections

Building blocks used by the KRI report template.

- [`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)
  : Helper function to create charts for multiple metrics
- [`Report_MetricCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_MetricCharts.md)
  : Render charts for a given metric to markdown
- [`Report_MetricTable()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_MetricTable.md)
  : Generate a summary table for a report
- [`MakeMetricTable()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeMetricTable.md)
  : Generate a Summary data.frame for use in reports
- [`Report_StudyInfo()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_StudyInfo.md)
  : Report Study Information
- [`MakeStudyInfo()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeStudyInfo.md)
  : Generate a study information data.frame for use in reports
- [`Report_FlagChange()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_FlagChange.md)
  : Report Flag Changes
- [`Report_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_FlagOverTime.md)
  : Summarize flags by SnapshotDate
- [`Report_FormatFlag()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_FormatFlag.md)
  : KRI Directionality Logo.
- [`MakeParamLabels()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeParamLabels.md)
  [`MakeParamLabelsList()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeParamLabels.md)
  : Create Labels for Parameters
- [`add_Groups_metadata()`](https://gilead-public.github.io/gsm.kri/dev/reference/add_Groups_metadata.md)
  : Add group meta data for report

## Widgets

Interactive htmlwidgets and their Shiny bindings.

- [`Widget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime.md)
  : Flag Over Time Widget
- [`Widget_FlagOverTimeOutput()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime-shiny.md)
  [`renderWidget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime-shiny.md)
  : Shiny bindings for Widget_FlagOverTime
- [`Widget_CrossStudyRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore.md)
  : Cross-Study Risk Score Widget
- [`Widget_CrossStudyRiskScoreOutput()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore-shiny.md)
  [`renderWidget_CrossStudyRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore-shiny.md)
  : Shiny bindings for Widget_CrossStudyRiskScore

## Visualizations

- [`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
  : Visualize_Metric Function
- [`Visualize_Scatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Scatter.md)
  : Group-level visualization of group-level results
- [`Visualize_Score()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Score.md)
  : Group-level visualization of scores.
- [`Visualize_RiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_RiskScore.md)
  : Visualize Risk Score

## Site risk score

- [`MakeWeights()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeWeights.md)
  : Create Weight Table from Metrics Metadata
- [`CalculateRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/CalculateRiskScore.md)
  : Calculate Risk Score
- [`SummarizeCrossStudy()`](https://gilead-public.github.io/gsm.kri/dev/reference/SummarizeCrossStudy.md)
  : Summarize Cross-Study Risk Scores

## Analysis helpers

- [`Detect_ConsecutiveRepeats()`](https://gilead-public.github.io/gsm.kri/dev/reference/Detect_ConsecutiveRepeats.md)
  : Detect consecutive repeated measurements
- [`FilterAnalysis()`](https://gilead-public.github.io/gsm.kri/dev/reference/FilterAnalysis.md)
  : Filter Analysis Outputs
- [`StackAnalysis()`](https://gilead-public.github.io/gsm.kri/dev/reference/StackAnalysis.md)
  : Stack Analysis Outputs
- [`FilterByFlags()`](https://gilead-public.github.io/gsm.kri/dev/reference/FilterByFlags.md)
  : Filter out non-flagged rows on FlagOverTime Widget
- [`FilterByLatestSnapshotDate()`](https://gilead-public.github.io/gsm.kri/dev/reference/FilterByLatestSnapshotDate.md)
  : Filter by Latest Snapshot Date

## Premature Deaths report

Classification, charts and listings used by Report_PrematureDeaths().

- [`pd_BucketBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketBarSpec.md)
  : Serializable gsm.viz \`bars\` spec for the premature-death bucket
  chart
- [`pd_BucketCounts()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketCounts.md)
  : Premature-death category counts
- [`pd_BucketRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketRows.md)
  : Long-format premature-death bucket rows for gsm.viz \`bars\`
- [`pd_CategoryColors()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_CategoryColors.md)
  : Premature-death category colors
- [`pd_CategoryLevels()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_CategoryLevels.md)
  : Premature-death category levels
- [`pd_CheckWindowConsistency()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_CheckWindowConsistency.md)
  : Check premature-death window consistency
- [`pd_Classify()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_Classify.md)
  : Classify enrolled subjects into premature-death categories
- [`pd_DisplayOrder()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_DisplayOrder.md)
  : Premature-death bucket stacking order
- [`pd_EligibilityStatus()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_EligibilityStatus.md)
  : Classify eligibility from an exclusion \`Source\`
- [`pd_FatalAEListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListing.md)
  : Premature-death fatal AE listing
- [`pd_FatalAEListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListingData.md)
  : Premature-death fatal AE listing data
- [`pd_OverviewStats()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_OverviewStats.md)
  : Overview summary statistics for the premature-death report
- [`pd_PatientListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_PatientListing.md)
  : Premature-death patient listing
- [`pd_PatientListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_PatientListingData.md)
  : Premature-death patient listing data
- [`pd_PrematureCohort()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_PrematureCohort.md)
  : Premature-death cohort
- [`pd_RandToDeathScatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_RandToDeathScatter.md)
  : Randomization-to-event scatter
- [`pd_ReasonBar()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonBar.md)
  : Premature-death reason bar chart
- [`pd_ReasonBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonBarSpec.md)
  : Serializable gsm.viz \`bars\` spec for the reason distribution chart
- [`pd_ReasonByCountry()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonByCountry.md)
  : Premature-death reason counts by country
- [`pd_ReasonCounts()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonCounts.md)
  : Premature-death reason counts
- [`pd_ReasonDist()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonDist.md)
  : Premature-death reason distribution chart
- [`pd_ReasonRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonRows.md)
  : Long rows for the reason bar chart
- [`pd_SubjectFatalRelatedAE()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_SubjectFatalRelatedAE.md)
  : Per-subject fatal treatment-related AE flag

## Re-exported functions

- [`reexports`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_BarChart`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_BarChartOutput`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`renderWidget_BarChart`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_ScatterPlot`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_ScatterPlotOutput`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`renderWidget_ScatterPlot`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_TimeSeries`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_TimeSeriesOutput`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`renderWidget_TimeSeries`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_GroupOverview`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`Widget_GroupOverviewOutput`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`renderWidget_GroupOverview`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  [`MakeChartConfig`](https://gilead-public.github.io/gsm.kri/dev/reference/reexports.md)
  : Objects exported from other packages
