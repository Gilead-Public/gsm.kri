# Check the selected rate denominator column

Validates a metric's per-study denominator selection before it is passed
to
[`gsm.core::Input_Rate()`](https://gilead-public.github.io/gsm.core/reference/Input_Rate.html),
and returns the selected column. Used by the Adverse Event Rate
(`kri0001`, `cou0001`) and Serious Adverse Event Rate (`kri0002`,
`cou0002`) workflows.

## Usage

``` r
CheckDenominatorCol(
  strDenominatorCol,
  vAllowedCols,
  dfDenominator,
  strDenominatorLabel = NULL,
  lSpec = NULL,
  strDomain = "Mapped_SUBJ"
)
```

## Arguments

- strDenominatorCol:

  `character` Selected denominator column, usually the workflow's
  `DenominatorCol` meta field.

- vAllowedCols:

  `character` Denominator columns the metric allows.

- dfDenominator:

  `data.frame` Denominator data, e.g. `Mapped_SUBJ`.

- strDenominatorLabel:

  `character` The workflow's `Denominator` meta label. Checked against
  the standard label of the selected column. Default: `NULL` (no check).

- lSpec:

  `list` Workflow spec. When provided, the selected column must be
  declared under `strDomain`. Default: `NULL` (no check).

- strDomain:

  `character` Name of the denominator domain in `lSpec`. Default:
  `"Mapped_SUBJ"`.

## Value

`character` `strDenominatorCol`, when every check passes.

## Details

A study selects the denominator from its Central Monitoring Plan by
editing three things together in its copy of the metric workflow:

1.  the `DenominatorCol` meta field, to one of the metric's allowed
    columns (`vAllowedCols` in the `gsm.kri::CheckDenominatorCol` step);

2.  the `Denominator` meta label, to the column's standard label below,
    because reports display it;

3.  the `Mapped_SUBJ` spec, which must declare the selected column.

The workflows default to `timeonstudy`, so results are unchanged until a
study selects another column. Standard labels:

- `timeonstudy`, `drv_time_on_study`:

  `"Days on Study"`

- `drv_time_on_treatment`:

  `"Days on Treatment"`

- `drv_sae_exposure_period`:

  `"Days in SAE Exposure Period"` (Serious Adverse Event Rate only)

## Examples

``` r
dfSubjects <- data.frame(
  subjid = c("S1", "S2"),
  timeonstudy = c(100L, 50L),
  drv_time_on_treatment = c(80L, NA)
)
CheckDenominatorCol(
  "drv_time_on_treatment",
  vAllowedCols = c("timeonstudy", "drv_time_on_study", "drv_time_on_treatment"),
  dfDenominator = dfSubjects,
  strDenominatorLabel = "Days on Treatment"
)
#> [1] "drv_time_on_treatment"
```
