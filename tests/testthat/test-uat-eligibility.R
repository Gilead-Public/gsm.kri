# User acceptance: qcthat keeps one GitHub issue per test as a sub-issue of the
# requirement, and the test passes once a reviewer closes it. The text below is
# the issue: changing it rewrites the issue and reopens it for acceptance.
# Instructions name no site address, so the issues survive a move of the
# package site; the link to the build under test goes in an issue comment.
# The example data is regenerated whenever the packages behind it change, so
# the checks quote no counts or IDs: they compare values within the page.

uat_open_basic <- "Open the Eligibility example report in Chrome or Edge: on the gsm.kri website, **Examples › Eligibility Report**. The first comment on this issue links to the build under test. The report starts at the heading **Eligibility Overview**, below the example's **Set Up** section."
uat_open_pilot <- "Open the Eligibility example report with pilot data in Chrome or Edge: on the gsm.kri website, **Examples › Eligibility Report (pilot data)**. The first comment on this issue links to the build under test. The report starts at the heading **Eligibility Overview**, below the example's **Set Up** section."
uat_reload <- "**Reload the page before you start**, and wherever a check says \"Reload\", so that no country or site is selected."
uat_layout <- "The **header** is the line under **Eligibility Overview** with **Study**, **Snapshot date** and **Sources**. The **Filters** line is directly below it: it reads \"None. Click a country or site bar to filter.\" or shows a **Country** and a **Site** chip, each with ×. It stays on screen as you scroll. The report has seven sections, each with a heading: **Study Overview**, **Time Series**, **Study**, **Country**, **Site**, **Ineligibility Listing** and **Eligibility Logic**. Time Series, Study, Country and Site have tabs under their heading: Study has **Status**, **Flag Sources** and **Criteria (I/E eCRF only)**; Country and Site also have **Criteria Map (I/E eCRF only)**. Above the **Country › Status** and **Site › Status** charts, the **Show countries** / **Show sites** buttons and a \"Showing *n* of *N*\" count filter the bars. Each bar chart has its legend at the top (click a status to hide or show it) and three small icons at its top right: stacked counts, side by side, and 100%."
uat_listing <- "In the **Ineligibility Listing**, **Search** is above the table, the filter boxes are in the row under the column names, the arrow at the start of each row expands it, the row count (\"1–15 of *n* rows\") and the page buttons are below the table, and **Download CSV** is below them. Every download is named eligibility_listing_ followed by the study ID, and your browser may add (1) to a later one, so always open the file you just downloaded. Open it in Excel; if every value lands in column A, import it instead with **Data › From Text/CSV**, delimiter Comma."
uat_data <- "The report uses fabricated example data that is regenerated from time to time, so the checks quote no counts or participant IDs: they ask you to compare values within the page. Note the values a check asks for, as later checks use them."
uat_pilot_scope <- "This page is the same report with the optional pilot data added. Everything it shares with the basic page is accepted in the basic page's UATs for #371 and #180 (linked in the first comment), so these checks cover only what the pilot data adds."
uat_tick <- "Work through the checks in order, and tick a check only when every part of it is true. Where a check asks you to choose a country, site, criterion or participant, pick any that fits. Before you close this issue, add a comment naming each one you chose and its check, for example \"A5: UK, site 0X123\"."

# Numbers the shared instructions into one block, as the issue shows them.
expect_uat <- function(strDescription, intIssue, chrSteps, chrChecks) {
  skip_if_not_installed("qcthat")
  # gh shows a pagination progress bar while qcthat looks up the issue.
  withr::local_options(
    cli.progress_show_after = Inf,
    cli.progress_handlers = character()
  )
  qcthat::ExpectUserAccepts(
    strDescription,
    intIssue = intIssue,
    chrInstructions = paste0(
      seq_along(chrSteps),
      ". ",
      chrSteps,
      collapse = "\n"
    ),
    chrChecks = chrChecks
  )
}

