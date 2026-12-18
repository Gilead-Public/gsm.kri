# Seven subjects over three sites and three countries: I1 has two counted
# non-starters, I2 one, I3 none.
ipns_fixture <- function() {
  data.frame(
    studyid = "S",
    subjid = paste0("S", 1:7),
    invid = c("I1", "I1", "I1", "I1", "I2", "I2", "I3"),
    country = c("US", "US", "US", "US", "DE", "DE", "FR"),
    drv_days_lapsed_since_enrl = c(NA, 10L, 60L, 60L, 60L, NA, NA),
    drv_ip_nonstarter_status = c(
      "Dosed",
      "Potential Non-Starter within window",
      "Potential Non-Starter outside window",
      "Confirmed Non-Starter",
      "Confirmed Non-Starter",
      "Dosed",
      "Dosed"
    ),
    ipns_status_ord = c(0L, 1L, 2L, 3L, 3L, 0L, 0L),
    # gsm.mapping derives this on Mapped_IPNS (gsm.mapping#196).
    ip_treatment_status = c(
      "Treatment ongoing",
      "Potential IP non-starter - within window",
      "Potential IP non-starter - outside window",
      "Confirmed IP non-starter",
      "Confirmed IP non-starter",
      "Premature treatment discontinuation",
      "Treatment complete per protocol"
    ),
    stringsAsFactors = FALSE
  )
}

# Reads the SOURCE workflow YAML: under load_all, system.file() resolves to the
# source root, so the directory is passed explicitly rather than by strPackage.
kri_workflow <- function(id) {
  workr::MakeWorkflowList(
    strNames = id,
    strPath = file.path(
      system.file(package = "gsm.kri"),
      "workflow",
      "2_metrics"
    )
  )
}

# Task 9's qualification test maps lSource through SUBJ + IPNS before comparing.
ipns_mapping_workflows <- function() {
  workr::MakeWorkflowList(
    # SUBJ reads Mapped_IE and Mapped_PD for drv_eligibility_status.
    strNames = I(c("IE", "PD", "SUBJ", "IPNS")),
    strPath = file.path(
      system.file(package = "gsm.mapping"),
      "workflow",
      "1_mappings"
    )
  )
}
