# gsm.kri v1.10.0

This minor release adds the Enrollment, Site Burden, SAE Timeliness and SDR Workload site KRIs and an action-weighted Adjusted Risk Score, redesigns the KRI reports and the Eligibility Overview, and adds category distributions to eight metrics for the CTQ Oversight Dashboard.

- Added the site-level Enrollment KRI `kri0021` (ENR): the site's share of the study's enrolled participants, flagged by rank within the study (Red for the top 10% of sites, Yellow for the next 10%) and weighted 8 and 4 in the Site Risk Score. Sites are scored with `gsm.core::Analyze_PercentileRank()` (Gilead-Public/gsm.core#235). The KRI is active but does not generate risk signals (#378).
- Added the site-level Site Burden KRI `kri0022` (SB): the number of active studies the site's PI is running across sponsors, from `Mapped_BURDEN`. Sites without DQS coverage count as 0 active studies. Red and Yellow weigh 4 and 2 in the Site Risk Score. It ships inactive with placeholder thresholds until they are signed off (#377).
- New site-level SAE Timeliness metric `kri0024` (SAET) for the Site Risk Score (#407, Gilead-BioStats/gsm.roadmap#451). The numerator counts late SAEs (`drv_sae_late_flag = "Y"`); the denominator counts all reported SAEs, including those with missing flags. There is no 90-day lookback or sequence-based status. Sites are scored using a binary normal approximation and adjusted z-scores. Sites without SAEs and studies without any assessable SAE flags get no result. The metric ships active and coverage-aware, with provisional upper-tail thresholds `"2,3"`, weights `"0,2,4"`, and a minimum of 3 reported SAEs pending sign-off. The workflow also declares the subject-level `drv_sae_exposure_period` from `Mapped_SUBJ` for downstream use; the metric calculation does not use it.
- Added the site-level SDR Workload KRI `kri0025` (SDR): participant visits pending source data review at sites with no interim monitoring visit (IMV) planned in the next six weeks, from `Mapped_SDRWORKLOAD`. `Analysis_Input` is one row per site (no participant-level `SubjectID`), and its numerator is 0 when an IMV is planned, so a planned IMV scores 0 (Green). Yellow is more than 15 pending visits and Red more than 20 (`Threshold: "16,21"`, configurable per study), weighted 2 and 4 in the Site Risk Score. Sites without product coverage (no pending count, or an IMV flag other than "Yes"/"No") get a 0 denominator and are dropped by `gsm.core::Transform_Rate()`, so they get no flag. It ships inactive until the Redshift SDR Workload product is available (#408, Gilead-BioStats/gsm.roadmap#451).
- Metrics can set `RiskScoreCoverageAware: true` in their metadata. `MakeWeights()` returns it as a `CoverageAware` column, and `CalculateRiskScore()` then adds the metric's maximum weight only to the denominators of groups with a result for it, so a site without data for the metric is not scored as if it were Green. `kri0025` uses it; other metrics' Site Risk Scores are unchanged (#408).
- Added `CalculateActionRiskScore()`, `MakeActionRiskScoreDetail()` and
  `MakeActionSummary()` for action-aware Site Risk Scores and per-KRI review
  detail (#280).
- Added `Analyze_ActionRiskScore()` and the `srs0002` workflow to calculate
  adjusted scores and detail from results and ActionLog inputs (#280).
- Added configurable recency windows, action-state weighting and snapshot-date
  scoring (#280).
- Extended `Report_KRI()` with adjacent comparison scores, review detail and
  action highlighting with a color legend (#280).
- Added configurable risk-score MetricIDs to cross-study summaries and widgets
  (#280).
- Added the adjacent Adjusted Risk Score column, recent-action highlighting and
  legend to `Widget_CrossStudyRiskScore()` and the cross-study example (#280).
- Added XLSX downloads to `Widget_CrossStudyRiskScore()`: a site summary
  of the collapsed view and a long site/study/KRI detail of the expanded rows,
  both following the current filters and sort (#280).
- Updated the site report example to use core's synthetic ActionLog (#280).
- `Report_FlagChange()` and the KRI report skip flag-change output when delta
  columns hold no previous snapshot, instead of listing every flag as changed
  (#280).
- `CalculateActionRiskScore()` now uses the same coverage-aware denominators as `CalculateRiskScore()`, so a site without data for a coverage-aware metric such as `kri0025` is no longer scored as if it were Green. `MakeActionRiskScoreDetail()` returns the `CoverageAware` column when `dfWeights` has it (#280, #408).
- The Site KRI, Country KRI and Cross-Study reports open with a header card and show the overview table on the first screen. The group highlight and the Cross-Study filters sit in a strip that stays visible while scrolling. `Report_KRI()` gains `strContext` and `strHowToRead`, and `kri_Header()` is exported (#410).
- The Site KRI and Cross-Study reports mark each KRI cell's action status with a small navy symbol instead of a coloured box. Flagged cells with no action in 90 days get their own mark, and 'No Action' reads 'No action needed' in the legend (#406).
- The Site KRI and Cross-Study reports shade each flagged KRI cell by the points it adds to the Adjusted Risk Score and state the points in the tooltip. A switch shows the number instead (#409).
- The Site KRI, Country KRI and Cross-Study overview tables no longer show the Red Flags and Amber Flags count columns. The Site KRI and Cross-Study reports open with action marks and score points turned off, each behind its own switch, and the points switch gains a Both option. Cross-Study site rows sit on a tinted band (#416).
- The Site KRI and Country KRI reports show the Flags over Time tab whenever the results span more than one snapshot, in the overview table's style (#410).
- Flag changes in the KRI report is a tab beside the overview table: a grid of previous flag by current flag and a table of the changes, by signal or by group, instead of an expandable list. Grid cells and the worsened, improved and first-flag counts filter the table (#415).
- Redesigned Eligibility Overview with linked study, country and site views, a criteria map, an exportable Ineligibility Listing, and optional pilot status and trend reporting (#371). Added study-level configuration via `elig_Setup()` (#390) and refined labels, EDC guidance, and chart layout (#397).
- The Study Discontinuation Rate metric (`kri0006`) adds an `Analysis_Distributions` output from `gsm.core::Input_Rate_Dist()`. It breaks down both discontinued participants (numerator) and enrolled participants (denominator) by the upstream `drv_study_disposition` field on `Mapped_SUBJ`. The metric's numerator, denominator, scores and flags are unchanged (#326).
- Seven more metrics add an `Analysis_Distributions` output from `gsm.core::Input_Rate_Dist()` for the CTQ Oversight Dashboard (Gilead-BioStats/gsm.roadmap#617). Each workflow only selects category columns from gsm.mapping; the metrics' numerators, denominators, scores and flags are unchanged.
  - Non-Important (`kri0003`) and Important (`kri0004`) Protocol Deviation Rate: deviations by PD category (`dvdecod` on `Mapped_PD`) (#364).
  - Premature Treatment Discontinuation Rate (`kri0007-2`): discontinued participants by the comma-separated `drv_premature_discontinuation_reason`, and dosed participants by `drv_drg_completion` (#361).
  - Screen Failure Rate (`kri0012`): screen failures by `sf_reason`, and screened participants by `drv_study_disposition`, both on `Mapped_ENROLL` so they count the same participants as the metric (#363).
  - Ineligibility (`kri0014`): violated criteria by `ietestcd` on `Mapped_IE` (criteria, not participants, are counted), and enrolled participants by `drv_eligibility_status` on `Mapped_SUBJ` (#361).
  - Premature Death Rate (`kri0015`): the deaths the metric counts (`death_dy` within `WindowDays`) by `drv_premature_death_status`, `drv_eligibility_status` and `drv_treatment_related_death` on `Mapped_Death`, so each breakdown adds up to the numerator (#362).
  - IP Non-Starter Rate (`kri0019`): enrolled participants by `ip_treatment_status` on `Mapped_IPNS` (#361).
- `kri0012`, `kri0014`, `kri0015` and `kri0019` need gsm.mapping's `sf_reason` and `drv_study_disposition` on `Mapped_ENROLL`, `drv_eligibility_status`, the premature death categories on `Mapped_Death` and `ip_treatment_status` (Gilead-Public/gsm.mapping#179, Gilead-Public/gsm.mapping#193, Gilead-Public/gsm.mapping#195, Gilead-Public/gsm.mapping#196 and Gilead-Public/gsm.mapping#197, delivered together in Gilead-Public/gsm.mapping#198). gsm.mapping moves from Suggests to Imports so its version floor is enforced, and gsm.kri now requires gsm.mapping v1.4.0, which ships Gilead-Public/gsm.mapping#198. Custom mappings must supply these columns, which may be all `NA`.
- Requires gsm.core v1.4.1 for `gsm.core::Analyze_PercentileRank()` (`kri0021`) and `gsm.core::Input_Rate_Dist()` (`Analysis_Distributions`), and gsm.mapping v1.4.0.
- The Screen Failure Rate metrics (`kri0012`, `cou0012`) count screen failures whether `enrollyn` arrives as `N` or `No`, matching gsm.mapping (Gilead-Public/gsm.mapping#207).
- `ipm_ClassifyParticipants()` no longer re-joins `Mapped_SUBJ` columns that `Mapped_IPNS` already carries. Since Gilead-Public/gsm.mapping#198 adds `drv_drg_completion` to `Mapped_IPNS`, the duplicate join had left every dosed participant as Treatment ongoing (#361).

# gsm.kri v1.9.0

This minor release adds the Repeat Measurements report and a Fatal AE Listing in the Premature Deaths report.

- Add the Repeat Measurements report for the repeat-measure KRIs (`kri0020a`-`f`, `cou0020a`-`f`): a study overview, site/country distribution, participant and measure listings, and a data table, with filters and adjustable participant flag rules. `Report_RepeatMeasurements()` renders it, and `workflow/4_modules/report_repeatmeasurements.yaml` is available as a workflow module (#340, #342, #343, #344, #345, #346, #347, #348).
- `Detect_ConsecutiveRepeats()` now shares its engine with the Repeat Measurements report. Output is unchanged for the bundled workflows, but records with a missing subject are dropped with a warning instead of erroring, character/factor dates are parsed as ISO dates (`YYYY-MM-DD`; other text dates error), and `strMeasureVal` must be a single non-missing value (#340).
- Metric workflows call `gsm.core::Analyze_NormalApprox()` and `gsm.core::Analyze_Identity()` with an explicit namespace (#353).
- Added an explicit `Flag` attribute to the country-level Normal Approximation metrics (`cou0001`-`cou0004`, `cou0012`) so every metric workflow pairs `Threshold` with `Flag`. Flagging output is unchanged (#369).
- The Premature Deaths report adds a Fatal AE Listing: one row per fatal adverse event
  for premature-death participants, with the MedDRA term, outcome and relatedness,
  filtered with the patient listing by country and site (`pd_FatalAEListing()`,
  `pd_FatalAEListingData()`). Fatal AEs are now identified by outcome (`aeout`),
  grade 5 (`aetoxgr`) or death flag (`aesdth`), with relatedness from `aereldrv`.
  Treatment Related shows Unknown when a fatal AE lacks relatedness (#304).
- The Premature Deaths report is restyled: summary cards replace the overview table, including a new
  Treatment-Related Deaths card that counts the patient listing's Treatment Related "Yes" rows; the
  filter strip is always shown, and the page uses the full window width (#304).

# gsm.kri v1.8.0

This minor release adds the IP Monitoring report and metrics (IP non-starters and premature treatment discontinuation) and the repeat-measure vital-sign KRIs.

- Refactored the Eligibility report workflow's module configuration and queries (#351).
- Add the IP monitoring report for IP non-starters and premature treatment discontinuations. Dosed participants are shown by study drug completion, including potential premature treatment discontinuations, and the participant listing shows study completion (#320, #332).
- Added the IP Non-Starters metric: `kri0019` (site) and `cou0019` (country) count
  participants who are Confirmed non-starters or Potential non-starters outside the
  window. One non-starter flags amber and two or more flag red (#258, #312).
- Added the Premature Treatment Discontinuation Rate metric: `kri0007-2` (site) and
  `cou0007-2` (country), that replaces `kri0007`/`cou0007` these stay
  available but inactive and no longer generate risk signals (#301, #331).
- The KRI report labels inactive metrics with an "Inactive" badge and lists them last
  (#325).
- New `Detect_ConsecutiveRepeats()` counts, per subject, rolling windows of
  consecutive identical measurements, for use with `gsm.core::Input_Rate()`
  (#307).
- New repeat-measure vital-sign metrics `kri0020a`-`f` (site) and
  `cou0020a`-`f` (country) for weight, heart rate, systolic/diastolic BP,
  respiratory rate, and temperature (#306).

# gsm.kri v1.7.0

This minor release moves every gsm.viz-backed chart onto gsm.vizr: the vendored gsm.viz
bundle and the legacy widget sources are gone, and the Premature Deaths and Eligibility
bar charts render through gsm.vizr. The Premature Deaths randomization-to-death scatters
stay on Plotly (#120).

**Breaking Changes:**

- `pd_BucketBar()` is removed (#264) — the Plotly bucket bar, left without a caller once
  the Premature Deaths report moved to gsm.viz. Use `pd_BucketBarSpec()` with
  `gsm.vizr::bars()`. Its aggregation is now the new exported `pd_BucketCounts()`, which
  emits only the (group, category) pairs that occur (`.drop = TRUE`) rather than
  `pd_BucketBar()`'s complete grid, so an empty category carries no zero-count row and
  the dynamic category axis can thin.
- gsm.kri now requires `gsm.qtl (>= 1.4.0)` for the gsm.vizr-backed eligibility charts,
  and takes a new dependency on `gsm.vizr (>= 0.1.0)`.

**Relocations to gsm.vizr:**

- Added `kri0019` (site) and `cou0019` (country), which report the rate of IP
  non-starters (subjects Confirmed or Potential-outside-window non-starters)
  per the upstream `drv_ip_nonstarter_status` derivation (#258).
- The legacy widget wrappers (`Widget_BarChart`, `Widget_ScatterPlot`, `Widget_TimeSeries`,
  `Widget_GroupOverview`), their Shiny bindings, `MakeChartConfig()`, and the shared
  widget-control JS/CSS moved to gsm.vizr (#291). gsm.kri re-exports every name, so
  existing callers are unaffected. The vendored `gsm.viz-2.4.1` bundle is retired;
  `Widget_CrossStudyRiskScore` now takes the bundle from
  `gsm.vizr::html_dependency_gsm_viz()`.
- The Premature Deaths bucket and reason barcharts render through `gsm.vizr::bars()` via
  the new `pd_BucketBarSpec()` / `pd_BucketRows()` / `pd_ReasonBarSpec()` /
  `pd_ReasonRows()` (#264, #288). The pilot wrappers `Widget_PrematureDeathBucketBar()` /
  `Widget_PrematureDeathReasonBar()` and their four Shiny bindings are removed; they were
  added after v1.6.1 and never shipped in a release. The hand-rolled count/percent toggle
  is replaced by gsm.viz's native position toggle, and a missing `OuterGroupID` now
  serializes to a real `null` instead of the literal string `"NA"`.
- The Eligibility report's 7 bar charts (Site, Country, Source, and the four Criteria/…
  tabs) render through gsm.qtl's `eligibility_groupBar()` / `eligibility_sourceBar()` /
  `criteria_groupBar()` instead of plotly (#286). The separate "Site (by %)" tab is folded
  into the Site chart's position toggle, matching the QTL report. `Report_Eligibility.Rmd`
  no longer loads `ggplot2`/`plotly`.

**Other:**

- New `update-gsm-viz-bundle` skill under `.github/skills/`, referenced from `AGENTS.md`
  (#282). It documents how to re-vendor the gsm.viz assets in gsm.vizr from a release tag
  or a pinned upstream commit, and how to re-run gsm.kri's `bundle-regression` browser
  spec afterwards. Repository tooling; not part of the installed package.
- Repository links updated from Gilead-BioStats to Gilead-Public (#284). Two sets of
  `Gilead-BioStats` references are intentionally kept: the `clindata` link in `README.md`,
  because that repository has not moved, and the `Gilead-BioStats/41` project board named
  by `.github/CONTRIBUTING.md` and the issue templates, which is org-level and shared with
  the other gsm packages.

# gsm.kri v1.6.1

This patch release removes the log4r package dependency, because the log4r package was archived on CRAN (#262).

- Add a reusable, interactive Site Risk Score overview to KRI reports and the cross-study SRS widget.

# gsm.kri v1.6.0

This minor release introduces the Premature Deaths reporting module and adds cross-study sorting and filtering capabilities.

**New Features:**

- Add Premature Deaths report module with interactive charts and patient listing (#221, #223)
  - Five-category classification of death timing via `pd_Classify()` (#246)
  - Bucket bar charts with count/percent toggle, on-bar labels, and range slider (#223, #246, #253)
  - Randomization-to-death scatter plot with fixed shared range across study/country/site views (#247)
  - Death-reason distribution chart with country-reactive filtering (#254)
  - Patient listing with site/country filter, eligibility status, and download button (#249)
  - Overview preamble with death-breakdown sub-line and ≤30 / 31–90 day split (#250, #252)
  - Sticky bucket-bar count/percent toggle and chip-strip filter UI (#253)
- Add patient-level premature-death workflow `pat0015` with configurable window (#221)
- Derive Treatment Related status from `deathcls` + fatal related AE (#248)
- Add eligibility status derivation via `pd_EligibilityStatus()` (#249, #250)
- Add sort-by-enrollment option to Cross-Study Site Risk Score widget
- Recalculate site metrics from the cross-study study filter selection

**Bug Fixes:**

- Fix country cross-filter and absent country key guard in premature-death charts (#222)
- Fix `cou0015` to exclude subjects without a randomization date from the cohort (#247)
- Fix plotly scalar-text bug by using `customdata` for hover tooltips
- Remove risk score weight from `cou0015` workflow
- Fix overlapping sticky bucket toggle placement in report (#253)
- Ignore inactive workflows (#237)


# gsm.kri v1.5.2

This patch release fixes report display issues on the pkgdown site and renders missing examples.

**Bug Fixes:**
- Fix overlapping summary table and text in Site/Country Report examples on the pkgdown site (#240)
- Render missing pkgdown examples (#228)

# gsm.kri v1.5.1

This patch release updates the GitHub action workflows to align with the new federated action framework in `gsm.utils`

# gsm.kri v1.5.0

This minor release includes new workflows/tests and CI automation, plus performance-focused improvements to the qcthat testing infrastructure.

**Changes:**
- Add test-data caching helpers and new tests (cache, pipe export, gt utilities), and refactor qual test data setup to use cached mapped data.
- Introduce new “Deaths in First 90 Days / Premature Death” KRI workflows (site + country) and expand Cross-Study SRS widget study filtering to multi-select.
- Migrate/replace qcthat GitHub Actions workflows.

# gsm.kri v1.4.1

This patch release addresses the following issues:

- Updates bug in cou0014 metric to use Identity method instead of Normal Approximation
- Converts example R scripts to Rmd format with proper indexing for documentation using new gsm.utils implementation
- Streamlines GitHub Actions workflow for releases

# gsm.kri v1.4.0

This minor release updates the comprehensive site risk score (SRS) functionality in gsm.kri v1.4.0, including calculation methods, cross-study visualization capabilities, and extensive test coverage. Additionally, this release does the following:
-	Introduces new visualization widgets for time series, bar charts, and cross-study risk score display
-	Expands vignette documentation with detailed SRS methodology and implementation examples
-	Adds comprehensive test suite covering all KRI types with updated YAML workflow configurations
- Adds new Inclusion/Exclusion Violation Rate KRI (0014)


# gsm.kri 1.3.2

This patch release addresses a bug that was impacting the country-level KRI report. 

# gsm.kri 1.3.1

This patch release addresses a bug related to the `gsm.viz` implementation of site risk score.

# gsm.kri 1.3.0

This release adds a new Site Risk Score metric that calculates weighted site-level risk across multiple KRIs. In short, the new default workflow has the following steps:  

- KRI Flags are given weights using the new `RiskScoreWeight` parameter in the `yaml` workflows for each KRI.
- Site-level risk scores are calculated using the new `CalculateRiskScore()` function. 
- Site Risk Scores are saved in a new Metric `srs0001` via a new standard workflow
- A column showing site risk scores has been added to the KRI report via update in `gsm.viz`

 See the new Site Risk Score vignette for full implementation details. Other minor updates are described below. 

Minor Updates:
- Update Issue Templates and Contributor Guidelines
- Add GitHub Actions for tarball creation upon release


# gsm.kri 1.2.2

This patch release fixes a bug in `Report_KRI.Rmd` that produced an error in LaTeX compilation of the report output.

# gsm.kri 1.2.1

This patch release addresses changes to an `.rda` object updated in `gsm.core` v1.1.3.

# gsm.kri 1.2.0

This minor release introduces new chart configuration functionality, refactors widget generation to support additional settings and unified output labels, and adds a new flag‐change report. Key changes:

- Add MakeChartConfig() helper and propagate ... into widgets and Visualize_Metric()
- Refactor widgets to return a labeled lWidget with output_label attribute
- Introduce Report_FlagChange() using updates from gsm.reporting v1.1.0

# gsm.kri 1.1.2

This patch release updates the following yaml files in `/2_metrics` to update default accrual thresholds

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


# gsm.kri 1.1.1

This patch release updates the description file to incorporate min version for `{gsm.core}`.


# gsm.kri v1.1.0

This minor release adds a new KRI along with a few other small fixes.

- PK Compliance Rate KRI workflows have been added as workflow 0013.
- Remove unnecessary lower bound thresholds for the Data Quality KRIs.
- All workflows now use the new FlagAccrual() functionality, so AccrualMetric and AccrualThreshold have been added to the `meta` of each yaml.


# gsm.kri v1.0.0

We are happy to announce the first major release of the `gsm.kri` package, which houses the metric and module workflows, as well as all visualization functions and widgets for the GSM pipeline.

### Key Enhancements:
- **Updated KRI Descriptions and Templates:**  
  The descriptions of Key Risk Indicators (KRIs) have been updated to improve clarity and understanding based on Risk Advisor feedback.
  [PR #27](https://github.com/Gilead-Public/gsm.kri/pull/27)


- **Qualification Report GitHub Actions (GHA):**  
  A new GitHub Actions workflow for generating qualification reports has been added, automating the process and ensuring better integration with the overall pipeline.  
  [PR #33](https://github.com/Gilead-Public/gsm.kri/pull/33) 

- **Update to gsm.viz 2.2:**  
  The package has been updated to use `gsm.viz` version 2.2, bringing new visualization capabilities and updates.  
  [PR #36](https://github.com/Gilead-Public/gsm.kri/pull/36)

- **Replacement of clindata with gsm.datasim:**  
  In line with updates across other GSM packages, `clindata` has been replaced with the `gsm.datasim` package.  
  [PR #34](https://github.com/Gilead-Public/gsm.kri/pull/34)

- **"How to Add a New KRI" Vignette:**  
  A new vignette has been added that provides a step-by-step guide on how to add a new KRI to the package, making it easier for users to extend and customize the package for their needs.  
  [PR #29](https://github.com/Gilead-Public/gsm.kri/pull/29)

### Other Updates:
- Several bug fixes have been applied to improve stability and functionality.

For more detailed information, please refer to the pull requests linked above.


# gsm.kri v0.0.1

This initial release migrates the KRI-specific functions, workflows, widgets and documentation from `{gsm}` to `{gsm.kri}`.