test_that("Reviewers accept the Eligibility Overview header, cards and filters (#371)", {
  expect_uat(
    "The Eligibility Overview header, cards, rate chart and country/site filter work as described.",
    intIssue = 371,
    chrSteps = c(
      uat_open_basic,
      uat_reload,
      uat_layout,
      uat_listing,
      uat_data,
      uat_tick
    ),
    chrChecks = c(
      "A1. Confirm the heading **Eligibility Overview**, and that the header shows **Study:** with the study ID, **Snapshot date:** with a date, and **Sources:** I/E eCRF, Protocol Deviation. Note the study ID and the snapshot date.",
      "A2. In **Study Overview**, confirm three cards: **Total Enrolled** (Denominator), **Confirmed Ineligible Participants** with a **KRI** badge, and **No Eligibility Risk**. Note Total Enrolled as *N* and Confirmed Ineligible as *C*. Confirm that *C* plus No Eligibility Risk equals *N*, and that each \"% of enrolled\" is its card's count divided by *N*, to one decimal. Hover over the KRI badge, and confirm \"Key Risk Indicator (qtl0001)\".",
      "A3. In **Time Series › Ineligibility Rate**, confirm one line with a point per snapshot, the last at the snapshot date from A1, and no legend. Hover over the last point, and confirm \"Study *study ID* on *snapshot date*\" as in A1, *C* subjects ineligible and *N* enrolled as in A2, and a rate of *C* ÷ *N* to three decimals. Ignore the \"Confidence Interval: (NaN, NaN)\" line: it comes from the shared chart library and is out of scope for this report.",
      "A4. Confirm that nothing from **Eligibility Overview** down mentions Potentially Ineligible (the cards, the chart legends, the Show buttons, the listing and **Eligibility Logic**), and that **Time Series** has only the **Ineligibility Rate** tab. Potentially Ineligible needs the optional pilot data.",
      "A5. Reload. In **Country › Status**, choose a country, and note the count in the hover over its red Confirmed Ineligible part. Click the bar, and confirm that the Filters line shows a Country chip with that country; that **Site › Status** shows \"Showing *n* of *n* sites\", that country's sites only; that the **Ineligibility Listing** row count equals the count you noted, all in that country (click the **Country** column name twice, and confirm that the first row shows your country both times); and that the **Study** charts have not changed. In **Site › Status**, choose a site with a red part, note its Confirmed Ineligible count from the hover, and click it: confirm a Site chip with that site, and that the listing shows that many rows, all at that site. Click × on the Country chip, and confirm that both chips are removed and the listing shows *C* rows again."
    )
  )
})

test_that("Reviewers accept the Status charts at study, country and site level (#180)", {
  expect_uat(
    "The Status charts show enrolled participants by eligibility status at study, country and site level.",
    intIssue = 180,
    chrSteps = c(uat_open_basic, uat_reload, uat_layout, uat_data, uat_tick),
    chrChecks = c(
      "B1. In **Study › Status**, confirm one bar for the study that reaches 100%, split into **Confirmed Ineligible** (red) and **No Eligibility Risk** (green). Hover over each part, and confirm \"Confirmed Ineligible: *x*% (*count*)\" and \"No Eligibility Risk: *y*% (*count*)\" with the counts and percentages of the Study Overview cards. Click the first icon at the chart's top right (stacked counts), and confirm that the bar now shows counts (hover: \"Confirmed Ineligible: *count* (*x*%)\"). Click the third icon (100%) to return.",
      "B2. In **Country › Status**, confirm one bar per country, by participant count, split into red and green. Hover over each country's red part, and confirm that the counts add up to the **Confirmed Ineligible Participants** card. Click the third icon at the chart's top right (100%), confirm that every bar reaches 100%, and hover over each red part: confirm \"Confirmed Ineligible: *x*% (*count*)\" with the counts from before, and that the percentages do not increase from left to right (countries are ordered by Confirmed Ineligible share, highest first). Click the first icon (stacked counts) to return to counts.",
      "B3. Above **Site › Status**, confirm \"Showing *S* of *S* sites\". Choose a site whose bar is green only (no Confirmed Ineligible participant). Click **With Confirmed Ineligible**, and confirm a lower count (\"Showing *s* of *S* sites\"), that your site is gone, and that every remaining bar has a red part and keeps its green part. Click **All**, and confirm *S* again. Above **Country › Status**, click **With Confirmed Ineligible**, and confirm that every country left has a red part and that the count matches the bars shown. Click **All**.",
      "B4. Reload. In the **Site › Status** legend, click **No Eligibility Risk** to hide it. In **Country › Status**, choose a country and click its bar, and confirm that **Site › Status** shows \"Showing *n* of *n* sites\" (that country's sites only) and that No Eligibility Risk stays hidden. Click × on the Country chip, then click **No Eligibility Risk** in the legend to show it again.",
      "B5. Reload. In **Site › Status**, choose a site with both a red and a green part. Hover over each part, and confirm \"Confirmed Ineligible: *k* (*p*%)\" and \"No Eligibility Risk: *m* (*q*%)\", where *p* is *k* ÷ (*k* + *m*) and *p* + *q* is 100 (± 0.1 for rounding)."
    )
  )
})

