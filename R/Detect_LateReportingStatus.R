#' Detect a group's late-reporting status
#'
#' @description
#' `r lifecycle::badge("experimental")`
#'
#' Derives, per group (e.g. site), a Green / Yellow / Red status from the
#' order in which the group reported late and on-time records, as for the SAE
#' Timeliness metric (`kri0024`). Each record is attributed to a group through
#' `dfSubjects`, then a group's records are put in reporting order: by the
#' `strOrderCol` columns in turn, with late records last among records tied on
#' all of them, so the status never depends on row order. With `LateCount`
#' late records and `OnTimeAfterLastLate` on-time records after the last late
#' one, the status is:
#' \itemize{
#'   \item 2 (Red): `LateCount > nRedLateCount` and
#'   `OnTimeAfterLastLate < nRecoveryCount`.
#'   \item 1 (Yellow): otherwise, `LateCount >= 1` and
#'   `OnTimeAfterLastLate < nRecoveryCount`.
#'   \item 0 (Green): otherwise, i.e. no late records, or at least
#'   `nRecoveryCount` on-time records since the last late one.
#' }
#'
#' Records whose flag is neither `strLateValue` nor `strOnTimeValue` (e.g. a
#' missing flag) are neither late nor on time, so they can't count towards a
#' recovery. Records whose subject has no group in `dfSubjects` are dropped.
#'
#' @param dfRecords `data.frame` One row per record (e.g. SAE), with
#'   `strSubjectCol`, `strFlagCol` and the `strOrderCol` columns. Any
#'   `strGroupCol` column is ignored in favour of `dfSubjects`.
#' @param dfSubjects `data.frame` Subject-level data mapping `strSubjectCol`
#'   to `strGroupCol`, with at most one group per subject.
#' @param strFlagCol `character` Column holding each record's late flag.
#'   Default `"drv_sae_late_flag"`.
#' @param strSubjectCol `character` Subject identifier column in both data
#'   frames. Default `"subjid"`.
#' @param strGroupCol `character` Group column in `dfSubjects`. Default
#'   `"invid"`.
#' @param strOrderCol `character` Column(s) of `dfRecords` that put records in
#'   reporting order, the first taking precedence. Missing values sort last.
#'   Default `c("mincreated_dts", "aest_dt", "subjid")`: EDC entry date, then
#'   SAE awareness date, then participant.
#' @param strLateValue `character` Flag value of a late record. Default `"Y"`.
#' @param strOnTimeValue `character` Flag value of an on-time record. Default
#'   `"N"`.
#' @param nRedLateCount `numeric` A group is Red when it has more than this
#'   many late records and hasn't recovered. A whole number >= 0. Default `2`.
#' @param nRecoveryCount `numeric` On-time records needed after the last late
#'   record to return to Green. A whole number >= 1. Default `2`.
#'
#' @return A `data.frame` with one row per group that has at least one record,
#'   sorted by `GroupID`:
#'   \itemize{
#'     \item `GroupID` (`character`): the group.
#'     \item `LateCount` (`integer`): late records.
#'     \item `OnTimeAfterLastLate` (`integer`): on-time records after the last
#'     late record, or all on-time records when none is late.
#'     \item `Status` (`integer`): 0 Green, 1 Yellow, 2 Red.
#'   }
#'
#' @examples
#' dfSubjects <- data.frame(
#'   subjid = c("P1", "P2", "P3"),
#'   invid = c("S1", "S1", "S2")
#' )
#' dfRecords <- data.frame(
#'   subjid = c("P1", "P2", "P1", "P2", "P3", "P3"),
#'   drv_sae_late_flag = c("Y", "Y", "Y", "N", "Y", "N"),
#'   mincreated_dts = as.Date("2026-01-01") + c(1, 2, 3, 4, 1, 2),
#'   aest_dt = as.Date("2026-01-01") + c(1, 2, 3, 4, 1, 2)
#' )
#' # S1 is Red (3 late, 1 on time since); S2 is Yellow (1 late, 1 on time since).
#' Detect_LateReportingStatus(dfRecords, dfSubjects)
#' @export
Detect_LateReportingStatus <- function(
  dfRecords,
  dfSubjects,
  strFlagCol = "drv_sae_late_flag",
  strSubjectCol = "subjid",
  strGroupCol = "invid",
  strOrderCol = c("mincreated_dts", "aest_dt", "subjid"),
  strLateValue = "Y",
  strOnTimeValue = "N",
  nRedLateCount = 2,
  nRecoveryCount = 2
) {
  if (!is.data.frame(dfRecords)) {
    cli::cli_abort("{.arg dfRecords} must be a data frame.")
  }
  if (!is.data.frame(dfSubjects)) {
    cli::cli_abort("{.arg dfSubjects} must be a data frame.")
  }
  CheckLateReportingColumns(
    dfRecords,
    c(strSubjectCol, strFlagCol, strOrderCol),
    "dfRecords"
  )
  CheckLateReportingColumns(
    dfSubjects,
    c(strSubjectCol, strGroupCol),
    "dfSubjects"
  )
  CheckLateReportingCount(nRedLateCount, "nRedLateCount", nMin = 0)
  CheckLateReportingCount(nRecoveryCount, "nRecoveryCount", nMin = 1)
  for (strValue in c("strLateValue", "strOnTimeValue")) {
    value <- get(strValue)
    if (!is.character(value) || length(value) != 1 || is.na(value)) {
      cli::cli_abort(
        "{.arg {strValue}} must be a single non-missing string, not {.val {value}}."
      )
    }
  }
  if (identical(strLateValue, strOnTimeValue)) {
    cli::cli_abort(
      "{.arg strLateValue} and {.arg strOnTimeValue} must differ, not both {.val {strLateValue}}."
    )
  }

  vSubjects <- as.character(dfSubjects[[strSubjectCol]])
  vGroups <- as.character(dfSubjects[[strGroupCol]])
  bKnown <- !is.na(vSubjects) & !is.na(vGroups)
  dfGroups <- unique(data.frame(
    subject = vSubjects[bKnown],
    group = vGroups[bKnown],
    stringsAsFactors = FALSE
  ))
  vAmbiguous <- unique(dfGroups$subject[duplicated(dfGroups$subject)])
  if (length(vAmbiguous) > 0) {
    cli::cli_abort(
      "Each {.field {strSubjectCol}} must belong to one {.field {strGroupCol}} in {.arg dfSubjects}; {.val {vAmbiguous}} belong{?s/} to more than one."
    )
  }

  vGroup <- dfGroups$group[
    match(as.character(dfRecords[[strSubjectCol]]), dfGroups$subject)
  ]
  bKeep <- !is.na(vGroup)
  vGroup <- vGroup[bKeep]
  vFlag <- as.character(dfRecords[[strFlagCol]])[bKeep]
  bLate <- vFlag %in% strLateValue
  bOnTime <- vFlag %in% strOnTimeValue

  if (length(vGroup) == 0) {
    return(data.frame(
      GroupID = character(0),
      LateCount = integer(0),
      OnTimeAfterLastLate = integer(0),
      Status = integer(0),
      stringsAsFactors = FALSE
    ))
  }

  # Radix ordering is locale-independent, so character ties sort the same
  # everywhere; late records go last among records tied on every column.
  lOrderKeys <- lapply(strOrderCol, function(col) dfRecords[[col]][bKeep])
  vOrder <- do.call(
    order,
    c(list(vGroup), unname(lOrderKeys), list(bLate), method = "radix")
  )
  vGroup <- vGroup[vOrder]
  bLate <- bLate[vOrder]
  bOnTime <- bOnTime[vOrder]
  # Keep the radix group order; tapply() would otherwise re-sort by locale.
  fGroup <- factor(vGroup, levels = unique(vGroup))

  # An on-time record is after the group's last late record when no late
  # record follows it.
  vLateFromHere <- stats::ave(
    as.integer(bLate),
    fGroup,
    FUN = function(x) rev(cumsum(rev(x)))
  )
  vLateCount <- tapply(bLate, fGroup, sum)
  vOnTimeAfter <- tapply(bOnTime & vLateFromHere == 0, fGroup, sum)

  bNotRecovered <- vOnTimeAfter < nRecoveryCount
  vStatus <- ifelse(
    vLateCount > nRedLateCount & bNotRecovered,
    2L,
    ifelse(vLateCount >= 1 & bNotRecovered, 1L, 0L)
  )

  data.frame(
    GroupID = names(vLateCount),
    LateCount = as.integer(vLateCount),
    OnTimeAfterLastLate = as.integer(vOnTimeAfter),
    Status = as.integer(vStatus),
    stringsAsFactors = FALSE
  )
}

#' @noRd
CheckLateReportingColumns <- function(df, strCols, strArg) {
  vMissing <- setdiff(strCols, names(df))
  if (length(vMissing) > 0) {
    cli::cli_abort(
      "{.arg {strArg}} is missing column{?s} {.field {vMissing}}."
    )
  }
}

#' @noRd
CheckLateReportingCount <- function(n, strArg, nMin) {
  if (
    !is.numeric(n) ||
      length(n) != 1 ||
      !is.finite(n) ||
      n < nMin ||
      n != round(n)
  ) {
    cli::cli_abort(
      "{.arg {strArg}} must be a single whole number >= {nMin}, not {.val {n}}."
    )
  }
}
