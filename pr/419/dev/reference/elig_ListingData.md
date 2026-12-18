# Ineligibility listing data

\`r lifecycle::badge("experimental")\`

Flagged participants only (Confirmed Ineligible first). Flag columns are
Y/N; EDC Query and EDC PD are \`"N/A"\` when the source is not
delivered.

## Usage

``` r
elig_ListingData(dfElig, lSetup = elig_Setup())
```

## Arguments

- dfElig:

  \`data.frame\` from \[elig_ClassifyParticipants()\].

- lSetup:

  \`list\` from \[elig_Setup()\].

## Value

\`data.frame\`.