test_that("Reviewers accept the Flag Sources, Criteria and Criteria Map (#371)", {
  expect_uat(
    "Flag Sources, Criteria and the Criteria Map show why participants are Confirmed Ineligible.",
    intIssue = 371,
    chrSteps = c(
      uat_open_basic,
      uat_reload,
      uat_layout,
      uat_listing,
      uat_data,
      uat_tick
    ),
    chrChecks = c(
      "C1. In **Study › Flag Sources**, confirm two bars, **Protocol Deviation** and **I/E eCRF**, both red (Confirmed Ineligible) only. Hover over each, and confirm \"Confirmed Ineligible: *n* participants (*p*% of enrolled)\", where *p* is *n* divided by the **Total Enrolled** card. Note both counts. In the **Ineligibility Listing**, type Y in the **PD** filter box, and confirm the Protocol Deviation count of rows; clear it, type Y in the **I/E eCRF** filter box, and confirm the I/E eCRF count. Type Y in both boxes, and note the row count *b*. Confirm that Protocol Deviation + I/E eCRF − *b* equals the **Confirmed Ineligible Participants** card: every listed participant is flagged by at least one source, and *b* of them by both. Clear both boxes.",
      "C2. Reload. Open **Country › Flag Sources**, and confirm the same counts as **Study › Flag Sources**. Open **Country › Status**, choose a country and click its bar, then open **Country › Flag Sources** again, and confirm that its counts are now that country's, each no higher than the study's, and that **Study › Flag Sources** has not changed. Type Y in the listing's **PD** filter box, confirm that the row count equals the country's Protocol Deviation count, and clear the box.",
      "C3. Reload. In **Study › Criteria (I/E eCRF only)**, confirm one bar per criterion code, with Inclusion criteria (incl…) in one colour and Exclusion criteria (excl…) in another, each named in the legend: Inclusion bars first, then Exclusion, each group ordered by count, highest first. Hover over a bar, and confirm \"Inclusion: *n* participants (*p*% of enrolled)\" (or \"Exclusion: …\"). Choose a criterion other than incl1 and excl1 (their codes also match incl10 and excl10 in the filter), note its count, type its code in the listing's **Which I/E** filter box, and confirm that the row count equals that count. Clear the box. Open **Country › Status**, choose a country and click its bar, then open **Country › Criteria (I/E eCRF only)**, and confirm the same two colours and that each count is no higher than the study's.",
      "C4. Reload. Open **Country › Criteria Map (I/E eCRF only)**, and confirm a table with one row per country, one column per criterion in the order of the Criteria chart, and a **Total** column. Confirm that the Totals add up to the **I/E eCRF** count in **Study › Flag Sources**: each participant counts once, in their own country. Choose a cell with a value, and note its country, criterion and value. In **Country › Status**, click that country's bar, open **Country › Criteria (I/E eCRF only)**, hover over that criterion, and confirm the same value. Open **Site › Criteria Map (I/E eCRF only)**, and confirm one row per site with an I/E eCRF criterion, ordered by Total, highest first."
    )
  )
})

