# User acceptance: qcthat keeps one GitHub issue per test as a sub-issue of the
# requirement, and the test passes once a reviewer closes it. The text below is
# the issue: changing it rewrites the issue and reopens it for acceptance.
# Instructions name no site address, so the issues survive a move of the
# package site; the link to the build under test goes in an issue comment.

uat_open_basic <- "Open the Eligibility example report in Chrome or Edge: on the gsm.kri website, **Examples › Eligibility Report**. The first comment on this issue links to the build under test. The report starts at the heading **Eligibility Overview**, below the example's **Set Up** section."
uat_open_pilot <- "Open the Eligibility example report with pilot data in Chrome or Edge: on the gsm.kri website, **Examples › Eligibility Report (pilot data)**. The first comment on this issue links to the build under test. The report starts at the heading **Eligibility Overview**, below the example's **Set Up** section."
uat_reload <- "**Reload the page before you start**, and wherever a check says \"Reload\", so that no country or site is selected."
uat_layout <- "The **header** is the line under **Eligibility Overview** with **Study**, **Snapshot date** and **Sources**. The **Filters** line is directly below it: it reads \"None. Click a country or site bar to filter.\" or shows a **Country** and a **Site** chip, each with ×. It stays on screen as you scroll. The report has seven sections, each with a heading: **Study Overview**, **Time Series**, **Study**, **Country**, **Site**, **Ineligibility Listing** and **Eligibility Logic**. Time Series, Study, Country and Site have tabs under their heading: Study has **Status**, **Flag Sources** and **Criteria (I/E eCRF only)**; Country and Site also have **Criteria Map (I/E eCRF only)**. Above the **Country › Status** and **Site › Status** charts, the **Show countries** / **Show sites** buttons and a \"Showing *n* of *N*\" count filter the bars. Each bar chart has its legend at the top (click a status to hide or show it) and three small icons at its top right: stacked counts, side by side, and 100%."
uat_listing <- "In the **Ineligibility Listing**, **Search** is above the table, the filter boxes are in the row under the column names, the arrow at the start of each row expands it, the row count (\"1–15 of *N* rows\") and the page buttons are below the table, and **Download CSV** is below them. Every download is named eligibility_listing_AA-AA-000-0000.csv, and your browser may add (1) to a later one, so always open the file you just downloaded. Open it in Excel; if every value lands in column A, import it instead with **Data › From Text/CSV**, delimiter Comma."
uat_data <- "The report uses fabricated example data (study AA-AA-000-0000, three snapshots up to 2025-04-01), so the participants, sites and numbers in the checks are the same in every build."
uat_pilot_scope <- "This page is the same report with the optional pilot data added. Everything it shares with the basic page is accepted in the basic page's UATs for #371 and #180 (linked in the first comment), so these checks cover only what the pilot data adds."
uat_tick <- "Work through the checks in order. Tick a check only when every part of it is true."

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
      "A1. Confirm the heading **Eligibility Overview**, and that the header shows **Study:** AA-AA-000-0000, **Snapshot date: 2025-04-01** and **Sources:** I/E eCRF, Protocol Deviation.",
      "A2. In **Study Overview**, confirm three cards: **Total Enrolled** 760 (Denominator), **Confirmed Ineligible Participants** 274 (36.1% of enrolled) with a **KRI** badge, and **No Eligibility Risk** 486 (63.9% of enrolled). Hover over the KRI badge, and confirm \"Key Risk Indicator (qtl0001)\". Confirm that 274 + 486 = 760.",
      "A3. In **Time Series › Ineligibility Rate**, confirm one line with points at 2025-02-01, 2025-03-01 and 2025-04-01, and no legend. Hover over the last point, and confirm \"Study AA-AA-000-0000 on 2025-04-01\", a rate of 0.360, 274 subjects ineligible and 760 enrolled, as in the cards. Ignore the \"Confidence Interval: (NaN, NaN)\" line: it comes from the shared chart library and is out of scope for this report.",
      "A4. Confirm that nothing from **Eligibility Overview** down mentions Potentially Ineligible (the cards, the chart legends, the Show buttons, the listing and **Eligibility Logic**), and that **Time Series** has only the **Ineligibility Rate** tab. Potentially Ineligible needs the optional pilot data.",
      "A5. Reload. In **Country › Status**, click the **UK** bar. Confirm that the Filters line shows a Country chip **UK**; that **Site › Status** shows \"Showing 37 of 37 sites\", starting with 0X239; that the **Ineligibility Listing** shows \"1–15 of 84 rows\", all in UK (click the **Country** column name twice, and confirm that the first row is UK both times); and that the **Study** charts have not changed. Click the **0X239** bar in **Site › Status**, and confirm that a Site chip **0X239** appears and the listing shows 5 rows (S14656, S17332, S18700, S57043, S83867). Click × on the Country chip, and confirm that both chips are removed and the listing shows 274 rows again."
    )
  )
})

