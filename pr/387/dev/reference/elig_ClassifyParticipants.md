# Classify enrolled participants by eligibility status

\`r lifecycle::badge("experimental")\`

One row per enrolled participant of \`Mapped_EXCLUSION\` with exactly
one status: - \*\*Confirmed Ineligible\*\*: \`Source != 'Neither'\` (I/E
eCRF and PD rules, applied upstream); - \*\*Potentially Ineligible\*\*
(pilot mode only): otherwise, the \`edc_query\` or \`edc_pd\` flag is
\`"Y"\` (EDC Query and EDC PD rules, applied in the study's mapping); -
\*\*No Eligibility Risk\*\*: otherwise.

The flag sources never read \`Source\` values: the I/E eCRF flag is
\`ie_violation\`, the PD flag is \`pd_violation\`, or the presence of PD
terms (\`eligibility_criteria\`) when a study's EXCLUSION has no
\`pd_violation\`.

## Usage

``` r
elig_ClassifyParticipants(
  dfExclusion,
  dfGroups = NULL,
  strMode = c("basic", "pilot"),
  lSetup = elig_Setup()
)
```

## Arguments

- dfExclusion:

  \`data.frame\` \`Mapped_EXCLUSION\`, optionally with the level 1
  columns \`pd_important\`, \`pd_nonimportant\`, \`edc_query\` and
  \`edc_pd\` (\`"Y"\`/\`"N"\`; \`NA\` throughout when the source is not
  delivered), and \`iecat_concat\`, the category (\`"IN"\`/\`"EX"\`) of
  each code in \`ietestcd_concat\` order; without it the criteria are
  not split by type.

- dfGroups:

  \`data.frame\` Reporting groups. Rows at \`strInvestigatorLevel\`
  whose \`Param\` is in \`vInvestigatorParams\` (see \[elig_Setup()\])
  give the investigator name. Default: \`NULL\`.

- strMode:

  \`character\` Mode resolved by \[elig_Mode()\]: \`"basic"\` (default)
  or \`"pilot"\`.

- lSetup:

  \`list\` from \[elig_Setup()\].

## Value

\`tibble\` with \`studyid\`, \`subjid\`, \`country\`, \`invid\`,
\`investigator\`, \`status\`, the \`flag\_\*\` columns of the delivered
sources (\`"Y"\`/\`"N"\`/\`NA\`), \`criteria\`, \`criteria_type\`,
\`pd_dates\` and \`pd_terms\`.