test_that("Reviewers accept the Ineligibility Listing, CSV and Eligibility Logic (#371)", {
  expect_uat(
    "The Ineligibility Listing, its CSV and the Eligibility Logic show each Confirmed Ineligible participant and why.",
    intIssue = 371,
    chrSteps = c(
      uat_open_basic,
      uat_reload,
      uat_layout,
      uat_listing,
      uat_data,
      uat_tick
    ),
    chrChecks = c(
      "D1. In the **Ineligibility Listing**, confirm that the row count below the table equals the **Confirmed Ineligible Participants** card: one row per Confirmed Ineligible participant. Confirm the columns **Country**, **Site**, **Investigator Name**, **Participant ID**, **Eligibility Status**, **PD**, **I/E eCRF** and **Which I/E**. Click the **Eligibility Status** column name twice, to sort it one way and then the other, and confirm that the first row reads Confirmed Ineligible both times: participants with No Eligibility Risk are not listed.",
      "D2. Type Y in the **PD** filter box, choose a participant, and note their ID. Expand the row, and confirm a **Protocol Deviation (*k*)** table with *k* rows, one per deviation, each with a **Date** and a **Description**. Clear the box. Type Y in the **I/E eCRF** filter box, choose a participant, expand the row, and confirm an **I/E eCRF (*k*)** table whose **Criterion** values are the codes in that row's **Which I/E**. Clear the box.",
      "D3. Reload. In **Country › Status**, choose a country and click its bar, and note the listing's row count. Click **Download CSV**, open the file (see step 4 above), and confirm a header row and that many participant rows, one line each (the last on the row after that count), all in that country, with the listing's columns plus **Protocol Deviation details**. Click × on the Country chip, download again, open the new file, and confirm as many participant rows as the **Confirmed Ineligible Participants** card. Find the participant from D2, and confirm that their **Protocol Deviation details** hold one \"Date: …; Description: …\" entry per row of their expanded table in D2, with the same values.",
      "D4. In **Eligibility Logic**, confirm the table **Eligibility rules** with two rules, both Confirmed Ineligible: rule 1 from the **I/E eCRF** (Inclusion = \"No\" or Exclusion = \"Yes\") and rule 2 from a **Protocol Deviation** in one of the study's eligibility categories. Confirm the note below it, which includes \"A participant meeting no rule has No Eligibility Risk.\""
    )
  )
})

