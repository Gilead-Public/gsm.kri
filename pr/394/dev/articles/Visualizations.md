# Widgets and visualizations

gsm.kri has three kinds of chart functions:

- **Widgets** (`Widget_*()`): interactive htmlwidgets for reports and
  Shiny apps. The single-metric widgets are re-exported from
  [gsm.vizr](https://gilead-public.github.io/gsm.vizr/).
- **[`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
  and
  [`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)**:
  build every widget for one or all metrics, as the KRI report does.
- **Static plots**
  ([`Visualize_Scatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Scatter.md),
  [`Visualize_Score()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Score.md)):
  ggplot2 plots for documents and slides.

All of them read the reporting data model. This article uses the
`gsm.core::reporting*` sample tables.

``` r

library(gsm.kri)
library(dplyr)

dfResults <- gsm.core::reportingResults
dfMetrics <- gsm.core::reportingMetrics
dfGroups <- gsm.core::reportingGroups
dfBounds <- gsm.core::reportingBounds
```

## All charts for a metric

[`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
returns a list of charts for one metric. The cross-sectional charts use
the latest snapshot (or `strSnapshotDate`); the time series needs more
than one snapshot.

``` r

lCharts <- Visualize_Metric(
  dfResults = dfResults,
  dfMetrics = dfMetrics,
  dfGroups = dfGroups,
  dfBounds = dfBounds,
  strMetricID = "Analysis_kri0001"
)
names(lCharts)
#> [1] "scatterPlot" "barChart"    "metricTable" "timeSeries"
```

| Element | Widget | Shows |
|----|----|----|
| `scatterPlot` | [`Widget_ScatterPlot()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_ScatterPlot.html) | Metric value against denominator per group, with the bounds from `dfBounds`. |
| `barChart` | [`Widget_BarChart()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_BarChart.html) | Metric value per group, with thresholds. |
| `timeSeries` | [`Widget_TimeSeries()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_TimeSeries.html) | Score per group across snapshots. |
| `metricTable` | [`Report_MetricTable()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_MetricTable.md) | Flagged groups with their values. |

[`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)
runs
[`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
for every metric in `dfMetrics` and returns a list named by `MetricID`.

``` r

lCharts$scatterPlot
```

``` r

lCharts$timeSeries
```

## Study-level widgets

These summarise all metrics at once and appear at the top of the KRI
report.

[`Widget_GroupOverview()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_GroupOverview.html)
shows each group’s flags across metrics:

``` r

Widget_GroupOverview(
  dfResults = FilterByLatestSnapshotDate(dfResults),
  dfMetrics = dfMetrics,
  dfGroups = dfGroups,
  strGroupLevel = "Site"
)
```

[`Widget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime.md)
shows flags across snapshots. Use
[`FilterByFlags()`](https://gilead-public.github.io/gsm.kri/dev/reference/FilterByFlags.md)
to keep only groups and metrics that were ever flagged, or are flagged
now:

``` r

Widget_FlagOverTime(
  dfResults = FilterByFlags(dfResults, bCurrentlyFlagged = TRUE),
  dfMetrics = dfMetrics,
  bExcludeEver = TRUE
)
```

[`Widget_CrossStudyRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore.md)
and
[`Visualize_RiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_RiskScore.md)
compare site risk scores across several studies. See the [Site Risk
Score](https://gilead-public.github.io/gsm.kri/dev/articles/SiteRiskScore.md)
article and the Cross-Study example.

## Static plots

[`Visualize_Scatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Scatter.md)
and
[`Visualize_Score()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Score.md)
return ggplot2 objects, so you can add layers and themes. Filter to one
metric first.

``` r

dfKri0001 <- dfResults |>
  filter(MetricID == "Analysis_kri0001", SnapshotDate == max(SnapshotDate))
dfBoundsKri0001 <- dfBounds |>
  filter(MetricID == "Analysis_kri0001", SnapshotDate == max(SnapshotDate))

Visualize_Scatter(dfResults = dfKri0001, dfBounds = dfBoundsKri0001)
```

![](Visualizations_files/figure-html/static-1.png)

``` r

Visualize_Score(dfResults = dfKri0001, bFlagFilter = TRUE, strTitle = "Flagged sites")
```

![](Visualizations_files/figure-html/score-1.png)

## Shiny

Each widget has an output and render function for Shiny, such as
[`Widget_ScatterPlotOutput()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_ScatterPlot-shiny.html)
and
[`renderWidget_ScatterPlot()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_ScatterPlot-shiny.html).
They follow the usual htmlwidgets pattern:

``` r

library(shiny)

ui <- fluidPage(Widget_ScatterPlotOutput("scatter"))

server <- function(input, output, session) {
  output$scatter <- renderWidget_ScatterPlot(
    Widget_ScatterPlot(
      dfResults = dfKri0001,
      lMetric = as.list(filter(dfMetrics, MetricID == "Analysis_kri0001")),
      dfGroups = dfGroups,
      dfBounds = dfBoundsKri0001
    )
  )
}

shinyApp(ui, server)
```

[`renderWidget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime-shiny.md)
takes the same arguments as
[`Widget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime.md)
rather than a widget expression.

The domain reports (IP Monitoring, Premature Deaths) draw their charts
with
[`gsm.vizr::bars()`](https://gilead-public.github.io/gsm.vizr/reference/bars.html).
For the event contract and the Shiny proxy functions of those charts,
see gsm.vizr’s [Events and
Shiny](https://gilead-public.github.io/gsm.vizr/articles/shiny.html)
article.
