#' Check the selected rate denominator column
#'
#' @description
#' Validates a metric's per-study denominator selection before it is passed to
#' [gsm.core::Input_Rate()], and returns the selected column. Used by the
#' Adverse Event Rate (`kri0001`, `cou0001`) and Serious Adverse Event Rate
#' (`kri0002`, `cou0002`) workflows.
#'
#' @details
#' A study selects the denominator from its Central Monitoring Plan by editing
#' three things together in its copy of the metric workflow:
#' \enumerate{
#'   \item the `DenominatorCol` meta field, to one of the metric's allowed
#'     columns (`vAllowedCols` in the `gsm.kri::CheckDenominatorCol` step);
#'   \item the `Denominator` meta label, to the column's standard label below,
#'     because reports display it;
#'   \item the `Mapped_SUBJ` spec, which must declare the selected column.
#' }
#'
#' The workflows default to `timeonstudy`, so results are unchanged until a
#' study selects another column. Standard labels:
#' \describe{
#'   \item{`timeonstudy`, `drv_time_on_study`}{`"Days on Study"`}
#'   \item{`drv_time_on_treatment`}{`"Days on Treatment"`}
#'   \item{`drv_sae_exposure_period`}{`"Days in SAE Exposure Period"`
#'     (Serious Adverse Event Rate only)}
#' }
#'
#' @param strDenominatorCol `character` Selected denominator column, usually
#'   the workflow's `DenominatorCol` meta field.
#' @param vAllowedCols `character` Denominator columns the metric allows.
#' @param dfDenominator `data.frame` Denominator data, e.g. `Mapped_SUBJ`.
#' @param strDenominatorLabel `character` The workflow's `Denominator` meta
#'   label. Checked against the standard label of the selected column. Default:
#'   `NULL` (no check).
#' @param lSpec `list` Workflow spec. When provided, the selected column must be
#'   declared under `strDomain`. Default: `NULL` (no check).
#' @param strDomain `character` Name of the denominator domain in `lSpec`.
#'   Default: `"Mapped_SUBJ"`.
#'
#' @return `character` `strDenominatorCol`, when every check passes.
#'
#' @examples
#' dfSubjects <- data.frame(
#'   subjid = c("S1", "S2"),
#'   timeonstudy = c(100L, 50L),
#'   drv_time_on_treatment = c(80L, NA)
#' )
#' CheckDenominatorCol(
#'   "drv_time_on_treatment",
#'   vAllowedCols = c("timeonstudy", "drv_time_on_study", "drv_time_on_treatment"),
#'   dfDenominator = dfSubjects,
#'   strDenominatorLabel = "Days on Treatment"
#' )
#'
#' @export
CheckDenominatorCol <- function(
  strDenominatorCol,
  vAllowedCols,
  dfDenominator,
  strDenominatorLabel = NULL,
  lSpec = NULL,
  strDomain = "Mapped_SUBJ"
) {
  if (
    !is.character(strDenominatorCol) ||
      length(strDenominatorCol) != 1 ||
      is.na(strDenominatorCol) ||
      !nzchar(strDenominatorCol)
  ) {
    cli::cli_abort(
      "{.arg strDenominatorCol} must be a single column name, set by the {.field DenominatorCol} meta field."
    )
  }
  if (!strDenominatorCol %in% vAllowedCols) {
    cli::cli_abort(c(
      "Denominator column {.val {strDenominatorCol}} is not allowed for this metric.",
      i = "Set {.field DenominatorCol} to one of {.val {vAllowedCols}}."
    ))
  }
  if (!is.null(lSpec) && !strDenominatorCol %in% names(lSpec[[strDomain]])) {
    cli::cli_abort(c(
      "Denominator column {.val {strDenominatorCol}} is not declared in the {.field {strDomain}} spec.",
      i = "Declare it under {.field spec: {strDomain}} when changing {.field DenominatorCol}."
    ))
  }
  if (!strDenominatorCol %in% names(dfDenominator)) {
    cli::cli_abort(c(
      "Denominator column {.val {strDenominatorCol}} is missing from {.arg dfDenominator}.",
      i = "Check that {.field {strDomain}} carries it."
    ))
  }
  if (!is.numeric(dfDenominator[[strDenominatorCol]])) {
    cli::cli_abort(
      "Denominator column {.val {strDenominatorCol}} must be numeric, not {.cls {class(dfDenominator[[strDenominatorCol]])}}."
    )
  }
  strExpected <- unname(.denominator_labels[strDenominatorCol])
  if (
    !is.null(strDenominatorLabel) &&
      !is.na(strExpected) &&
      !identical(strDenominatorLabel, strExpected)
  ) {
    cli::cli_abort(c(
      "The {.field Denominator} label {.val {strDenominatorLabel}} does not match denominator column {.val {strDenominatorCol}}.",
      i = "Set {.field Denominator} to {.val {strExpected}}."
    ))
  }
  strDenominatorCol
}

.denominator_labels <- c(
  timeonstudy = "Days on Study",
  drv_time_on_study = "Days on Study",
  drv_time_on_treatment = "Days on Treatment",
  drv_sae_exposure_period = "Days in SAE Exposure Period"
)