test_that("Reviewers accept what the pilot data adds to the Eligibility report (#371)", {
  expect_uat(
    "The pilot data adds the Potentially Ineligible status, the EDC Query and EDC PD sources, and Status over Time.",
    intIssue = 371,
    chrSteps = c(
      uat_open_pilot,
      uat_pilot_scope,
      uat_reload,
      uat_layout,
      uat_listing,
      uat_data,
      uat_tick
    ),
    chrChecks = c(
      "P1. In **Study Overview**, confirm four cards: **Total Enrolled** (*N*), **Total risk** (\"Confirmed Ineligible + Potentially Ineligible\"), **Confirmed Ineligible Participants** (*C*, with **KRI**) and **Potentially Ineligible** (*P*, \"reporting only\"). Note *N*, *C* and *P*. Confirm that Total risk is *C* + *P*, that each \"% of enrolled\" is its card's count divided by *N*, to one decimal, and that the header's **Sources** line adds EDC Query and EDC PD.",
      "P2. In **Study › Status**, confirm a third, amber part, **Potentially Ineligible**: hover over it, and confirm \"Potentially Ineligible: *x*% (*P*)\". In **Country › Status**, hover over each country's amber part, and confirm that the counts add up to *P*. Above **Site › Status**, confirm the buttons **All**, **With any risk** and **With Confirmed Ineligible**. Choose a site whose bar has an amber part but no red part. Click **With any risk**, and confirm that every remaining bar has a red or amber part and that your site is still shown. Click **With Confirmed Ineligible**, and confirm a lower count and that your site is gone: its only risk is Potentially Ineligible. Click **All**. Above **Country › Status**, click **With any risk**, confirm that every country left has a red or amber part, and click **All**.",
      "P3. In **Study › Flag Sources**, confirm five bars: **Important PD**, **Non-important PD**, **I/E eCRF**, **EDC Query** and **EDC PD**, where only EDC Query and EDC PD have amber parts. Hover over EDC Query's amber part, and confirm \"Potentially Ineligible: *n* participants (*p*% of enrolled)\", where *p* is *n* ÷ *N*. In the listing, type Potentially in the **Eligibility Status** filter box and Y in the **EDC Query** filter box, and confirm *n* rows. Clear both boxes. Confirm that the note in this tab says \"(Confirmed Ineligible wins over Potentially Ineligible)\" and that EDC Query flags mark a potential deviation in Rave that is not yet confirmed.",
      "P4. In the listing, type Confirmed in the **Eligibility Status** filter box and Y in the **EDC PD** filter box (or, if no rows, the **EDC Query** box). Choose a participant, and note their ID: they meet a Potentially Ineligible rule, but at least one of **Important PD**, **Non-important PD** and **I/E eCRF** is Y, so they are Confirmed Ineligible. Expand the row, and confirm a table for each Y source, titled with the source and its record count: **Protocol Deviation** (ID, Date, Description, and Classification Important or Non-important), **I/E eCRF** (ID, Form, Response), **EDC Query** (ID, Date, Form, Folder, QueryText, MarkingGroupName, Status Open) and **EDC PD** (ID, Form, Folder, Status Active). Clear both boxes. In **Eligibility Logic**, confirm the note \"A participant meeting both a Confirmed Ineligible and a Potentially Ineligible rule is Confirmed Ineligible.\"",
      "P5. Confirm that the listing's row count equals **Total risk**, and the columns **Important PD**, **Non-important PD**, **I/E eCRF**, **EDC Query** and **EDC PD** where the basic page has PD and I/E eCRF. Type Potentially in the **Eligibility Status** filter box, and confirm *P* rows. Type Y in the **Important PD** filter box, and confirm \"No rows found\"; clear it, and repeat with **Non-important PD** and **I/E eCRF**: a Potentially Ineligible participant has no Confirmed Ineligible source. Type Y in the **EDC Query** filter box, choose a participant, and note their ID. Expand the row, and confirm an **EDC Query (*k*)** table with Status Open and every Date before the header's snapshot date. Clear both boxes.",
      "P6. Click **Download CSV**, open the file you just downloaded (see step 5 above), and confirm a header row and as many participant rows as **Total risk**, one line each, with four details columns: **Protocol Deviation details**, **I/E eCRF details**, **EDC Query details** and **EDC PD details**. Find the participants from P4 and P5, and confirm that each details column holds one \"ID: …; …\" entry per row of the matching expanded table, with the same values (for example \"ID: …; Form: …; Folder: …; Status: Active\" for EDC PD).",
      "P7. Open **Time Series › Status over Time**, and confirm one 100% bar per snapshot (as many as the points on the **Ineligibility Rate** line, the last at the header's snapshot date), split into the three statuses, with a legend, and a note that the history starts at the study's go-live and is never back-filled. Hover over the last bar's red part, and confirm \"Confirmed Ineligible: *x*% (*C*)\"; then over its amber part, and confirm \"Potentially Ineligible: *y*% (*P*)\", as in the cards.",
      "P8. In **Eligibility Logic**, confirm four rules: rule 1 **I/E eCRF** and rule 2 **Protocol Deviation** (Important and Non-important both count) give Confirmed Ineligible; rule 3 **EDC Query** (an open eligibility-related EDC query) and rule 4 **EDC PD** (an active eligibility-related EDC protocol deviation) give Potentially Ineligible. Confirm that the note says Potentially Ineligible is reporting only: it does not enter the qtl0001 metric or raise risk signals."
    )
  )
})
