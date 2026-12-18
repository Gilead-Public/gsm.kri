# The gsm.roadmap#617 distributions in kri0012, kri0014, kri0015 and kri0019
# select columns that gsm.mapping is still adding. Real-data tests of those
# workflows skip until the mapped data carries them.
skip_if_unmapped <- function(lData, lColumns) {
  strMissing <- unlist(purrr::imap(lColumns, function(strCols, strDomain) {
    if (is.null(lData[[strDomain]])) {
      return(strDomain)
    }
    strAbsent <- setdiff(strCols, names(lData[[strDomain]]))
    if (length(strAbsent)) paste0(strDomain, "$", strAbsent)
  }))
  testthat::skip_if(
    length(strMissing) > 0,
    paste("mapped data lacks", paste(strMissing, collapse = ", "))
  )
}
