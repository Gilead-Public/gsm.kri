# Generate a Summary data.frame for use in reports

\`r lifecycle::badge("stable")\`

Generate a summary table for a report by joining the provided results
data frame with the site-level metadata from dfGroups, and filter and
arrange the data based on provided conditions.

## Usage

``` r
MakeMetricTable(
  dfResults,
  dfGroups = NULL,
  strGroupLevel = c("Site", "Country", "Study"),
  strGroupDetailsParams = NULL,
  vFlags = c(-2, -1, 1, 2)
)
```

## Arguments

- dfResults:

  \`r gloss_param("dfResults")\` \`r gloss_extra("dfResults_filtered")\`

- dfGroups:

  \`data.frame\` Group-level metadata dictionary. Created by passing
  CTMS site and study data to \[MakeLongMeta()\]. Expected columns:
  \`GroupID\`, \`GroupLevel\`, \`Param\`, \`Value\`.

- strGroupLevel:

  group level for the table

- strGroupDetailsParams:

  one or more parameters from dfGroups to be added as columns in the
  table

- vFlags:

  \`integer\` List of flag values to include in output table. Default:
  \`c(-2, -1, 1, 2)\`.

## Value

A data.frame containing the summary table

## Examples

``` r
# site-level report
MakeMetricTable(
  dfResults = gsm.core::reportingResults %>%
    dplyr::filter(.data$MetricID == "Analysis_kri0001") %>%
    FilterByLatestSnapshotDate(),
  dfGroups = gsm.core::reportingGroups
)
#>           StudyID GroupID         MetricID          Group SnapshotDate Enrolled
#> 1  AA-AA-000-0000  0X3017 Analysis_kri0001 0X3017 (Smith)   2025-04-01       14
#> 2  AA-AA-000-0000  0X3960 Analysis_kri0001   0X3960 (Doe)   2025-04-01        4
#> 3  AA-AA-000-0000  0X3685 Analysis_kri0001  0X3685 (Deer)   2025-04-01        3
#> 4  AA-AA-000-0000  0X7772 Analysis_kri0001   0X7772 (Doe)   2025-04-01       10
#> 5  AA-AA-000-0000  0X6847 Analysis_kri0001  0X6847 (Deer)   2025-04-01       10
#> 6  AA-AA-000-0000  0X5551 Analysis_kri0001  0X5551 (Deer)   2025-04-01       12
#> 7  AA-AA-000-0000  0X6509 Analysis_kri0001   0X6509 (Doe)   2025-04-01        5
#> 8  AA-AA-000-0000  0X2807 Analysis_kri0001   0X2807 (Doe)   2025-04-01        5
#> 9  AA-AA-000-0000  0X8116 Analysis_kri0001  0X8116 (Deer)   2025-04-01       11
#> 10 AA-AA-000-0000   0X933 Analysis_kri0001  0X933 (Smith)   2025-04-01        5
#> 11 AA-AA-000-0000  0X3315 Analysis_kri0001  0X3315 (Deer)   2025-04-01        8
#> 12 AA-AA-000-0000  0X3497 Analysis_kri0001 0X3497 (Smith)   2025-04-01        4
#> 13 AA-AA-000-0000  0X3706 Analysis_kri0001   0X3706 (Doe)   2025-04-01        2
#>    Numerator Denominator Metric Score Flag
#> 1         81         653   0.12  2.45    1
#> 2         11          55   0.20  2.10    1
#> 3          4         136   0.03 -1.59   -1
#> 4         20         380   0.05 -1.55   -1
#> 5         26         441   0.06 -1.34   -1
#> 6         49         742   0.07 -1.27   -1
#> 7          4         109   0.04 -1.24   -1
#> 8          6         141   0.04 -1.24   -1
#> 9         21         359   0.06 -1.23   -1
#> 10        10         199   0.05 -1.20   -1
#> 11        13         229   0.06 -1.05   -1
#> 12         1          45   0.02 -1.03   -1
#> 13         1          44   0.02 -1.01   -1
```