test_that("Reviewers accept the Status charts at study, country and site level (#180)", {
  expect_uat(
    "The Status charts show enrolled participants by eligibility status at study, country and site level.",
    intIssue = 180,
    chrSteps = c(uat_open_basic, uat_reload, uat_layout, uat_data, uat_tick),
    chrChecks = c(
      "B1. In **Study › Status**, confirm one bar for AA-AA-000-0000 that reaches 100%, split into **Confirmed Ineligible** (red) and **No Eligibility Risk** (green). Hover over each part, and confirm \"Confirmed Ineligible: 36.1% (274)\" and \"No Eligibility Risk: 63.9% (486)\", as in the Study Overview cards. Click the first icon at the chart's top right (stacked counts), and confirm that the bar now shows counts (hover: \"Confirmed Ineligible: 274 (36.1%)\"). Click the third icon (100%) to return.",
      "B2. In **Country › Status**, confirm three bars of participant counts, ordered by Confirmed Ineligible share, highest first: **UK** 84 Confirmed Ineligible and 128 No Eligibility Risk, **Japan** 80 and 141, **US** 110 and 217. Hover over UK's Confirmed Ineligible part, and confirm \"Confirmed Ineligible: 84 (39.6%)\". Confirm that 84 + 80 + 110 = 274, as in the cards. Click the third icon at the chart's top right (100%), and confirm that every bar reaches 100% and UK's hover reads \"Confirmed Ineligible: 39.6% (84)\". Click the first icon (stacked counts) to return to counts.",
      "B3. Above **Site › Status**, confirm \"Showing 145 of 145 sites\". Click **With Confirmed Ineligible**, and confirm \"Showing 102 of 145 sites\": sites with no Confirmed Ineligible participant, such as 0X031, are gone, and the remaining bars keep their No Eligibility Risk part. Click **All**, and confirm 145 again. Above **Country › Status**, click **With Confirmed Ineligible**, and confirm \"Showing 3 of 3 countries\", because every country has a Confirmed Ineligible participant.",
      "B4. Reload. In the **Site › Status** legend, click **No Eligibility Risk** to hide it. In **Country › Status**, click the **Japan** bar, and confirm that **Site › Status** shows \"Showing 50 of 50 sites\" (Japan's sites only) and that No Eligibility Risk stays hidden. Click × on the Country chip, then click **No Eligibility Risk** in the legend to show it again.",
      "B5. Reload. In **Country › Status**, click the **UK** bar. In **Site › Status**, hover over the first bar, **0X239**: over its red part, and confirm \"Confirmed Ineligible: 5 (45.5%)\"; then over its green part, and confirm \"No Eligibility Risk: 6 (54.5%)\". Click × on the Country chip."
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
      "C1. In **Study › Flag Sources**, confirm two bars, **Protocol Deviation** 185 and **I/E eCRF** 123, both Confirmed Ineligible. Hover over each, and confirm \"Confirmed Ineligible: 185 participants (24.3% of enrolled)\" and \"Confirmed Ineligible: 123 participants (16.2% of enrolled)\". They add up to 308, more than the 274 Confirmed Ineligible participants, because a participant can be flagged by both: in the **Ineligibility Listing**, type Y in both the **PD** and the **I/E eCRF** filter boxes, and confirm \"1–15 of 34 rows\" (185 + 123 − 34 = 274). Clear both boxes.",
      "C2. Reload. Open **Country › Flag Sources**, and confirm that it shows the same 185 and 123 as Study, for all countries. Open **Country › Status**, click the **UK** bar, then open **Country › Flag Sources** again, and confirm **Protocol Deviation** 51 and **I/E eCRF** 47 (hover: \"Confirmed Ineligible: 51 participants (24.1% of enrolled)\"), while **Study › Flag Sources** still shows 185 and 123.",
      "C3. Reload. In **Study › Criteria (I/E eCRF only)**, confirm one bar per criterion code, 20 in all, sorted by count, with Inclusion criteria (incl1–incl10) in one colour and Exclusion criteria (excl1–excl10) in another, each named in the legend. Hover over the first two bars, and confirm \"Exclusion: 11 participants (1.4% of enrolled)\" for excl5 and \"Inclusion: 10 participants (1.3% of enrolled)\" for incl4. Open **Country › Status**, click the **UK** bar, then open **Country › Criteria (I/E eCRF only)**, and confirm 19 criteria (incl9 has no UK participant), including incl4 6 and excl5 2, in the same two colours.",
      "C4. Reload. Open **Country › Criteria Map (I/E eCRF only)**, and confirm a table with one row per country, one column per criterion and a **Total** column: UK 47, US 42 and Japan 34, which add up to the 123 I/E eCRF participants in C1. Confirm that UK's incl4 cell is 6, as in C3, and that every criterion column has at least one value. Open **Site › Criteria Map (I/E eCRF only)**, and confirm one row per site with an I/E eCRF participant, starting with 0X2516 (Total 7) and 0X239 (Total 4)."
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
      "D1. In the **Ineligibility Listing**, confirm \"1–15 of 274 rows\" below the table: one row per Confirmed Ineligible participant. Confirm the columns **Country**, **Site**, **Investigator Name**, **Participant ID**, **Eligibility Status**, **PD**, **I/E eCRF** and **Which I/E**. Click the **Eligibility Status** column name twice, to sort it one way and then the other, and confirm that the first row reads Confirmed Ineligible both times: participants with No Eligibility Risk are not listed.",
      "D2. Type **S33305** in **Search**, and confirm one row: Japan, site 0X1347, John Doe, PD Y and I/E eCRF N. Expand the row, and confirm a **Protocol Deviation (1)** table with Date 2012-02-29 and Description \"Inclusion/Exclusion description\". Clear **Search**.",
      "D3. Reload. In **Country › Status**, click the **UK** bar, then click **Download CSV**. Open the file in Excel (see step 4 above), and confirm a header row and 84 participant rows, one line each (the last participant is on row 85), with the listing's columns plus **Protocol Deviation details**, and that S33305 (Japan) is not in it. Click × on the Country chip, download again, open the new file, and confirm 274 participant rows (the last on row 275) and that S33305's **Protocol Deviation details** read \"Date: 2012-02-29; Description: Inclusion/Exclusion description\", as in its expanded row in D2.",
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
      "P1. In **Study Overview**, confirm four cards: **Total Enrolled** 760, **Total risk** 350 (46.1% of enrolled, \"Confirmed Ineligible + Potentially Ineligible\"), **Confirmed Ineligible Participants** 274 (36.1% of enrolled, **KRI**) and **Potentially Ineligible** 76 (10.0% of enrolled · reporting only). Confirm that 274 + 76 = 350, and that the header's **Sources** line adds EDC Query and EDC PD.",
      "P2. In **Study › Status**, confirm a third, amber part, **Potentially Ineligible**: hover over it, and confirm \"Potentially Ineligible: 10.0% (76)\". In **Country › Status**, hover over each country's amber part, and confirm Potentially Ineligible UK 21, Japan 16 and US 39 (76 in all). Above **Site › Status**, confirm the buttons **All**, **With any risk** and **With Confirmed Ineligible**. Click **With any risk**, and confirm \"Showing 116 of 145 sites\". Click **With Confirmed Ineligible**, and confirm \"Showing 102 of 145 sites\": the 14 sites whose only risk is Potentially Ineligible are gone. Click **All**. Above **Country › Status**, click **With any risk**, and confirm \"Showing 3 of 3 countries\". Click **All**.",
      "P3. In **Study › Flag Sources**, confirm five bars: **Important PD** 96 and **Non-important PD** 89 (together the 185 participants of the basic page's single PD bar), **I/E eCRF** 123, **EDC Query** 28 Confirmed Ineligible and 56 Potentially Ineligible, and **EDC PD** 11 and 22. Hover over EDC Query's amber part, and confirm \"Potentially Ineligible: 56 participants (7.4% of enrolled)\". Confirm that the note in this tab says \"(Confirmed Ineligible wins over Potentially Ineligible)\" and that EDC Query flags mark a potential deviation in Rave that is not yet confirmed.",
      "P4. In the **Ineligibility Listing**, type **S61755** in **Search**. Confirm one row (Japan, 0X1953, John Smith) with **Eligibility Status** Confirmed Ineligible, **I/E eCRF** Y, **EDC PD** Y and **Which I/E** excl3: the participant also meets a Potentially Ineligible rule, and Confirmed Ineligible wins. Expand the row, and confirm two tables: **I/E eCRF (1)** (IE-100, excl3: Yes) and **EDC PD (1)** (D26, folder SCRN, status Active). In **Eligibility Logic**, confirm the note \"A participant meeting both a Confirmed Ineligible and a Potentially Ineligible rule is Confirmed Ineligible.\" Clear **Search**.",
      "P5. Confirm \"1–15 of 350 rows\" below the listing (274 Confirmed Ineligible + 76 Potentially Ineligible), and the columns **Important PD**, **Non-important PD**, **I/E eCRF**, **EDC Query** and **EDC PD** where the basic page has PD and I/E eCRF. Type **S90282** in **Search**, and confirm one row, Potentially Ineligible, with **EDC Query** Y. Expand it, and confirm an **EDC Query (1)** table with ID Q17, Date 2025-03-25 (more than 3 days before the 2025-04-01 snapshot), Form Inclusion/Exclusion Criteria, Folder ENROLL, the query text, MarkingGroupName Site Query and Status Open. Clear **Search**.",
      "P6. Click **Download CSV**, open the file you just downloaded in Excel (see step 5 above), and confirm a header row and 350 participant rows, one line each (the last participant is on row 351), with four details columns: **Protocol Deviation details**, **I/E eCRF details**, **EDC Query details** and **EDC PD details**. Confirm that S61755's **I/E eCRF details** read \"ID: IE-100; Form: Inclusion/Exclusion Criteria; Response: excl3: Yes\" and its **EDC PD details** \"ID: D26; Form: Protocol Deviation; Folder: SCRN; Status: Active\", as in its expanded row in P4.",
      "P7. Open **Time Series › Status over Time**, and confirm one 100% bar per snapshot (2025-02-01, 2025-03-01 and 2025-04-01), split into the three statuses, with a legend, and a note that the history starts at the study's go-live and is never back-filled. Hover over the 2025-04-01 bar's red part, and confirm \"Confirmed Ineligible: 36.1% (274)\"; then over its amber part, and confirm \"Potentially Ineligible: 10.0% (76)\", as in the cards. Hover over the 2025-02-01 Potentially Ineligible part, and confirm \"Potentially Ineligible: 10.2% (14)\".",
      "P8. In **Eligibility Logic**, confirm four rules: rule 1 **I/E eCRF** and rule 2 **Protocol Deviation** (Important and Non-important both count) give Confirmed Ineligible; rule 3 **EDC Query** (an open eligibility-related EDC query) and rule 4 **EDC PD** (an active eligibility-related EDC protocol deviation) give Potentially Ineligible. Confirm that the note says Potentially Ineligible is reporting only: it does not enter the qtl0001 metric or raise risk signals."
    )
  )
})
