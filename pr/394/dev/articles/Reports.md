# Reports

gsm.kri renders five HTML reports. Each has an R function that renders
an R Markdown template in `inst/report/`, and a report workflow in
`inst/workflow/4_modules/` that runs the function from the gsm data
pipeline.

| Report | Function | Template | Workflow | Example |
|----|----|----|----|----|
| Site and country KRI report | [`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md) | `Report_KRI.Rmd` | `report_kri_site`, `report_kri_country` | Site Report, Country Report |
| Eligibility | [`Report_Eligibility()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_Eligibility.md) | `Report_Eligibility.Rmd` | `report_eligibility` | Eligibility |
| IP Monitoring | [`Report_IPMonitoring()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_IPMonitoring.md) | `Report_IPMonitoring.Rmd` | `report_ipmonitoring` | IP Monitoring |
| Premature Deaths | [`Report_PrematureDeaths()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_PrematureDeaths.md) | `Report_PrematureDeaths.Rmd` | `report_prematuredeath` | Premature Deaths |
| Repeat Measurements | [`Report_RepeatMeasurements()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md) | `Report_RepeatMeasurements.Rmd` | `report_repeatmeasurements` | Repeat Measurements |

The **Examples** menu renders each report from simulated data, with the
code that builds its inputs. This article explains what each report
needs and how it is put together. None of its code runs when the site is
built: rendering a report takes longer than the site build allows.

## Inputs

All reports read the **reporting data model** built by gsm.reporting
from the metric results:

| Input | Contents |
|----|----|
| `dfResults` | `Reporting_Results`: one row per metric, group and snapshot. |
| `dfMetrics` | `Reporting_Metrics`: one row per metric, from the workflows’ `meta`. |
| `dfGroups` | `Reporting_Groups`: study, site and country attributes in long format. |
| `dfBounds` | `Reporting_Bounds`: threshold lines for the scatter plots. |

The domain reports (Eligibility, IP Monitoring, Premature Deaths and
Repeat Measurements) also take `lListings`, a list of mapped data frames
used for participant-level charts and listings.

See the [gsm.reporting Get started
page](https://gilead-public.github.io/gsm.reporting/articles/gsm.reporting.html)
for the reporting tables, and use the `gsm.core::reporting*` sample
tables to try the reports.

## The KRI report

The site and country KRI reports use the same function and template. The
group level comes from the metrics you pass in.

### 1. Build the charts

[`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)
calls
[`Visualize_Metric()`](https://gilead-public.github.io/gsm.kri/dev/reference/Visualize_Metric.md)
for each metric in `dfMetrics` and returns a named list of charts per
metric (scatter plot, bar charts, time series and a summary table). See
[Widgets and
visualizations](https://gilead-public.github.io/gsm.kri/dev/articles/Visualizations.md).

``` r

dfMetrics <- gsm.core::reportingMetrics
lCharts <- MakeCharts(
  dfResults = gsm.core::reportingResults,
  dfMetrics = dfMetrics,
  dfGroups = gsm.core::reportingGroups,
  dfBounds = gsm.core::reportingBounds
)
```

For a country report, use the `_country` tables, such as
[`gsm.core::reportingResults_country`](https://gilead-public.github.io/gsm.core/reference/reportingResults_country.html).

### 2. Add changes since the last snapshot (optional)

If `dfResults` has the change columns from
[`gsm.reporting::CalculateChange()`](https://gilead-public.github.io/gsm.reporting/reference/CalculateChange.html)
(such as `Flag_Change` and `Flag_Previous`), the report adds a “flags
over time” table and a list of new and changed flags. The reporting
workflow adds these columns automatically. To add them to the sample
data:

``` r

dfResults <- gsm.core::reportingResults |>
  FilterByLatestSnapshotDate() |>
  gsm.reporting::CalculateChange(gsm.core::reportingResults)
```

### 3. Render

``` r

Report_KRI(
  lCharts = lCharts,
  dfResults = dfResults,
  dfMetrics = dfMetrics,
  dfGroups = gsm.core::reportingGroups,
  strOutputDir = "reports"
)
```

[`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md)
passes its inputs as parameters to `inst/report/Report_KRI.Rmd` and
renders it with
[`RenderRmd()`](https://gilead-public.github.io/gsm.kri/dev/reference/RenderRmd.md),
which works in a temporary directory so intermediate files don’t clutter
the output directory. Without `strOutputFile`, the file is named
`kri_report_<StudyID>_<GroupLevel>_<SnapshotDate>.html`.

### Report sections

| Section | Built with |
|----|----|
| Study status table | [`Report_StudyInfo()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_StudyInfo.md) (from [`MakeStudyInfo()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeStudyInfo.md)) |
| Study overview: flags by group and metric | [`Widget_GroupOverview()`](https://gilead-public.github.io/gsm.vizr/reference/Widget_GroupOverview.html) |
| Flags over time (when change columns are present) | [`Widget_FlagOverTime()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_FlagOverTime.md), with [`FilterByFlags()`](https://gilead-public.github.io/gsm.kri/dev/reference/FilterByFlags.md) |
| Overview text | Counts of red and amber flags across groups |
| New and changed flags | [`Report_FlagChange()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_FlagChange.md) |
| Results: one tab set per metric | [`Report_MetricCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_MetricCharts.md) with each metric’s charts from `lCharts` |
| Metric details | The `dfMetrics` table |

Red flags are `Flag` values of `-2` or `2`; amber flags are `-1` or `1`.
Metrics marked `Active: false` are labelled as inactive and listed last.

### Using your own template

Every report function takes `strInputPath`. Copy
`system.file("report", "Report_KRI.Rmd", package = "gsm.kri")`, edit it
and pass its path. The template receives the function’s inputs as
`params`.

## The domain reports

| Report | `lListings` | Other inputs | Notes |
|----|----|----|----|
| [`Report_Eligibility()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_Eligibility.md) | `IE_num`, `IE_denom` (from `Mapped_EXCLUSION`) | `dfResults`, `dfMetrics` and `dfGroups` for the eligibility metric (`qtl0001`, from gsm.qtl) | Study-level eligibility charts and listings. |
| [`Report_IPMonitoring()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_IPMonitoring.md) | `Mapped_IPNS`, `Mapped_SUBJ`, `Mapped_STUDCOMP` | `dfResults` or `dSnapshotDate` | IP non-starters and premature treatment discontinuation. |
| [`Report_PrematureDeaths()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_PrematureDeaths.md) | `Mapped_Death`, `Mapped_SUBJ`, `Mapped_STUDCOMP`, `Mapped_Randomization`, `Mapped_AE`, optional `Mapped_EXCLUSION` | `dfResults`, `dfMetrics`, `dfGroups`, `nWindowDays` | Needs `pat0015` results for the patient listing. |
| [`Report_RepeatMeasurements()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md) | `Mapped_VS`, `Mapped_SUBJ` | `dfResults`, `dfMetrics` | Identical consecutive vital signs (`kri0020a`–`f`, `cou0020a`–`f`). Flag rules and window length are arguments. |

The [IP Monitoring and Premature
Deaths](https://gilead-public.github.io/gsm.kri/dev/articles/IPMonitoring_PrematureDeaths.md)
article explains how those two reports classify participants and
assemble their charts and listings.

## Running reports from the pipeline

The report workflows in `inst/workflow/4_modules/` run a report from the
mapped data and reporting tables of a full pipeline run. Each workflow’s
`spec` lists the tables it needs, and the report is written to the
working directory.

``` r

lReportWorkflows <- workr::MakeWorkflowList(
  strNames = c("report_kri_site", "report_kri_country"),
  strPath = "workflow/4_modules",
  strPackage = "gsm.kri",
  bExact = TRUE
)
workr::RunWorkflows(lReportWorkflows, c(lMapped, lReporting))
```

`lMapped` holds the `Mapped_*` tables from gsm.mapping and `lReporting`
the `Reporting_*` tables from gsm.reporting. The site report workflow
keeps the site-level results and metrics, builds the charts with
[`MakeCharts()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeCharts.md)
and calls
[`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md).
