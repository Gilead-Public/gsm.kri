#' KRI report header card
#'
#' @description
#' `r lifecycle::badge("experimental")`
#'
#' Builds the header card at the top of the Site and Country KRI report: the
#' title, study, snapshot, site activation, participant enrollment and the red
#' and amber KRI counts as pills, with buttons that open the full study table
#' and, when given, a "How to read" panel. Uses the same markup and classes as
#' the Repeat Measurements report header.
#'
#' @param lSetup `list` Report setup from [Report_Setup()].
#' @param dfGroups `data.frame` Group metadata; its Study rows feed the pills
#'   and the study table.
#' @param strContext `character` HTML for a line above the title, e.g. where
#'   the report is embedded. Default: `""` (no line).
#' @param strHowToRead `character` HTML for the "How to read" panel. Default:
#'   `""` (no button and no panel).
#'
#' @return An `htmltools` tag.
#'
#' @examples
#' lSetup <- Report_Setup(
#'   gsm.core::reportingGroups,
#'   gsm.core::reportingMetrics,
#'   gsm.core::reportingResults
#' )
#' kri_Header(lSetup, gsm.core::reportingGroups)
#'
#' @export
kri_Header <- function(lSetup, dfGroups, strContext = "", strHowToRead = "") {
  dfStudy <- MakeStudyInfo(dfGroups)
  study_value <- function(param) {
    value <- as.character(dfStudy$Value[dfStudy$Param == param])
    value <- value[!is.na(value) & nzchar(value)]
    if (length(value)) value[[1]]
  }
  pill <- function(label, value) if (length(value)) rep_Pill(label, value)
  panel_button <- function(id, label) {
    htmltools::tags$button(
      id = paste0(id, "-toggle"),
      type = "button",
      class = "rm-btn",
      `aria-expanded` = "false",
      `aria-controls` = id,
      label
    )
  }
  flag_pill <- function(n, label, class) {
    htmltools::tags$span(
      class = paste("rm-pill", class),
      htmltools::tags$i(`aria-hidden` = "true"),
      paste(n, label)
    )
  }
  bHow <- nzchar(strHowToRead)

  # The H1 is HTML rather than markdown and .toc-ignore, so the contents list
  # starts at the first section.
  htmltools::tags$header(
    id = "kri-header",
    class = "rm-header",
    if (nzchar(strContext)) {
      htmltools::tags$div(class = "rm-ctx", htmltools::HTML(strContext))
    },
    htmltools::tags$div(
      class = "rm-title",
      htmltools::tags$h1(
        class = "toc-ignore",
        paste(lSetup$GroupLevel, "KRI Overview")
      ),
      panel_button("kri-study", "Study details"),
      if (bHow) panel_button("kri-how", "How to read")
    ),
    htmltools::tags$div(
      class = "rm-meta",
      pill("Study", lSetup$StudyLabel),
      pill("Snapshot", format(lSetup$SnapshotDate)),
      pill("Sites", study_value("SiteActivation")),
      pill("Participants", study_value("ParticipantEnrollment")),
      flag_pill(lSetup$red_kris, "Red KRIs", "kri-pill-red"),
      flag_pill(lSetup$amber_kris, "Amber KRIs", "kri-pill-amber")
    ),
    htmltools::tags$div(
      id = "kri-study",
      class = "rm-how",
      hidden = NA,
      Report_StudyInfo(dfGroups, tagHeader = NULL)
    ),
    if (bHow) {
      htmltools::tags$div(
        id = "kri-how",
        class = "rm-how",
        hidden = NA,
        htmltools::HTML(strHowToRead)
      )
    }
  )
}
