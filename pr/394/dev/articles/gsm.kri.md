# Get started with gsm.kri

gsm.kri holds the standard **Key Risk Indicators** (KRIs) of the gsm
ecosystem, and the charts and reports that present them. It contains:

- **Metric workflows** in `inst/workflow/2_metrics/`: one YAML file per
  KRI, at site (`kri*`), country (`cou*`) and participant (`pat*`)
  level.
- **Report workflows** in `inst/workflow/4_modules/`: one per report.
- **Charts and widgets** (`Visualize_*()`, `Widget_*()`) and **report
  functions** (`Report_*()`) that read the reporting data model.

This page runs one KRI on simulated data, charts it and points to the
reports.

``` r

library(gsm.kri)
```

## 1. Run a KRI

A metric workflow reads mapped data (from gsm.mapping) and returns the
analysis tables for one metric. `kri0001` is the adverse event rate per
site:

``` r

lMappings <- workr::MakeWorkflowList(
  strNames = c("AE", "SUBJ"),
  strPath = "workflow/1_mappings",
  strPackage = "gsm.mapping",
  bExact = TRUE
)
lRaw <- gsm.mapping::Ingest(gsm.core::lSource, gsm.mapping::CombineSpecs(lMappings))
lMapped <- workr::RunWorkflows(lMappings, lRaw)

lMetrics <- workr::MakeWorkflowList(
  strNames = "kri0001",
  strPath = "workflow/2_metrics",
  strPackage = "gsm.kri",
  bExact = TRUE
)
lAnalyzed <- workr::RunWorkflows(lMetrics, lMapped)

head(lAnalyzed$Analysis_kri0001$Analysis_Summary)
#> # A tibble: 6 × 7
#>   GroupID GroupLevel Numerator Denominator Metric Score  Flag
#>   <chr>   <chr>          <dbl>       <dbl>  <dbl> <dbl> <dbl>
#> 1 0X2025  Site              13          35 0.371   4.13     2
#> 2 0X7772  Site              22         370 0.0595 -1.02    -1
#> 3 0X4290  Site              21         354 0.0593 -1.00    -1
#> 4 0X5940  Site              18         338 0.0533 -1.25    -1
#> 5 0X3235  Site              12         229 0.0524 -1.06    -1
#> 6 0X7303  Site              17         340 0.05   -1.40    -1
```

`Analysis_Summary` has one row per site with its `Score` and `Flag`. The
metric’s `meta` section sets the thresholds, flags and risk score
weights:

``` r

str(lMetrics$kri0001$meta[c("Metric", "AnalysisType", "Threshold", "Flag")])
#> List of 4
#>  $ Metric      : chr "Adverse Event Rate"
#>  $ AnalysisType: chr "rate"
#>  $ Threshold   : chr "-2,-1,2,3"
#>  $ Flag        : chr "-2,-1,0,1,2"
```

To run every KRI, drop `strNames` from
[`MakeWorkflowList()`](https://gilead-public.github.io/gsm.core/reference/MakeWorkflowList.html).
Then pass the results to the gsm.reporting workflows to build the
reporting data model (`Reporting_Results`, `Reporting_Metrics`,
`Reporting_Groups` and `Reporting_Bounds`). See [Get started with
gsm.reporting](https://gilead-public.github.io/gsm.reporting/articles/gsm.reporting.html).

## 2. Chart a KRI

The charts and reports read the reporting data model. gsm.core ships
sample reporting tables, so the rest of this page uses those.
[`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
returns every chart for one metric:

``` r

lCharts <- Visualize_Metric(
  dfResults = gsm.core::reportingResults,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = gsm.core::reportingGroups,
  dfBounds = gsm.core::reportingBounds,
  strMetricID = "Analysis_kri0001"
)
names(lCharts)
#> [1] "scatterPlot" "barChart"    "metricTable" "timeSeries"
lCharts$scatterPlot
```

## 3. Build a report

[`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)
builds the charts for every metric, and
[`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md)
renders them into an HTML report:

``` r

lCharts <- MakeCharts(
  dfResults = gsm.core::reportingResults,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = gsm.core::reportingGroups,
  dfBounds = gsm.core::reportingBounds
)

Report_KRI(
  lCharts = lCharts,
  dfResults = gsm.core::reportingResults,
  dfMetrics = gsm.core::reportingMetrics,
  dfGroups = gsm.core::reportingGroups,
  strOutputFile = "kri_report_site.html"
)
```

The **Examples** menu shows each report rendered from simulated data.

## Next steps

- [Reports](https://gilead-public.github.io/gsm.kri/articles/Reports.html):
  the KRI report and the other reports in gsm.kri, their inputs and how
  to run them.
- [IP Monitoring and Premature
  Deaths](https://gilead-public.github.io/gsm.kri/articles/IPMonitoring_PrematureDeaths.html):
  how these two reports classify participants and build their charts and
  listings.
- [Widgets and
  visualizations](https://gilead-public.github.io/gsm.kri/articles/Visualizations.html):
  interactive widgets, static plots and Shiny bindings.
- [Step-by-step guide to add a new
  KRI](https://gilead-public.github.io/gsm.kri/dev/articles/AddingKRIs.md)
  and [Site Risk
  Score](https://gilead-public.github.io/gsm.kri/dev/articles/SiteRiskScore.md).
