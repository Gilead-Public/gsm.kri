# IP Monitoring and Premature Deaths

The IP Monitoring and Premature Deaths reports work differently from the
KRI report. Instead of charting one score per site, they classify
**every enrolled participant** into one category, and every chart,
overview figure and listing in the report is built from that one
classified table. This keeps the numbers in different parts of a report
consistent.

Both reports are experimental. To see them rendered from simulated data,
use the **Examples** menu. For running them alongside the other reports,
see
[Reports](https://gilead-public.github.io/gsm.kri/dev/articles/Reports.md).

``` r

library(gsm.kri)
```

## IP Monitoring

[`Report_IPMonitoring()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_IPMonitoring.md)
shows IP non-starters (enrolled participants who were never dosed) and
premature treatment discontinuation (dosed participants who stopped
early), at study, country and site level.

### Inputs

| Input | Contents |
|----|----|
| `lListings$Mapped_IPNS` | From gsm.mapping’s `IPNS` workflow: `subjid`, `drv_ip_dosed`, `ipns_status_ord`, `ipns_status`, `drv_enrollment_dt`. |
| `lListings$Mapped_SUBJ` | `drv_drg_completion`, `drv_treatment_discontinuation_dt` and `drv_premature_discontinuation_reason` for dosed participants. |
| `lListings$Mapped_STUDCOMP` | Study completion, used to date confirmed non-starters. |
| `dSnapshotDate` | “Today” for the day counts. Defaults to the latest `SnapshotDate` in `dfResults`. |

### Classification

[`ipm_ClassifyParticipants()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_ClassifyParticipants.md)
gives each enrolled participant one status:

| Dosed | Status | Source |
|----|----|----|
| No | Potential IP non-starter - within window | `ipns_status` from the IPNS mapping |
| No | Potential IP non-starter - outside window | `ipns_status` |
| No | Confirmed IP non-starter | `ipns_status` |
| Yes | Treatment ongoing | `drv_drg_completion` is missing |
| Yes | Treatment complete per protocol | `drv_drg_completion` is `Y` |
| Yes | Premature treatment discontinuation | `drv_drg_completion` is `N` |
| Yes | Potential premature treatment discontinuation | `drv_drg_completion` is `Potential No` |
| Either | Unrecognized status | Values that don’t match the rules above |

When the data conflict (for example, a dosed participant with a
not-dosed status), the classification picks one rule and warns, naming
the participants. If `Mapped_SUBJ` has no `drv_drg_completion`, dosed
participants are “Unrecognized status” and the treatment completion
figures are not shown.

The classified table also holds each participant’s event date (treatment
discontinuation, or confirmation as a non-starter) and day counts since
enrollment.

### What the report builds from it

| Part | Function |
|----|----|
| Overview figures | [`ipm_OverviewStats()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_OverviewStats.md) |
| Status bars per study, country and site | [`ipm_StatusRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_StatusRows.md) with [`ipm_StatusBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_StatusBarSpec.md), drawn by [`gsm.vizr::bars()`](https://gilead-public.github.io/gsm.vizr/reference/bars.html) |
| Discontinuation reasons | [`ipm_ReasonRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_ReasonRows.md) with [`ipm_ReasonBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_ReasonBarSpec.md) |
| Time from enrollment to event | [`ipm_TimeToEventScatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_TimeToEventScatter.md) |
| Participant listing | [`ipm_ListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_ListingData.md) and [`ipm_Listing()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_Listing.md) |

A dosed / not-dosed filter at the top of the report switches every
chart. The chart data for every filter value is computed in R and
embedded in the page
([`ipm_DataScript()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_DataScript.md)),
so the filter works without a server.

## Premature Deaths

[`Report_PrematureDeaths()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_PrematureDeaths.md)
shows deaths early in a participant’s time on study, by study, country
and site, with a patient listing and a fatal adverse event listing.
“Early” means within `nWindowDays` of randomization (90 days by
default).

### Inputs

| Input | Contents |
|----|----|
| `dfResults`, `dfMetrics`, `dfGroups` | Reporting tables. `dfResults` must include the participant-level `pat0015` results, which drive the patient listing. |
| `lListings$Mapped_Death` | Deaths, with `death_dy` (days from randomization to death) and `deathcls` (reason). |
| `lListings$Mapped_SUBJ`, `lListings$Mapped_Randomization` | Enrolled participants and randomization dates. |
| `lListings$Mapped_STUDCOMP` | Study discontinuations. |
| `lListings$Mapped_AE` | Adverse events, for the fatal AE listing and the Treatment Related column. |
| `lListings$Mapped_EXCLUSION` | Optional. Adds an eligibility status column. |
| `nWindowDays` | The window. **Must equal `WindowDays` in the `kri0015`, `cou0015` and `pat0015` workflows** that produced `dfResults`. |

### Classification

[`pd_Classify()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_Classify.md)
puts every enrolled participant in one of five categories. The first
rule that matches wins:

1.  Death within 30 days of randomization.
2.  Death between day 31 and `nWindowDays`.
3.  Study discontinuation within the window (not for death).
4.  Alive at the window: follow-up of at least `nWindowDays` days. This
    includes participants who died after the window.
5.  Alive prior to the window: follow-up shorter than `nWindowDays`.

Here is the classification for five participants, with the snapshot 200
days after the first randomization:

``` r

dfSubjects <- data.frame(
  subjid = paste0("P", 1:5),
  studyid = "S1",
  country = "US",
  invid = "0001",
  rgmn_dt = as.Date("2025-01-01") + c(0, 0, 0, 0, 150)
)
dfDeath <- data.frame(
  subjid = c("P1", "P2", "P3"),
  death_dy = c(12, 64, 140)
)

pd_Classify(
  dfSubjects,
  dfDeath,
  nWindowDays = 90,
  dSnapshotDate = as.Date("2025-07-20")
)[c("subjid", "Category", "death_dy", "follow_up")]
#> # A tibble: 5 × 4
#>   subjid Category                        death_dy follow_up
#>   <chr>  <fct>                              <dbl>     <dbl>
#> 1 P1     Death within 30 days                  12       200
#> 2 P2     Death within 31–90 days               64       200
#> 3 P3     Alive at 90 days                     140       200
#> 4 P4     Alive at 90 days                      NA       200
#> 5 P5     Alive, not yet 90 days on study       NA        50
```

P3 died on day 140, after the window, so it counts as alive at the
window. P5 was randomized 50 days before the snapshot, so it hasn’t
reached the window.

### What the report builds from it

| Part | Function |
|----|----|
| Overview figures | [`pd_OverviewStats()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_OverviewStats.md) |
| Category bars per study, country and site | [`pd_BucketRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketRows.md) with [`pd_BucketBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketBarSpec.md), drawn by [`gsm.vizr::bars()`](https://gilead-public.github.io/gsm.vizr/reference/bars.html). Colours and order come from [`pd_CategoryColors()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_CategoryColors.md) and [`pd_DisplayOrder()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_DisplayOrder.md). |
| Randomization-to-event scatter | [`pd_RandToDeathScatter()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_RandToDeathScatter.md) |
| Reasons for death, per country | [`pd_ReasonByCountry()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonByCountry.md), drawn with [`pd_ReasonBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonBarSpec.md) |
| Patient listing | [`pd_PatientListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_PatientListingData.md) and [`pd_PatientListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_PatientListing.md): `pat0015` rows with `Flag == 2`, joined to death details |
| Fatal AE listing | [`pd_FatalAEListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListingData.md) and [`pd_FatalAEListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListing.md): fatal AEs (outcome fatal, grade 5 or resulted in death) for participants in the patient listing, with relatedness from [`pd_SubjectFatalRelatedAE()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_SubjectFatalRelatedAE.md) |

Clicking a country bar filters the site charts and the reasons chart to
that country. As in the IP Monitoring report, the data for each country
is embedded in the page.

### Keep the window consistent

The charts recompute premature deaths from `Mapped_Death` using
`nWindowDays`. The patient listing uses the `pat0015` flags in
`dfResults`, which were computed with the workflow’s `WindowDays`. If
the two differ, the charts and the listing describe different
populations.
[`pd_CheckWindowConsistency()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_CheckWindowConsistency.md)
warns when the counts don’t match. The `report_prematuredeath` workflow
passes its own `WindowDays` (90) to the report.
