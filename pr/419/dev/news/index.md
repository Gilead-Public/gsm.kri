# Changelog

## gsm.kri v1.10.0

This minor release adds the Enrollment, Site Burden, SAE Timeliness and
SDR Workload site KRIs and an action-weighted Adjusted Risk Score,
redesigns the KRI reports and the Eligibility Overview, and adds
category distributions to eight metrics for the CTQ Oversight Dashboard.

- Added the site-level Enrollment KRI `kri0021` (ENR), flagging sites by
  their rank within the study; it is active but does not generate risk
  signals
  ([\#378](https://github.com/Gilead-Public/gsm.kri/issues/378)).

- Added the site-level Site Burden KRI `kri0022` (SB), counting the
  active studies the site’s PI is running; it ships inactive with
  placeholder thresholds
  ([\#377](https://github.com/Gilead-Public/gsm.kri/issues/377)).

- Added the site-level SAE Timeliness KRI `kri0024` (SAET), the share of
  a site’s SAEs reported late, with provisional thresholds
  ([\#407](https://github.com/Gilead-Public/gsm.kri/issues/407)).

- Added the site-level SDR Workload KRI `kri0025` (SDR), counting visits
  pending source data review at sites with no upcoming IMV; it ships
  inactive until its data product is available
  ([\#408](https://github.com/Gilead-Public/gsm.kri/issues/408)).

- Metrics can set `RiskScoreCoverageAware: true` so sites without data
  for the metric are not scored as if they were Green
  ([\#408](https://github.com/Gilead-Public/gsm.kri/issues/408)).

- Added an action-aware Adjusted Risk Score:
  [`CalculateActionRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/CalculateActionRiskScore.md),
  [`MakeActionRiskScoreDetail()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeActionRiskScoreDetail.md),
  [`MakeActionSummary()`](https://gilead-public.github.io/gsm.kri/dev/reference/MakeActionSummary.md),
  [`Analyze_ActionRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Analyze_ActionRiskScore.md)
  and the `srs0002` workflow, with configurable recency windows and
  action-state weighting
  ([\#280](https://github.com/Gilead-Public/gsm.kri/issues/280)).

- [`CalculateActionRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/CalculateActionRiskScore.md)
  uses the same coverage-aware denominators as
  [`CalculateRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/CalculateRiskScore.md)
  ([\#280](https://github.com/Gilead-Public/gsm.kri/issues/280),
  [\#408](https://github.com/Gilead-Public/gsm.kri/issues/408)).

- [`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md)
  and
  [`Widget_CrossStudyRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore.md)
  show the Adjusted Risk Score beside the Site Risk Score, with
  recent-action highlighting, review detail and configurable risk-score
  MetricIDs
  ([\#280](https://github.com/Gilead-Public/gsm.kri/issues/280)).

- [`Widget_CrossStudyRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/Widget_CrossStudyRiskScore.md)
  adds XLSX downloads of the site summary and the site/study/KRI detail
  ([\#280](https://github.com/Gilead-Public/gsm.kri/issues/280)).

- [`Report_FlagChange()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_FlagChange.md)
  and the KRI report skip flag-change output when there is no previous
  snapshot, instead of listing every flag as changed
  ([\#280](https://github.com/Gilead-Public/gsm.kri/issues/280)).

- The Site KRI, Country KRI and Cross-Study reports open with a header
  card and the overview table, and keep filters in a sticky strip;
  [`Report_KRI()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_KRI.md)
  gains `strContext` and `strHowToRead`, and
  [`kri_Header()`](https://gilead-public.github.io/gsm.kri/dev/reference/kri_Header.md)
  is exported
  ([\#410](https://github.com/Gilead-Public/gsm.kri/issues/410)).

- The Site KRI and Country KRI reports show the Flags over Time tab
  whenever results span more than one snapshot
  ([\#410](https://github.com/Gilead-Public/gsm.kri/issues/410)).

- The Site KRI and Cross-Study reports mark each KRI cell’s action
  status with a small symbol instead of a coloured box
  ([\#406](https://github.com/Gilead-Public/gsm.kri/issues/406)).

- The Site KRI and Cross-Study reports can shade flagged KRI cells by
  the points they add to the Adjusted Risk Score
  ([\#409](https://github.com/Gilead-Public/gsm.kri/issues/409)).

- The KRI overview tables drop the Red and Amber Flags count columns,
  and action marks and score points start switched off
  ([\#416](https://github.com/Gilead-Public/gsm.kri/issues/416)).

- Flag changes in the KRI report are now a tab with a
  previous-by-current flag grid and a filterable table of changes
  ([\#415](https://github.com/Gilead-Public/gsm.kri/issues/415)).

- Redesigned the Eligibility Overview with linked study, country and
  site views, a criteria map, an exportable Ineligibility Listing and
  optional pilot reporting
  ([\#371](https://github.com/Gilead-Public/gsm.kri/issues/371),
  [\#397](https://github.com/Gilead-Public/gsm.kri/issues/397)).

- Added
  [`elig_Setup()`](https://gilead-public.github.io/gsm.kri/dev/reference/elig_Setup.md)
  for study-level Eligibility Overview configuration
  ([\#390](https://github.com/Gilead-Public/gsm.kri/issues/390)).

- The Study Discontinuation Rate metric (`kri0006`) adds an
  `Analysis_Distributions` output by study disposition
  ([\#326](https://github.com/Gilead-Public/gsm.kri/issues/326)).

- The Protocol Deviation Rate metrics (`kri0003`, `kri0004`) add an
  `Analysis_Distributions` output by PD category
  ([\#364](https://github.com/Gilead-Public/gsm.kri/issues/364)).

- The Premature Treatment Discontinuation (`kri0007-2`), Ineligibility
  (`kri0014`) and IP Non-Starter (`kri0019`) metrics add
  `Analysis_Distributions` outputs
  ([\#361](https://github.com/Gilead-Public/gsm.kri/issues/361)).

- The Premature Death Rate metric (`kri0015`) adds an
  `Analysis_Distributions` output by premature death, eligibility and
  treatment-related death categories
  ([\#362](https://github.com/Gilead-Public/gsm.kri/issues/362)).

- The Screen Failure Rate metric (`kri0012`) adds an
  `Analysis_Distributions` output by screen-failure reason and study
  disposition
  ([\#363](https://github.com/Gilead-Public/gsm.kri/issues/363)).

- [`ipm_ClassifyParticipants()`](https://gilead-public.github.io/gsm.kri/dev/reference/ipm_ClassifyParticipants.md)
  no longer re-joins `Mapped_SUBJ` columns that `Mapped_IPNS` already
  carries, which had left every dosed participant as Treatment ongoing
  ([\#361](https://github.com/Gilead-Public/gsm.kri/issues/361)).

- Requires gsm.core v1.4.1
  ([\#326](https://github.com/Gilead-Public/gsm.kri/issues/326),
  [\#378](https://github.com/Gilead-Public/gsm.kri/issues/378)).

- gsm.mapping moves from Suggests to Imports, and gsm.kri now requires
  gsm.mapping v1.4.0; custom mappings must supply the new category
  columns, which may be all `NA`
  ([\#361](https://github.com/Gilead-Public/gsm.kri/issues/361),
  [\#362](https://github.com/Gilead-Public/gsm.kri/issues/362),
  [\#363](https://github.com/Gilead-Public/gsm.kri/issues/363)).

- The Screen Failure Rate metrics (`kri0012`, `cou0012`) count screen
  failures whether `enrollyn` is `N` or `No`.

## gsm.kri v1.9.0

This minor release adds the Repeat Measurements report and a Fatal AE
Listing in the Premature Deaths report.

- Add the Repeat Measurements report for the repeat-measure KRIs
  (`kri0020a`-`f`, `cou0020a`-`f`): a study overview, site/country
  distribution, participant and measure listings, and a data table, with
  filters and adjustable participant flag rules.
  [`Report_RepeatMeasurements()`](https://gilead-public.github.io/gsm.kri/dev/reference/Report_RepeatMeasurements.md)
  renders it, and `workflow/4_modules/report_repeatmeasurements.yaml` is
  available as a workflow module
  ([\#340](https://github.com/Gilead-Public/gsm.kri/issues/340),
  [\#342](https://github.com/Gilead-Public/gsm.kri/issues/342),
  [\#343](https://github.com/Gilead-Public/gsm.kri/issues/343),
  [\#344](https://github.com/Gilead-Public/gsm.kri/issues/344),
  [\#345](https://github.com/Gilead-Public/gsm.kri/issues/345),
  [\#346](https://github.com/Gilead-Public/gsm.kri/issues/346),
  [\#347](https://github.com/Gilead-Public/gsm.kri/issues/347),
  [\#348](https://github.com/Gilead-Public/gsm.kri/issues/348)).
- [`Detect_ConsecutiveRepeats()`](https://gilead-public.github.io/gsm.kri/dev/reference/Detect_ConsecutiveRepeats.md)
  now shares its engine with the Repeat Measurements report. Output is
  unchanged for the bundled workflows, but records with a missing
  subject are dropped with a warning instead of erroring,
  character/factor dates are parsed as ISO dates (`YYYY-MM-DD`; other
  text dates error), and `strMeasureVal` must be a single non-missing
  value ([\#340](https://github.com/Gilead-Public/gsm.kri/issues/340)).
- Metric workflows call
  [`gsm.core::Analyze_NormalApprox()`](https://gilead-public.github.io/gsm.core/reference/Analyze_NormalApprox.html)
  and
  [`gsm.core::Analyze_Identity()`](https://gilead-public.github.io/gsm.core/reference/Analyze_Identity.html)
  with an explicit namespace
  ([\#353](https://github.com/Gilead-Public/gsm.kri/issues/353)).
- Added an explicit `Flag` attribute to the country-level Normal
  Approximation metrics (`cou0001`-`cou0004`, `cou0012`) so every metric
  workflow pairs `Threshold` with `Flag`. Flagging output is unchanged
  ([\#369](https://github.com/Gilead-Public/gsm.kri/issues/369)).
- The Premature Deaths report adds a Fatal AE Listing: one row per fatal
  adverse event for premature-death participants, with the MedDRA term,
  outcome and relatedness, filtered with the patient listing by country
  and site
  ([`pd_FatalAEListing()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListing.md),
  [`pd_FatalAEListingData()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_FatalAEListingData.md)).
  Fatal AEs are now identified by outcome (`aeout`), grade 5 (`aetoxgr`)
  or death flag (`aesdth`), with relatedness from `aereldrv`. Treatment
  Related shows Unknown when a fatal AE lacks relatedness
  ([\#304](https://github.com/Gilead-Public/gsm.kri/issues/304)).
- The Premature Deaths report is restyled: summary cards replace the
  overview table, including a new Treatment-Related Deaths card that
  counts the patient listing’s Treatment Related “Yes” rows; the filter
  strip is always shown, and the page uses the full window width
  ([\#304](https://github.com/Gilead-Public/gsm.kri/issues/304)).

## gsm.kri v1.8.0

This minor release adds the IP Monitoring report and metrics (IP
non-starters and premature treatment discontinuation) and the
repeat-measure vital-sign KRIs.

- Refactored the Eligibility report workflow’s module configuration and
  queries
  ([\#351](https://github.com/Gilead-Public/gsm.kri/issues/351)).
- Add the IP monitoring report for IP non-starters and premature
  treatment discontinuations. Dosed participants are shown by study drug
  completion, including potential premature treatment discontinuations,
  and the participant listing shows study completion
  ([\#320](https://github.com/Gilead-Public/gsm.kri/issues/320),
  [\#332](https://github.com/Gilead-Public/gsm.kri/issues/332)).
- Added the IP Non-Starters metric: `kri0019` (site) and `cou0019`
  (country) count participants who are Confirmed non-starters or
  Potential non-starters outside the window. One non-starter flags amber
  and two or more flag red
  ([\#258](https://github.com/Gilead-Public/gsm.kri/issues/258),
  [\#312](https://github.com/Gilead-Public/gsm.kri/issues/312)).
- Added the Premature Treatment Discontinuation Rate metric: `kri0007-2`
  (site) and `cou0007-2` (country), that replaces `kri0007`/`cou0007`
  these stay available but inactive and no longer generate risk signals
  ([\#301](https://github.com/Gilead-Public/gsm.kri/issues/301),
  [\#331](https://github.com/Gilead-Public/gsm.kri/issues/331)).
- The KRI report labels inactive metrics with an “Inactive” badge and
  lists them last
  ([\#325](https://github.com/Gilead-Public/gsm.kri/issues/325)).
- New
  [`Detect_ConsecutiveRepeats()`](https://gilead-public.github.io/gsm.kri/dev/reference/Detect_ConsecutiveRepeats.md)
  counts, per subject, rolling windows of consecutive identical
  measurements, for use with
  [`gsm.core::Input_Rate()`](https://gilead-public.github.io/gsm.core/reference/Input_Rate.html)
  ([\#307](https://github.com/Gilead-Public/gsm.kri/issues/307)).
- New repeat-measure vital-sign metrics `kri0020a`-`f` (site) and
  `cou0020a`-`f` (country) for weight, heart rate, systolic/diastolic
  BP, respiratory rate, and temperature
  ([\#306](https://github.com/Gilead-Public/gsm.kri/issues/306)).

## gsm.kri v1.7.0

This minor release moves every gsm.viz-backed chart onto gsm.vizr: the
vendored gsm.viz bundle and the legacy widget sources are gone, and the
Premature Deaths and Eligibility bar charts render through gsm.vizr. The
Premature Deaths randomization-to-death scatters stay on Plotly
([\#120](https://github.com/Gilead-Public/gsm.kri/issues/120)).

**Breaking Changes:**

- `pd_BucketBar()` is removed
  ([\#264](https://github.com/Gilead-Public/gsm.kri/issues/264)) — the
  Plotly bucket bar, left without a caller once the Premature Deaths
  report moved to gsm.viz. Use
  [`pd_BucketBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketBarSpec.md)
  with
  [`gsm.vizr::bars()`](https://gilead-public.github.io/gsm.vizr/reference/bars.html).
  Its aggregation is now the new exported
  [`pd_BucketCounts()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketCounts.md),
  which emits only the (group, category) pairs that occur
  (`.drop = TRUE`) rather than `pd_BucketBar()`’s complete grid, so an
  empty category carries no zero-count row and the dynamic category axis
  can thin.
- gsm.kri now requires `gsm.qtl (>= 1.4.0)` for the gsm.vizr-backed
  eligibility charts, and takes a new dependency on
  `gsm.vizr (>= 0.1.0)`.

**Relocations to gsm.vizr:**

- Added `kri0019` (site) and `cou0019` (country), which report the rate
  of IP non-starters (subjects Confirmed or Potential-outside-window
  non-starters) per the upstream `drv_ip_nonstarter_status` derivation
  ([\#258](https://github.com/Gilead-Public/gsm.kri/issues/258)).
- The legacy widget wrappers (`Widget_BarChart`, `Widget_ScatterPlot`,
  `Widget_TimeSeries`, `Widget_GroupOverview`), their Shiny bindings,
  [`MakeChartConfig()`](https://gilead-public.github.io/gsm.vizr/reference/MakeChartConfig.html),
  and the shared widget-control JS/CSS moved to gsm.vizr
  ([\#291](https://github.com/Gilead-Public/gsm.kri/issues/291)).
  gsm.kri re-exports every name, so existing callers are unaffected. The
  vendored `gsm.viz-2.4.1` bundle is retired;
  `Widget_CrossStudyRiskScore` now takes the bundle from
  [`gsm.vizr::html_dependency_gsm_viz()`](https://gilead-public.github.io/gsm.vizr/reference/html_dependency_gsm_viz.html).
- The Premature Deaths bucket and reason barcharts render through
  [`gsm.vizr::bars()`](https://gilead-public.github.io/gsm.vizr/reference/bars.html)
  via the new
  [`pd_BucketBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketBarSpec.md)
  /
  [`pd_BucketRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_BucketRows.md)
  /
  [`pd_ReasonBarSpec()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonBarSpec.md)
  /
  [`pd_ReasonRows()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_ReasonRows.md)
  ([\#264](https://github.com/Gilead-Public/gsm.kri/issues/264),
  [\#288](https://github.com/Gilead-Public/gsm.kri/issues/288)). The
  pilot wrappers `Widget_PrematureDeathBucketBar()` /
  `Widget_PrematureDeathReasonBar()` and their four Shiny bindings are
  removed; they were added after v1.6.1 and never shipped in a release.
  The hand-rolled count/percent toggle is replaced by gsm.viz’s native
  position toggle, and a missing `OuterGroupID` now serializes to a real
  `null` instead of the literal string `"NA"`.
- The Eligibility report’s 7 bar charts (Site, Country, Source, and the
  four Criteria/… tabs) render through gsm.qtl’s
  `eligibility_groupBar()` / `eligibility_sourceBar()` /
  `criteria_groupBar()` instead of plotly
  ([\#286](https://github.com/Gilead-Public/gsm.kri/issues/286)). The
  separate “Site (by %)” tab is folded into the Site chart’s position
  toggle, matching the QTL report. `Report_Eligibility.Rmd` no longer
  loads `ggplot2`/`plotly`.

**Other:**

- New `update-gsm-viz-bundle` skill under `.github/skills/`, referenced
  from `AGENTS.md`
  ([\#282](https://github.com/Gilead-Public/gsm.kri/issues/282)). It
  documents how to re-vendor the gsm.viz assets in gsm.vizr from a
  release tag or a pinned upstream commit, and how to re-run gsm.kri’s
  `bundle-regression` browser spec afterwards. Repository tooling; not
  part of the installed package.
- Repository links updated from Gilead-BioStats to Gilead-Public
  ([\#284](https://github.com/Gilead-Public/gsm.kri/issues/284)). Two
  sets of `Gilead-BioStats` references are intentionally kept: the
  `clindata` link in `README.md`, because that repository has not moved,
  and the `Gilead-BioStats/41` project board named by
  `.github/CONTRIBUTING.md` and the issue templates, which is org-level
  and shared with the other gsm packages.

## gsm.kri v1.6.1

This patch release removes the log4r package dependency, because the
log4r package was archived on CRAN
([\#262](https://github.com/Gilead-Public/gsm.kri/issues/262)).

- Add a reusable, interactive Site Risk Score overview to KRI reports
  and the cross-study SRS widget.

## gsm.kri v1.6.0

This minor release introduces the Premature Deaths reporting module and
adds cross-study sorting and filtering capabilities.

**New Features:**

- Add Premature Deaths report module with interactive charts and patient
  listing ([\#221](https://github.com/Gilead-Public/gsm.kri/issues/221),
  [\#223](https://github.com/Gilead-Public/gsm.kri/issues/223))
  - Five-category classification of death timing via
    [`pd_Classify()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_Classify.md)
    ([\#246](https://github.com/Gilead-Public/gsm.kri/issues/246))
  - Bucket bar charts with count/percent toggle, on-bar labels, and
    range slider
    ([\#223](https://github.com/Gilead-Public/gsm.kri/issues/223),
    [\#246](https://github.com/Gilead-Public/gsm.kri/issues/246),
    [\#253](https://github.com/Gilead-Public/gsm.kri/issues/253))
  - Randomization-to-death scatter plot with fixed shared range across
    study/country/site views
    ([\#247](https://github.com/Gilead-Public/gsm.kri/issues/247))
  - Death-reason distribution chart with country-reactive filtering
    ([\#254](https://github.com/Gilead-Public/gsm.kri/issues/254))
  - Patient listing with site/country filter, eligibility status, and
    download button
    ([\#249](https://github.com/Gilead-Public/gsm.kri/issues/249))
  - Overview preamble with death-breakdown sub-line and ≤30 / 31–90 day
    split ([\#250](https://github.com/Gilead-Public/gsm.kri/issues/250),
    [\#252](https://github.com/Gilead-Public/gsm.kri/issues/252))
  - Sticky bucket-bar count/percent toggle and chip-strip filter UI
    ([\#253](https://github.com/Gilead-Public/gsm.kri/issues/253))
- Add patient-level premature-death workflow `pat0015` with configurable
  window ([\#221](https://github.com/Gilead-Public/gsm.kri/issues/221))
- Derive Treatment Related status from `deathcls` + fatal related AE
  ([\#248](https://github.com/Gilead-Public/gsm.kri/issues/248))
- Add eligibility status derivation via
  [`pd_EligibilityStatus()`](https://gilead-public.github.io/gsm.kri/dev/reference/pd_EligibilityStatus.md)
  ([\#249](https://github.com/Gilead-Public/gsm.kri/issues/249),
  [\#250](https://github.com/Gilead-Public/gsm.kri/issues/250))
- Add sort-by-enrollment option to Cross-Study Site Risk Score widget
- Recalculate site metrics from the cross-study study filter selection

**Bug Fixes:**

- Fix country cross-filter and absent country key guard in
  premature-death charts
  ([\#222](https://github.com/Gilead-Public/gsm.kri/issues/222))
- Fix `cou0015` to exclude subjects without a randomization date from
  the cohort
  ([\#247](https://github.com/Gilead-Public/gsm.kri/issues/247))
- Fix plotly scalar-text bug by using `customdata` for hover tooltips
- Remove risk score weight from `cou0015` workflow
- Fix overlapping sticky bucket toggle placement in report
  ([\#253](https://github.com/Gilead-Public/gsm.kri/issues/253))
- Ignore inactive workflows
  ([\#237](https://github.com/Gilead-Public/gsm.kri/issues/237))

## gsm.kri v1.5.2

This patch release fixes report display issues on the pkgdown site and
renders missing examples.

**Bug Fixes:** - Fix overlapping summary table and text in Site/Country
Report examples on the pkgdown site
([\#240](https://github.com/Gilead-Public/gsm.kri/issues/240)) - Render
missing pkgdown examples
([\#228](https://github.com/Gilead-Public/gsm.kri/issues/228))

## gsm.kri v1.5.1

This patch release updates the GitHub action workflows to align with the
new federated action framework in `gsm.utils`

## gsm.kri v1.5.0

This minor release includes new workflows/tests and CI automation, plus
performance-focused improvements to the qcthat testing infrastructure.

**Changes:** - Add test-data caching helpers and new tests (cache, pipe
export, gt utilities), and refactor qual test data setup to use cached
mapped data. - Introduce new “Deaths in First 90 Days / Premature Death”
KRI workflows (site + country) and expand Cross-Study SRS widget study
filtering to multi-select. - Migrate/replace qcthat GitHub Actions
workflows.

## gsm.kri v1.4.1

This patch release addresses the following issues:

- Updates bug in cou0014 metric to use Identity method instead of Normal
  Approximation
- Converts example R scripts to Rmd format with proper indexing for
  documentation using new gsm.utils implementation
- Streamlines GitHub Actions workflow for releases

## gsm.kri v1.4.0

This minor release updates the comprehensive site risk score (SRS)
functionality in gsm.kri v1.4.0, including calculation methods,
cross-study visualization capabilities, and extensive test coverage.
Additionally, this release does the following: - Introduces new
visualization widgets for time series, bar charts, and cross-study risk
score display - Expands vignette documentation with detailed SRS
methodology and implementation examples - Adds comprehensive test suite
covering all KRI types with updated YAML workflow configurations - Adds
new Inclusion/Exclusion Violation Rate KRI (0014)

## gsm.kri 1.3.2

This patch release addresses a bug that was impacting the country-level
KRI report.

## gsm.kri 1.3.1

This patch release addresses a bug related to the `gsm.viz`
implementation of site risk score.

## gsm.kri 1.3.0

This release adds a new Site Risk Score metric that calculates weighted
site-level risk across multiple KRIs. In short, the new default workflow
has the following steps:

- KRI Flags are given weights using the new `RiskScoreWeight` parameter
  in the `yaml` workflows for each KRI.
- Site-level risk scores are calculated using the new
  [`CalculateRiskScore()`](https://gilead-public.github.io/gsm.kri/dev/reference/CalculateRiskScore.md)
  function.
- Site Risk Scores are saved in a new Metric `srs0001` via a new
  standard workflow
- A column showing site risk scores has been added to the KRI report via
  update in `gsm.viz`

See the new Site Risk Score vignette for full implementation details.
Other minor updates are described below.

Minor Updates: - Update Issue Templates and Contributor Guidelines - Add
GitHub Actions for tarball creation upon release

## gsm.kri 1.2.2

This patch release fixes a bug in `Report_KRI.Rmd` that produced an
error in LaTeX compilation of the report output.

## gsm.kri 1.2.1

This patch release addresses changes to an `.rda` object updated in
`gsm.core` v1.1.3.

## gsm.kri 1.2.0

This minor release introduces new chart configuration functionality,
refactors widget generation to support additional settings and unified
output labels, and adds a new flag‐change report. Key changes:

- Add MakeChartConfig() helper and propagate … into widgets and
  Visualize_Metric()
- Refactor widgets to return a labeled lWidget with output_label
  attribute
- Introduce Report_FlagChange() using updates from gsm.reporting v1.1.0

## gsm.kri 1.1.2

This patch release updates the following yaml files in `/2_metrics` to
update default accrual thresholds

- kri0005.yaml
- kri0006.yaml
- kri0007.yaml
- kri0008.yaml
- kri0009.yaml
- kri0010.yaml
- kri0011.yaml
- cou0005.yaml
- cou0006.yaml
- cou0007.yaml
- cou0008.yaml
- cou0009.yaml
- cou0010.yaml
- cou0011.yaml

## gsm.kri 1.1.1

This patch release updates the description file to incorporate min
version for [gsm.core](https://gilead-public.github.io/gsm.core).

## gsm.kri v1.1.0

This minor release adds a new KRI along with a few other small fixes.

- PK Compliance Rate KRI workflows have been added as workflow 0013.
- Remove unnecessary lower bound thresholds for the Data Quality KRIs.
- All workflows now use the new FlagAccrual() functionality, so
  AccrualMetric and AccrualThreshold have been added to the `meta` of
  each yaml.

## gsm.kri v1.0.0

We are happy to announce the first major release of the `gsm.kri`
package, which houses the metric and module workflows, as well as all
visualization functions and widgets for the GSM pipeline.

#### Key Enhancements:

- **Updated KRI Descriptions and Templates:**  
  The descriptions of Key Risk Indicators (KRIs) have been updated to
  improve clarity and understanding based on Risk Advisor feedback.
  [PR](https://github.com/Gilead-Public/gsm.kri/pull/27)
  [\#27](https://github.com/Gilead-Public/gsm.kri/issues/27)

- **Qualification Report GitHub Actions (GHA):**  
  A new GitHub Actions workflow for generating qualification reports has
  been added, automating the process and ensuring better integration
  with the overall pipeline.  
  [PR](https://github.com/Gilead-Public/gsm.kri/pull/33)
  [\#33](https://github.com/Gilead-Public/gsm.kri/issues/33)

- **Update to gsm.viz 2.2:**  
  The package has been updated to use `gsm.viz` version 2.2, bringing
  new visualization capabilities and updates.  
  [PR](https://github.com/Gilead-Public/gsm.kri/pull/36)
  [\#36](https://github.com/Gilead-Public/gsm.kri/issues/36)

- **Replacement of clindata with gsm.datasim:**  
  In line with updates across other GSM packages, `clindata` has been
  replaced with the `gsm.datasim` package.  
  [PR](https://github.com/Gilead-Public/gsm.kri/pull/34)
  [\#34](https://github.com/Gilead-Public/gsm.kri/issues/34)

- **“How to Add a New KRI” Vignette:**  
  A new vignette has been added that provides a step-by-step guide on
  how to add a new KRI to the package, making it easier for users to
  extend and customize the package for their needs.  
  [PR](https://github.com/Gilead-Public/gsm.kri/pull/29)
  [\#29](https://github.com/Gilead-Public/gsm.kri/issues/29)

#### Other Updates:

- Several bug fixes have been applied to improve stability and
  functionality.

For more detailed information, please refer to the pull requests linked
above.

## gsm.kri v0.0.1

This initial release migrates the KRI-specific functions, workflows,
widgets and documentation from `{gsm}` to
[gsm.kri](https://github.com/Gilead-Public/gsm.kri).
