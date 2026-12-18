// Cross-Study Risk Score Table Widget
function renderCrossStudyRiskScoreTable(el, input) {
    if (!input) {
        el.innerHTML = '<em>No input provided to widget</em>';
        return;
    }
    
    if (!input.dfSummary) {
        el.innerHTML = '<em>No summary data found in widget input</em>';
        return;
    }
    
    // Check that dfSummary is properly formatted as an array
    if (!Array.isArray(input.dfSummary)) {
        el.innerHTML = '<div style="padding: 20px; background: #fff3cd; border: 1px solid #ffeaa7; border-radius: 5px; color: #856404;"><h4>⚠️ Data Format Warning</h4><p><strong>Summary data must be provided as an array.</strong></p><p>Expected: Array of objects with GroupID, NumStudies, AvgRiskScore, etc.</p><p>Received: ' + typeof input.dfSummary + '</p></div>';
        return;
    }
    
    if (input.dfSummary.length === 0) {
        el.innerHTML = '<em>Summary data array is empty</em>';
        return;
    }

    // Check that dfResults is properly formatted as an array
    if (!Array.isArray(input.dfResults)) {
        el.innerHTML = '<div style="padding: 20px; background: #fff3cd; border: 1px solid #ffeaa7; border-radius: 5px; color: #856404;"><h4>⚠️ Data Format Error</h4><p><strong>Results data must be provided as an array.</strong></p><p>Expected: Array of objects with StudyID, GroupID, MetricID, etc.</p><p>Received: ' + typeof input.dfResults + '</p></div>';
        return;
    }
    
    const resultsArray = input.dfResults;
    const siteRiskScoreMetric = input.strSiteRiskMetric || 'Analysis_srs0001';
    // Adjacent comparison score and recent-action highlighting, as in the
    // site report's group overview.
    const comparisonMetric = typeof input.strComparisonRiskMetric === 'string' &&
        resultsArray.some(d => d.MetricID === input.strComparisonRiskMetric)
        ? input.strComparisonRiskMetric : null;
    const comparisonLabel = input.strComparisonRiskLabel || 'Adjusted Risk Score';
    const actionDetail = comparisonMetric && Array.isArray(input.dfComparisonRiskDetail)
        ? input.dfComparisonRiskDetail : [];
    // Keyed like the per-study rows below, whose GroupID is "{StudyID} {GroupID}".
    const actionByCell = {};
    actionDetail.forEach(row => {
        actionByCell[`${row.StudyID} ${row.GroupID}|${row.MetricID}`] = row;
    });
    const showActionControls = actionDetail.some(row => !isMissingActionValue(row.ActionWindowDays));
    const hasPoints = actionDetail.some(row => !isMissingActionValue(row.EffectiveWeight));
    // The points line states a share of the study's own adjusted total.
    const totalByStudySite = {};
    resultsArray.forEach(row => {
        if (row.MetricID === comparisonMetric) totalByStudySite[`${row.StudyID} ${row.GroupID}`] = row.Denominator;
    });
    const cellContext = { actionByCell, totals: totalByStudySite, label: comparisonLabel, hasActions: showActionControls };
    let actionControls = null;

    // Get unique study IDs for the study filter
    const uniqueStudies = [...new Set(resultsArray.map(d => d.StudyID))].sort();
    
    // Calculate SRS range for slider
    const srsValues = input.dfSummary.map(s => s.AvgRiskScore);
    const minSRS = Math.floor(Math.min(...srsValues));
    const maxSRS = Math.ceil(Math.max(...srsValues));

    const hasWeightingSummary = typeof input.strWeightingSummary === 'string' &&
        input.strWeightingSummary.trim().length > 0;

    // htmlwidgets sets an inline fixed height; the table grows past it, and the
    // sticky filter strip needs a parent as tall as the table.
    el.classList.add('cross-study-widget');

    let html = `
        <style>
            .cross-study-widget { height: auto !important; }
            /* Self-contained: the widget is also used without the report stylesheet. */
            .cross-study-container .cross-study-strip { position: sticky; top: 0; z-index: 1029; display: flex; flex-wrap: wrap; align-items: center; gap: 10px; background-color: #f1f7fe; border: 1px solid #cfe3fb; border-radius: 8px; padding: 6px 10px; margin: 12px 0 16px; box-shadow: 0 2px 6px rgba(60, 88, 127, 0.08); font-size: 13px; }
            .cross-study-strip label { margin: 0; font-weight: 600; color: #57606a; white-space: nowrap; }
            .cross-study-strip input[type="text"], .cross-study-strip input[type="number"], .cross-study-strip select { border: 1px solid #cfd8e3; border-radius: 6px; background-color: #ffffff; padding: 3px 8px; font-size: 13px; }
            .cross-study-strip input[type="range"] { width: 90px; vertical-align: middle; }
            .cross-study-strip .cs-spacer { flex: 1; }
            .cross-study-strip #filter-info { color: #57606a; }
            .cross-study-container button.cs-btn { border: 1px solid #cfd8e3; border-radius: 6px; background-color: #ffffff; color: #3C587F; font-size: 13px; padding: 3px 10px; cursor: pointer; white-space: nowrap; }
            .cross-study-container button.cs-btn:hover { background-color: #e3edf9; }
            .cross-study-controls { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; margin: 0 0 10px; font-size: 13px; }
            .cross-study-controls label { margin: 0; font-weight: normal; }
            .cross-study-legend:not(:empty) { margin: 0 0 8px; }
            .cs-menu-wrap { position: relative; display: inline-block; }
            .cs-menu { position: absolute; z-index: 1030; top: 100%; left: 0; margin-top: 4px; min-width: 190px; max-height: 320px; overflow-y: auto; background-color: #ffffff; border: 1px solid #cfd8e3; border-radius: 8px; box-shadow: 0 4px 14px rgba(60, 88, 127, 0.18); padding: 4px; }
            .cs-menu[hidden] { display: none; }
            .cs-menu label, .cs-menu button { display: block; width: 100%; text-align: left; padding: 4px 8px; border: 0; border-radius: 4px; background: transparent; font-weight: normal; color: #24292f; white-space: nowrap; cursor: pointer; }
            .cs-menu label:hover, .cs-menu button:hover { background-color: #e3edf9; }
            .cs-weighting-panel { border: 1px solid #dfe5ec; border-radius: 8px; padding: 10px 14px; margin: 0 0 12px; }
            .cs-weighting-panel[hidden] { display: none; }
            .cross-study-frame { overflow-x: auto; border: 1px solid #dfe5ec; border-radius: 8px; }
            .cross-study-frame table { margin-bottom: 0; }
            /* A tinted band and an indented study label let reviewers see at a glance where one site ends and the next begins. */
            table.group-overview > tbody > tr.site-summary:first-child > td { border-top: 1px solid #8c959f; background-color: #e9eef5; color: #1b2d4a; font-size: 14.5px; font-weight: 700; padding: 8px 12px; text-align: left; }
            table.cross-study-unified-table > tbody > tr:not(.site-summary) > td.group-overview--GroupLabel { padding-left: 36px; color: #57606a; }
            table.group-overview > tbody:first-of-type > tr.site-summary:first-child > td { border-top: 0; }
        </style>
        <div class="cross-study-container">`;
    // gsmViz's groupOverview table attaches mouseover/mouseout handlers to every
    // detail row that set/clear an inline background-color for its own hover
    // effect (see addRowHighlighting.js), which would otherwise wipe out our
    // "selected study" highlight on mouseout. `!important` here beats that
    // inline (non-important) override regardless of hover state. Unscoped to
    // match this file's other widget classes (.gsm-srs, .site-summary, etc.),
    // since the table itself ends up outside the .cross-study-container div.
    // The table uses separate borders and a pinned label cell that paints
    // white, so the accent is an inset shadow on that cell, not a row border.
    html += '<style>.study-row-selected { background-color: #fff3cd !important; }' +
        ' table.group-overview > tbody > tr.study-row-selected > td:first-child:not([colspan]) { background-color: #fff3cd; box-shadow: inset 4px 0 0 #f5a623, 1px 0 0 #dfe5ec; }</style>';

    // Filter strip: stays in view while the table scrolls.
    html += '<div class="rm-filter-strip cross-study-strip">';
    html += '<input type="text" id="site-search" placeholder="Search site or investigator" aria-label="Search sites" size="22" />';
    html += '<div class="cs-menu-wrap">';
    html += '<button type="button" id="study-filter-toggle" class="cs-btn" aria-haspopup="true" aria-expanded="false" aria-controls="study-filter">Studies: All</button>';
    html += '<div id="study-filter" class="cs-menu" hidden>';
    uniqueStudies.forEach(study => {
        html += `<label><input type="checkbox" value="${study}" /> ${study}</label>`;
    });
    html += '</div></div>';
    html += '<label for="srs-min-slider">Avg SRS</label>';
    html += `<input type="range" id="srs-min-slider" min="${minSRS}" max="${maxSRS}" value="${minSRS}" aria-label="Minimum average SRS" />`;
    html += `<span id="srs-min-value">${minSRS}</span><span>to</span>`;
    html += `<input type="range" id="srs-max-slider" min="${minSRS}" max="${maxSRS}" value="${maxSRS}" aria-label="Maximum average SRS" />`;
    html += `<span id="srs-max-value">${maxSRS}</span>`;
    html += '<label for="study-count-filter">Min studies</label>';
    html += '<input type="number" id="study-count-filter" min="1" value="1" style="width:64px;" />';
    html += '<label for="sort-by">Sort</label>';
    html += '<select id="sort-by">';
    html += '<option value="srs-desc">Avg SRS (High to Low)</option>';
    html += '<option value="srs-asc">Avg SRS (Low to High)</option>';
    html += '<option value="max-srs-desc">Max SRS (High to Low)</option>';
    html += '<option value="max-srs-asc">Max SRS (Low to High)</option>';
    html += '<option value="studies-desc">Study Count (High to Low)</option>';
    html += '<option value="studies-asc">Study Count (Low to High)</option>';
    html += '<option value="enrollment-desc">Enrollment Count (High to Low)</option>';
    html += '<option value="enrollment-asc">Enrollment Count (Low to High)</option>';
    html += '<option value="site-asc">Site ID (A to Z)</option>';
    html += '<option value="site-desc">Site ID (Z to A)</option>';
    html += '<option value="investigator-asc">Investigator (A to Z)</option>';
    html += '<option value="investigator-desc">Investigator (Z to A)</option>';
    html += '</select>';
    html += '<span class="cs-spacer"></span>';
    html += '<span id="filter-info"></span>';
    html += '<button type="button" id="reset-filters" class="cs-btn">Reset filters</button>';
    html += '</div>';

    // Controls row. Downloads follow the current view: visible sites, their
    // order and the displayed (study-filtered) badge values.
    html += '<div class="cross-study-controls">';
    html += '<button type="button" id="expand-all" class="cs-btn">+ Expand all</button>';
    html += '<button type="button" id="collapse-all" class="cs-btn">− Collapse all</button>';
    html += '<div class="cs-menu-wrap">';
    html += '<button type="button" id="download-toggle" class="cs-btn" aria-haspopup="true" aria-expanded="false" aria-controls="download-menu">Download ▾</button>';
    html += '<div id="download-menu" class="cs-menu cross-study-downloads" hidden>';
    [['summary', 'Download site summary (XLSX)', 'One row per visible site: Site, Studies, Enrolled, Avg SRS, Max SRS'],
        ['detail', 'Download site/study detail (XLSX)', 'One row per visible site, study and KRI, as in the expanded rows']]
        .forEach(([table, label, title]) => {
            html += `<button type="button" data-export="${table}" title="${title}">${label}</button>`;
        });
    html += '</div></div>';
    if (hasWeightingSummary) {
        html += '<button type="button" id="weighting-toggle" class="cs-btn" aria-expanded="false" aria-controls="weighting-panel">How SRS weighting works</button>';
    }
    html += '</div>';
    if (hasWeightingSummary) {
        html += `<div id="weighting-panel" class="cs-weighting-panel" hidden>${input.strWeightingSummary}</div>`;
    }
    if (showActionControls || hasPoints) {
        html += '<div class="cross-study-legend"></div>';
    }

    html += '<div class="cross-study-frame">';
    html += '<table class="cross-study-unified-table group-overview" style="width:100%;">';
    html += '<thead id="unified-thead"></thead>';
    
    // Create a tbody for each site
    input.dfSummary.forEach((siteRow, siteIndex) => {
        html += `<tbody id="site-tbody-${siteIndex}"></tbody>`;
    });
    
    html += '</table></div></div>';
    
    // Set initial HTML
    el.innerHTML = html;
    setupSRSWeightingExamples(el);
    setupMenus(el);
    
    // Flag to track if we've set the unified header
    let headerSet = false;
    
    // Now render gsmViz tables for each site
    input.dfSummary.forEach((siteRow, siteIndex) => {
        const siteTbody = el.querySelector(`#site-tbody-${siteIndex}`);
        
        if (!siteTbody) return;
        
        // Create site summary row
        const investigatorName = siteRow.InvestigatorName || 'Unknown';
        const hasEnrollment = siteRow.TotalEnrollment !== undefined && siteRow.TotalEnrollment !== null && !isNaN(siteRow.TotalEnrollment);
        const avgRiskBadge = getRiskScoreBadge(siteRow.AvgRiskScore, 'Avg', 'avg');
        const maxRiskBadge = getRiskScoreBadge(siteRow.MaxRiskScore, 'Max', 'max');
        const studyCountBadge = getStudyCountBadge(siteRow.NumStudies);
        const enrollmentBadge = hasEnrollment ? getEnrollmentBadge(siteRow.TotalEnrollment) : '';

        const summaryRow = document.createElement('tr');
        summaryRow.className = 'site-summary';
        summaryRow.style.cssText = 'cursor:pointer;';
        summaryRow.dataset.siteIndex = siteIndex;
        summaryRow.dataset.avgRiskScore = siteRow.AvgRiskScore;
        summaryRow.dataset.maxRiskScore = siteRow.MaxRiskScore;
        summaryRow.dataset.numStudies = siteRow.NumStudies;
        summaryRow.dataset.enrollmentCount = hasEnrollment ? siteRow.TotalEnrollment : 0;
        summaryRow.dataset.siteId = siteRow.GroupID || '';
        summaryRow.dataset.investigatorName = investigatorName;
        summaryRow.innerHTML = `
            <td colspan="100">
                <span class="toggle-indicator" style="display:inline-block; width:20px; font-weight:bold;">−</span>
                ${siteRow.GroupID} (${investigatorName})
                <span style="float:right;">
                    ${studyCountBadge}
                    ${enrollmentBadge}
                    ${avgRiskBadge}
                    ${maxRiskBadge}
                </span>
            </td>
        `;
        
        // Get study-level data for this site
        const siteResults = resultsArray.filter(d => 
            d.GroupID === siteRow.GroupID && d.GroupLevel === 'Site'
        );
        
        // Store unique study IDs for this site
        const siteStudyIds = [...new Set(siteResults.map(r => r.StudyID))];
        summaryRow.dataset.studies = JSON.stringify(siteStudyIds);
        
        // Add click event to toggle visibility
        summaryRow.addEventListener('click', function() {
            const tbody = this.parentElement;
            const studyRows = Array.from(tbody.querySelectorAll('tr:not(.site-summary)'));
            const indicator = this.querySelector('.toggle-indicator');
            
            studyRows.forEach(row => {
                if (row.style.display === 'none') {
                    row.style.display = '';
                    indicator.textContent = '−';
                } else {
                    row.style.display = 'none';
                    indicator.textContent = '+';
                }
            });
        });
        
        siteTbody.appendChild(summaryRow);
        
        // Transform data to use StudyID as GroupID (prepend as requested)
        const transformedResults = siteResults.map(d => ({
            ...d,
            GroupID: `${d.StudyID} ${d.GroupID}`
        }));

        // Prepare Metadata - Show study info on hover, but use enrollment info for the specific study
        const siteCounts = input.dfGroups.filter(d =>
            d.GroupID === siteRow.GroupID && d.GroupLevel === 'Site' && d.Param == "ParticipantCount"
        );

        // Per-study SRS and enrollment, so the summary badges can be recalculated
        // for just the studies selected in the "Filter by Study" control.
        const srsByStudy = {};
        siteResults
            .filter(d => d.MetricID === siteRiskScoreMetric)
            .forEach(d => { srsByStudy[d.StudyID] = parseFloat(d.Score); });

        const enrollmentByStudy = {};
        siteCounts.forEach(c => { enrollmentByStudy[c.StudyID] = parseFloat(c.Value); });

        summaryRow.dataset.srsByStudy = JSON.stringify(srsByStudy);
        summaryRow.dataset.enrollmentByStudy = JSON.stringify(enrollmentByStudy);
        summaryRow.dataset.baselineAvgRiskScore = siteRow.AvgRiskScore;
        summaryRow.dataset.baselineMaxRiskScore = siteRow.MaxRiskScore;
        summaryRow.dataset.baselineEnrollmentCount = hasEnrollment ? siteRow.TotalEnrollment : NaN;

        const studyGroups = input.dfGroups.filter(d => 
            d.GroupLevel === 'Study'
        ).map(d=> {
            // Find the site-level ParticipantCount for this specific study-site combination
            const siteParticipantCount = siteCounts.find(count => 
                count.StudyID === d.StudyID
            );
        
            return {
                ...d,
                GroupLevel:"Site",
                GroupID: `${d.GroupID} ${siteRow.GroupID}`,
                Value: d.Param == "ParticipantCount" ? (siteParticipantCount ? siteParticipantCount.Value : "??") : d.Value
            };
        });



        // Check if gsmViz is available
        if (typeof gsmViz !== 'undefined' && gsmViz.default && gsmViz.default.groupOverview) {
            try {
                // Create a temporary container for gsmViz to render into
                const tempContainer = document.createElement('div');
                
                // Create the gsmViz groupOverview instance
                const instance = gsmViz.default.groupOverview(
                    tempContainer,
                    transformedResults,
                    {
                        GroupLevel: 'Site',
                        groupLabelKey: 'nickname',
                        SiteRiskScoreMetricID: siteRiskScoreMetric,
                        ComparisonRiskScoreMetricID: comparisonMetric,
                        ComparisonRiskScoreLabel: comparisonLabel
                    },
                    studyGroups,
                    input.dfMetrics
                );
                
                // Extract the table created by gsmViz
                const gsmVizTable = tempContainer.querySelector('table.group-overview');
                
                if (gsmVizTable) {
                    // Copy header to unified thead (only once)
                    if (!headerSet) {
                        const unifiedThead = el.querySelector('#unified-thead');
                        const gsmVizThead = gsmVizTable.querySelector('thead');
                        if (gsmVizThead) {
                            unifiedThead.innerHTML = gsmVizThead.innerHTML;
                            headerSet = true;
                        }
                    }
                    
                    // Move body rows from gsmViz table to our site tbody
                    const gsmVizTbody = gsmVizTable.querySelector('tbody');
                    if (gsmVizTbody) {
                        const rows = Array.from(gsmVizTbody.querySelectorAll('tr'));

                        // Tag each row with its StudyID so the "Filter by Study" control can
                        // highlight/reorder it later. gsmViz sorts rows internally (by flag
                        // counts, not input order), so we can't infer StudyID from row
                        // position. Instead, read it straight out of the row's own Group
                        // label cell, whose text is "{StudyID} {siteGroupID} (nickname)"
                        // since transformedResults set GroupID to that same string.
                        rows.forEach(row => {
                            const groupLabelCell = row.querySelector('.group-overview--GroupLabel');
                            const labelText = groupLabelCell ? groupLabelCell.textContent : '';
                            const siteIdIndex = labelText.indexOf(siteRow.GroupID);
                            row.dataset.studyId = siteIdIndex > 0 ? labelText.slice(0, siteIdIndex).trim() : '';
                        });

                        // Sort rows by SRS (high to low)
                        rows.sort((a, b) => {
                            // Get SRS from the siteRiskScore column
                            const srsColA = a.querySelector('.group-overview--siteRiskScore');
                            const srsColB = b.querySelector('.group-overview--siteRiskScore');
                            const srsA = srsColA ? parseFloat(srsColA.textContent || 0) : 0;
                            const srsB = srsColB ? parseFloat(srsColB.textContent || 0) : 0;
                            return srsB - srsA; // High to low
                        });
                        
                        rows.forEach(row => {
                            siteTbody.appendChild(row);
                        });
                        markRecentActions(siteTbody, cellContext, actionControls && actionControls.state);
                    }
                }
                
                console.log(`Created gsmViz groupOverview for site ${siteRow.GroupID}:`, instance);
            } catch (error) {
                console.error(`Error creating gsmViz for site ${siteRow.GroupID}:`, error);
                const errorRow = document.createElement('tr');
                errorRow.innerHTML = `<td colspan="100" style="padding:10px;color:#d32f2f;">Error rendering table: ${error.message}</td>`;
                siteTbody.appendChild(errorRow);
            }
        } else {
            console.warn('gsmViz library not available');
            const warningRow = document.createElement('tr');
            warningRow.innerHTML = `<td colspan="100" style="padding:10px;color:#856404;">gsmViz library not loaded. Please ensure gsmViz is included in dependencies.</td>`;
            siteTbody.appendChild(warningRow);
        }
    });
    
    // The widget is not a group overview, so it places the module's controls
    // and legend itself.
    if (showActionControls || hasPoints) {
        const redraw = () => el.querySelectorAll('tbody[id^="site-tbody-"]').forEach(tbody =>
            markRecentActions(tbody, cellContext, actionControls.state));
        actionControls = gsmKriCellMarks.controls({
            hasActions: showActionControls,
            hasPoints,
            label: comparisonLabel,
            onChange: redraw
        });
        el.querySelector('.cross-study-controls').append(actionControls.element);
        el.querySelector('.cross-study-legend').append(actionControls.legend);
        // Rows drawn above ran before the controls existed.
        redraw();
    }

    // Set up filter event listeners
    setupFilters(el, input.dfSummary);

    const exportContext = {
        results: resultsArray, metrics: input.dfMetrics || [], groups: input.dfGroups || [],
        siteRiskScoreMetric, comparisonMetric, comparisonLabel, actionByCell,
        hasActions: actionDetail.length > 0, hasActionDates: showActionControls
    };
    el.querySelectorAll('button[data-export]').forEach(button => {
        button.addEventListener('click', () => {
            const summary = button.dataset.export === 'summary';
            const rows = summary ? crossStudySummaryRows(el) : crossStudyDetailRows(el, exportContext);
            const name = summary ? 'cross-study-site-summary' : 'cross-study-site-study-detail';
            downloadBlob(new Blob([makeXlsx(rows, summary ? 'Site Summary' : 'Site Study Detail')], {
                type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
            }), `${name}.xlsx`);
        });
    });
}

// ---- Downloads -------------------------------------------------------------
// Rows are arrays with the header first; cells are numbers, strings or null.

function visibleSiteBodies(el) {
    return [...el.querySelectorAll('tbody[id^="site-tbody-"]')]
        .filter(tbody => tbody.style.display !== 'none' && tbody.querySelector('.site-summary'));
}

function exportNumber(value, digits) {
    if (isMissingActionValue(value)) return null;
    const number = Number(value);
    if (!Number.isFinite(number)) return null;
    return digits === undefined ? number : Number(number.toFixed(digits));
}

// The collapsed view: one row per visible site with its badge values as shown.
function crossStudySummaryRows(el) {
    const rows = [['Site', 'Studies', 'Enrolled', 'Avg SRS', 'Max SRS']];
    visibleSiteBodies(el).forEach(tbody => {
        const summary = tbody.querySelector('.site-summary').dataset;
        const hasEnrollment = Boolean(tbody.querySelector('.gsm-enrollmentCount'));
        rows.push([
            `${summary.siteId} (${summary.investigatorName})`,
            exportNumber(summary.numStudies),
            hasEnrollment ? exportNumber(summary.enrollmentCount) : null,
            exportNumber(summary.avgRiskScore, 1),
            exportNumber(summary.maxRiskScore, 1)
        ]);
    });
    return rows;
}

// The expanded view in long form: one row per visible site, study and KRI, in
// the order shown, repeating the per-study columns of the matrix on each row.
function crossStudyDetailRows(el, ctx) {
    const header = ['Site', 'Investigator', 'Study', 'Snapshot Date', 'Enrolled', 'Red Flags', 'Amber Flags', 'Risk Score'];
    if (ctx.comparisonMetric) header.push(ctx.comparisonLabel);
    header.push('KRI', 'KRI Name', 'Metric ID', 'Flag', 'Score', 'Numerator', 'Denominator', 'Metric');
    if (ctx.hasActions) header.push('Action State', 'Last Addressed', 'Days Ago', 'Action Within 90 Days');
    const rows = [header];

    const scoreMetrics = [ctx.siteRiskScoreMetric, ctx.comparisonMetric].filter(Boolean);
    const byCell = {};
    ctx.results.forEach(result => {
        if (result.GroupLevel === 'Site') byCell[`${result.StudyID}|${result.GroupID}|${result.MetricID}`] = result;
    });
    const kris = ctx.metrics.filter(metric => !scoreMetrics.includes(metric.MetricID));

    visibleSiteBodies(el).forEach(tbody => {
        const summary = tbody.querySelector('.site-summary').dataset;
        const site = summary.siteId;
        tbody.querySelectorAll('tr:not(.site-summary)').forEach(studyRow => {
            const study = studyRow.dataset.studyId;
            if (!study) return;
            const studyResults = ctx.results.filter(result =>
                result.GroupLevel === 'Site' && result.StudyID === study && result.GroupID === site);
            const signals = studyResults.filter(result => !scoreMetrics.includes(result.MetricID));
            const flagCount = level => signals.filter(result => Math.abs(parseInt(result.Flag)) === level).length;
            const enrolled = ctx.groups.find(group => group.GroupLevel === 'Site' && group.StudyID === study &&
                group.GroupID === site && group.Param === 'ParticipantCount');
            const score = metric => byCell[`${study}|${site}|${metric}`]?.Score;
            const studyColumns = [
                site, summary.investigatorName, study,
                studyResults.find(result => !isMissingActionValue(result.SnapshotDate))?.SnapshotDate ?? null,
                exportNumber(enrolled?.Value), flagCount(2), flagCount(1),
                exportNumber(score(ctx.siteRiskScoreMetric), 0)
            ];
            if (ctx.comparisonMetric) studyColumns.push(exportNumber(score(ctx.comparisonMetric), 0));

            kris.forEach(metric => {
                const result = byCell[`${study}|${site}|${metric.MetricID}`];
                if (!result) return;
                const row = [...studyColumns,
                    metric.Abbreviation || metric.MetricID, metric.Metric || null, metric.MetricID,
                    exportNumber(result.Flag), exportNumber(result.Score), exportNumber(result.Numerator),
                    exportNumber(result.Denominator), exportNumber(result.Metric)];
                if (ctx.hasActions && !ctx.hasActionDates) {
                    // Points-only detail: the columns stay for a stable layout.
                    row.push(null, null, null, null);
                } else if (ctx.hasActions) {
                    const action = ctx.actionByCell[`${study} ${site}|${metric.MetricID}`];
                    row.push(
                        action ? displayedActionState(action) : null,
                        action && !isMissingActionValue(action.LastActionedDate) ? action.LastActionedDate : null,
                        action ? exportNumber(action.DaysSinceAction) : null,
                        action && isRecentAction(action) ? 'Yes' : 'No'
                    );
                }
                rows.push(row);
            });
        });
    });
    return rows;
}

function downloadBlob(blob, filename) {
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = filename;
    document.body.appendChild(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 0);
}

// Minimal single-sheet .xlsx: SpreadsheetML parts in an uncompressed (stored)
// zip, with inline strings, a bold header and a frozen first row. Avoids a
// spreadsheet library dependency in self-contained reports.
function makeXlsx(rows, sheetName) {
    const escapeXml = text => String(text)
        .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '')
        .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
    const columnName = index => {
        let name = '';
        for (let n = index + 1; n > 0; n = Math.floor((n - 1) / 26)) name = String.fromCharCode(65 + (n - 1) % 26) + name;
        return name;
    };
    const sheetRows = rows.map((row, r) => {
        const cells = row.map((value, c) => {
            if (value === null || value === undefined || value === '') return '';
            const ref = `${columnName(c)}${r + 1}`;
            const style = r === 0 ? ' s="1"' : '';
            if (typeof value === 'number' && Number.isFinite(value)) return `<c r="${ref}"${style}><v>${value}</v></c>`;
            // Only mark whitespace-significant text; some readers mis-parse the attribute.
            const space = /^\s|\s$/.test(String(value)) ? ' xml:space="preserve"' : '';
            return `<c r="${ref}"${style} t="inlineStr"><is><t${space}>${escapeXml(value)}</t></is></c>`;
        }).join('');
        return `<row r="${r + 1}">${cells}</row>`;
    }).join('');
    const main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
    const rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
    const xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
    const files = [
        ['[Content_Types].xml', `${xml}<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>`],
        ['_rels/.rels', `${xml}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="${rel}/officeDocument" Target="xl/workbook.xml"/></Relationships>`],
        ['xl/workbook.xml', `${xml}<workbook xmlns="${main}" xmlns:r="${rel}"><sheets><sheet name="${escapeXml(sheetName)}" sheetId="1" r:id="rId1"/></sheets></workbook>`],
        ['xl/_rels/workbook.xml.rels', `${xml}<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="${rel}/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="${rel}/styles" Target="styles.xml"/></Relationships>`],
        ['xl/styles.xml', `${xml}<styleSheet xmlns="${main}"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>`],
        ['xl/worksheets/sheet1.xml', `${xml}<worksheet xmlns="${main}" xmlns:r="${rel}"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><sheetData>${sheetRows}</sheetData></worksheet>`]
    ];
    return makeStoredZip(files);
}

function makeStoredZip(files) {
    const encoder = new TextEncoder();
    const crcTable = Array.from({ length: 256 }, (_, n) => {
        let c = n;
        for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
        return c >>> 0;
    });
    const crc32 = bytes => {
        let crc = 0xFFFFFFFF;
        for (let i = 0; i < bytes.length; i++) crc = crcTable[(crc ^ bytes[i]) & 0xFF] ^ (crc >>> 8);
        return (crc ^ 0xFFFFFFFF) >>> 0;
    };
    const now = new Date();
    const dosTime = (now.getHours() << 11) | (now.getMinutes() << 5) | Math.floor(now.getSeconds() / 2);
    const dosDate = ((now.getFullYear() - 1980) << 9) | ((now.getMonth() + 1) << 5) | now.getDate();
    const parts = [];
    const central = [];
    let offset = 0;
    files.forEach(([name, content]) => {
        const nameBytes = encoder.encode(name);
        const data = encoder.encode(content);
        const crc = crc32(data);
        const local = new DataView(new ArrayBuffer(30));
        [[0, 0x04034b50, 4], [4, 20, 2], [6, 0x0800, 2], [8, 0, 2], [10, dosTime, 2], [12, dosDate, 2],
            [14, crc, 4], [18, data.length, 4], [22, data.length, 4], [26, nameBytes.length, 2], [28, 0, 2]]
            .forEach(([at, value, size]) => size === 4 ? local.setUint32(at, value, true) : local.setUint16(at, value, true));
        const entry = new DataView(new ArrayBuffer(46));
        [[0, 0x02014b50, 4], [4, 20, 2], [6, 20, 2], [8, 0x0800, 2], [10, 0, 2], [12, dosTime, 2], [14, dosDate, 2],
            [16, crc, 4], [20, data.length, 4], [24, data.length, 4], [28, nameBytes.length, 2], [30, 0, 2],
            [32, 0, 2], [34, 0, 2], [36, 0, 2], [38, 0, 4], [42, offset, 4]]
            .forEach(([at, value, size]) => size === 4 ? entry.setUint32(at, value, true) : entry.setUint16(at, value, true));
        parts.push(new Uint8Array(local.buffer), nameBytes, data);
        central.push(new Uint8Array(entry.buffer), nameBytes);
        offset += 30 + nameBytes.length + data.length;
    });
    const centralSize = central.reduce((total, part) => total + part.length, 0);
    const end = new DataView(new ArrayBuffer(22));
    [[0, 0x06054b50, 4], [4, 0, 2], [6, 0, 2], [8, files.length, 2], [10, files.length, 2],
        [12, centralSize, 4], [16, offset, 4], [20, 0, 2]]
        .forEach(([at, value, size]) => size === 4 ? end.setUint32(at, value, true) : end.setUint16(at, value, true));
    const all = [...parts, ...central, new Uint8Array(end.buffer)];
    const output = new Uint8Array(all.reduce((total, part) => total + part.length, 0));
    let position = 0;
    all.forEach(part => { output.set(part, position); position += part.length; });
    return output;
}

// Action marks, matching the site report: an action recorded 0 through 90 days
// before the assessment date marks that KRI cell with its action state.
const ACTION_WINDOW_DAYS = 90;

function isMissingActionValue(value) {
    return value === null || value === undefined || value === 'NA' || value === '';
}

function isRecentAction(row) {
    return !isMissingActionValue(row.LastActionedDate) &&
        !isMissingActionValue(row.DaysSinceAction) &&
        Number.isFinite(Number(row.DaysSinceAction)) &&
        Number(row.DaysSinceAction) >= 0 && Number(row.DaysSinceAction) <= ACTION_WINDOW_DAYS;
}

function displayedActionState(row) {
    return isMissingActionValue(row.ActionState) ||
        ['Not flagged', 'Not assessed'].includes(row.ActionState) ? 'Not recorded' : row.ActionState;
}

function latestActionText(row) {
    return `Latest action: ${displayedActionState(row)}. ` +
        `Last addressed: ${isMissingActionValue(row.LastActionedDate) ? '-' : row.LastActionedDate}. ` +
        `Days ago: ${isMissingActionValue(row.DaysSinceAction) ? '-' : row.DaysSinceAction}.`;
}

function markRecentActions(container, { actionByCell, totals, label, hasActions }, controlsState) {
    container.querySelectorAll('td.group-overview--metric').forEach(cell => {
        const datum = cell.__data__;
        if (!datum) return;
        const row = actionByCell[`${datum.GroupID}|${datum.MetricID}`];
        gsmKriCellMarks.drawMark(cell, hasActions && controlsState && controlsState.actions
            ? gsmKriCellMarks.markState(row, datum.Flag, Boolean(row && isRecentAction(row)))
            : null);
        gsmKriCellMarks.drawPoints(cell, row && row.EffectiveWeight,
            controlsState && controlsState.points ? controlsState.mode : null);
        if (!row) return;
        // Recomposed on every pass: the points line depends on the study's total.
        const action = isMissingActionValue(row.ActionWindowDays) ? '' : latestActionText(row);
        const points = gsmKriCellMarks.pointsText(row.Weight, row.EffectiveWeight, totals[datum.GroupID], label);
        cell.title = [datum.tooltipContent, action, points].filter(Boolean).join('\n');
        if (action) cell.setAttribute('aria-description', action);
    });
}

// Toggle buttons open a menu next to them; a click outside or Escape closes it.
function setupMenus(el) {
    const pairs = [['#study-filter-toggle', '#study-filter'], ['#download-toggle', '#download-menu']]
        .map(([toggle, menu]) => [el.querySelector(toggle), el.querySelector(menu)]);
    const close = (except) => pairs.forEach(([toggle, menu]) => {
        if (menu !== except) {
            menu.hidden = true;
            toggle.setAttribute('aria-expanded', 'false');
        }
    });
    pairs.forEach(([toggle, menu]) => toggle.addEventListener('click', () => {
        close(menu);
        menu.hidden = !menu.hidden;
        toggle.setAttribute('aria-expanded', String(!menu.hidden));
    }));
    // renderValue runs again on re-render; drop the previous pair so they
    // don't accumulate on the document.
    if (el._csDocListeners) {
        el.ownerDocument.removeEventListener('click', el._csDocListeners.click);
        el.ownerDocument.removeEventListener('keydown', el._csDocListeners.keydown);
    }
    el._csDocListeners = {
        click: event => {
            if (!event.target.closest('.cs-menu-wrap')) close(null);
        },
        keydown: event => {
            if (event.key === 'Escape') close(null);
        }
    };
    el.ownerDocument.addEventListener('click', el._csDocListeners.click);
    el.ownerDocument.addEventListener('keydown', el._csDocListeners.keydown);

    const weightingToggle = el.querySelector('#weighting-toggle');
    if (weightingToggle) {
        const panel = el.querySelector('#weighting-panel');
        weightingToggle.addEventListener('click', () => {
            panel.hidden = !panel.hidden;
            weightingToggle.setAttribute('aria-expanded', String(!panel.hidden));
        });
    }
}

function setupFilters(el, dfSummary) {
    const srsMinSlider = el.querySelector('#srs-min-slider');
    const srsMaxSlider = el.querySelector('#srs-max-slider');
    const srsMinValue = el.querySelector('#srs-min-value');
    const srsMaxValue = el.querySelector('#srs-max-value');
    const studyCountFilter = el.querySelector('#study-count-filter');
    const studyFilter = el.querySelector('#study-filter');
    const studyToggle = el.querySelector('#study-filter-toggle');
    const searchBox = el.querySelector('#site-search');
    const sortBy = el.querySelector('#sort-by');
    const resetButton = el.querySelector('#reset-filters');
    const filterInfo = el.querySelector('#filter-info');
    
    function applySorting() {
        const sortValue = sortBy.value;
        const table = el.querySelector('.cross-study-unified-table');
        const allTbodies = Array.from(el.querySelectorAll('tbody[id^="site-tbody-"]'));
        
        // Create array of tbody elements with their sort values
        const tbodyData = allTbodies.map(tbody => {
            const summaryRow = tbody.querySelector('.site-summary');
            if (!summaryRow) return null;
            
            return {
                tbody: tbody,
                srs: parseFloat(summaryRow.dataset.avgRiskScore),
                maxSrs: parseFloat(summaryRow.dataset.maxRiskScore),
                studies: parseInt(summaryRow.dataset.numStudies),
                enrollment: parseFloat(summaryRow.dataset.enrollmentCount),
                siteId: (summaryRow.dataset.siteId || '').toLowerCase(),
                investigator: (summaryRow.dataset.investigatorName || '').toLowerCase()
            };
        }).filter(d => d !== null);
        
        // Sort based on selection
        tbodyData.sort((a, b) => {
            switch(sortValue) {
                case 'srs-desc':
                    return b.srs - a.srs;
                case 'srs-asc':
                    return a.srs - b.srs;
                case 'max-srs-desc':
                    return b.maxSrs - a.maxSrs;
                case 'max-srs-asc':
                    return a.maxSrs - b.maxSrs;
                case 'studies-desc':
                    return b.studies - a.studies;
                case 'studies-asc':
                    return a.studies - b.studies;
                case 'enrollment-desc':
                    return b.enrollment - a.enrollment;
                case 'enrollment-asc':
                    return a.enrollment - b.enrollment;
                case 'site-asc':
                    return a.siteId.localeCompare(b.siteId);
                case 'site-desc':
                    return b.siteId.localeCompare(a.siteId);
                case 'investigator-asc':
                    return a.investigator.localeCompare(b.investigator);
                case 'investigator-desc':
                    return b.investigator.localeCompare(a.investigator);
                default:
                    return 0;
            }
        });
        
        // Reorder tbody elements in the table
        const thead = table.querySelector('thead');
        tbodyData.forEach(data => {
            table.appendChild(data.tbody);
        });
    }
    
    function applyFilters() {
        const minSRS = parseFloat(srsMinSlider.value);
        const maxSRS = parseFloat(srsMaxSlider.value);
        const minStudyCount = parseInt(studyCountFilter.value);
        const selectedStudies = getSelectedStudies();
        const searchTerm = searchBox.value.toLowerCase().trim();
        
        let visibleCount = 0;
        let totalCount = 0;
        
        // Get all site tbody elements
        const allTbodies = el.querySelectorAll('tbody[id^="site-tbody-"]');
        
        allTbodies.forEach(tbody => {
            const summaryRow = tbody.querySelector('.site-summary');
            if (!summaryRow) return;
            
            totalCount++;
            
            const avgRiskScore = parseFloat(summaryRow.dataset.avgRiskScore);
            const numStudies = parseInt(summaryRow.dataset.numStudies);
            const siteStudies = JSON.parse(summaryRow.dataset.studies || '[]');
            const siteId = (summaryRow.dataset.siteId || '').toLowerCase();
            const investigatorName = (summaryRow.dataset.investigatorName || '').toLowerCase();
            
            let show = true;
            
            // Check SRS range
            if (avgRiskScore < minSRS || avgRiskScore > maxSRS) {
                show = false;
            }
            
            // Check study count
            if (numStudies < minStudyCount) {
                show = false;
            }
            
            // Check study filter
            if (selectedStudies.length > 0 && !selectedStudies.some(study => siteStudies.includes(study))) {
                show = false;
            }
            
            // Check search term
            if (searchTerm && !siteId.includes(searchTerm) && !investigatorName.includes(searchTerm)) {
                show = false;
            }
            
            // Show/hide the entire tbody
            if (show) {
                tbody.style.display = '';
                visibleCount++;
            } else {
                tbody.style.display = 'none';
            }
        });
        
        // Update filter info
        const filters = [];
        if (minSRS > parseFloat(srsMinSlider.min) || maxSRS < parseFloat(srsMaxSlider.max)) {
            filters.push(`SRS: ${minSRS.toFixed(1)}-${maxSRS.toFixed(1)}`);
        }
        if (minStudyCount > 1) {
            filters.push(`Min ${minStudyCount} studies`);
        }
        if (selectedStudies.length > 0) {
            filters.push(`Studies: ${selectedStudies.join(', ')}`);
        }
        if (searchTerm) {
            filters.push(`Search: "${searchTerm}"`);
        }
        
        if (filters.length > 0) {
            filterInfo.innerHTML = `<strong>Active filters:</strong> ${filters.join(', ')} | Showing ${visibleCount} of ${totalCount} sites`;
        } else {
            filterInfo.innerHTML = `Showing all ${totalCount} sites`;
        }
    }

    // Recalculate each site's Avg/Max SRS and Enrollment badges from only the
    // studies selected in "Filter by Study" (falls back to the all-study values
    // when nothing is selected). Also keeps the sort-by data attributes in sync
    // so sorting reflects whatever is currently displayed.
    function updateSiteMetrics(selectedStudies) {
        const allTbodies = el.querySelectorAll('tbody[id^="site-tbody-"]');

        allTbodies.forEach(tbody => {
            const summaryRow = tbody.querySelector('.site-summary');
            if (!summaryRow) return;

            const siteStudies = JSON.parse(summaryRow.dataset.studies || '[]');
            const srsByStudy = JSON.parse(summaryRow.dataset.srsByStudy || '{}');
            const enrollmentByStudy = JSON.parse(summaryRow.dataset.enrollmentByStudy || '{}');
            const baselineAvg = parseFloat(summaryRow.dataset.baselineAvgRiskScore);
            const baselineMax = parseFloat(summaryRow.dataset.baselineMaxRiskScore);
            const baselineEnrollment = parseFloat(summaryRow.dataset.baselineEnrollmentCount);
            const totalStudyCount = siteStudies.length;
            const totalStudyLabel = totalStudyCount === 1 ? 'study' : 'studies';

            const matchingStudies = selectedStudies.filter(s => siteStudies.includes(s));
            const isFiltered = matchingStudies.length > 0;

            let displayAvg = baselineAvg;
            let displayMax = baselineMax;
            let displayEnrollment = baselineEnrollment;
            let avgTitle = `${isNaN(baselineAvg) ? '—' : baselineAvg.toFixed(1)} Avg SRS across all ${totalStudyCount} ${totalStudyLabel}`;
            let maxTitle = `${isNaN(baselineMax) ? '—' : baselineMax.toFixed(1)} Max SRS across all ${totalStudyCount} ${totalStudyLabel}`;
            let enrollmentTitle = `${isNaN(baselineEnrollment) ? '—' : baselineEnrollment} enrolled across all ${totalStudyCount} ${totalStudyLabel}`;

            if (isFiltered) {
                const n = matchingStudies.length;
                const selectedLabel = n === 1 ? 'study' : 'studies';
                const scores = matchingStudies
                    .map(s => srsByStudy[s])
                    .filter(v => v !== undefined && !isNaN(v));
                const enrollments = matchingStudies
                    .map(s => enrollmentByStudy[s])
                    .filter(v => v !== undefined && !isNaN(v));

                if (scores.length > 0) {
                    displayAvg = scores.reduce((a, b) => a + b, 0) / scores.length;
                    displayMax = Math.max(...scores);
                    avgTitle = `${displayAvg.toFixed(1)} for ${n} selected ${selectedLabel}. ${isNaN(baselineAvg) ? '—' : baselineAvg.toFixed(1)} for all ${totalStudyCount} ${totalStudyLabel}.`;
                    maxTitle = `${displayMax.toFixed(1)} for ${n} selected ${selectedLabel}. ${isNaN(baselineMax) ? '—' : baselineMax.toFixed(1)} for all ${totalStudyCount} ${totalStudyLabel}.`;
                }

                if (enrollments.length > 0) {
                    displayEnrollment = enrollments.reduce((a, b) => a + b, 0);
                    enrollmentTitle = `${displayEnrollment} for ${n} selected ${selectedLabel}. ${isNaN(baselineEnrollment) ? '—' : baselineEnrollment} for all ${totalStudyCount} ${totalStudyLabel}.`;
                }
            }

            // Keep sort/filter data attributes in sync with what's displayed
            summaryRow.dataset.avgRiskScore = displayAvg;
            summaryRow.dataset.maxRiskScore = displayMax;
            summaryRow.dataset.enrollmentCount = isNaN(displayEnrollment) ? 0 : displayEnrollment;

            const avgBadge = summaryRow.querySelector('.gsm-srs[data-role="avg"]');
            if (avgBadge && !isNaN(displayAvg)) {
                const colors = getRiskScoreColors(displayAvg);
                avgBadge.textContent = `${displayAvg.toFixed(1)} Avg`;
                avgBadge.title = avgTitle;
                avgBadge.style.backgroundColor = colors.bg;
                avgBadge.style.color = colors.text;
            }

            const maxBadge = summaryRow.querySelector('.gsm-srs[data-role="max"]');
            if (maxBadge && !isNaN(displayMax)) {
                const colors = getRiskScoreColors(displayMax);
                maxBadge.textContent = `${displayMax.toFixed(1)} Max`;
                maxBadge.title = maxTitle;
                maxBadge.style.backgroundColor = colors.bg;
                maxBadge.style.color = colors.text;
            }

            const enrollmentBadge = summaryRow.querySelector('.gsm-enrollmentCount');
            if (enrollmentBadge && !isNaN(displayEnrollment)) {
                enrollmentBadge.textContent = `${displayEnrollment} Enrolled`;
                enrollmentBadge.title = enrollmentTitle;
            }

            summaryRow.style.outline = isFiltered ? '2px solid #f5a623' : '';
        });
    }

    // Highlight the per-study detail rows belonging to the selected studies and
    // move them to the top of each site's expanded list (secondary sort by SRS,
    // matching the widget's default row order).
    function applyStudyRowHighlighting(selectedStudies) {
        const allTbodies = el.querySelectorAll('tbody[id^="site-tbody-"]');

        allTbodies.forEach(tbody => {
            const detailRows = Array.from(tbody.querySelectorAll('tr:not(.site-summary)'));

            detailRows.forEach(row => {
                const isSelected = selectedStudies.length > 0 && selectedStudies.includes(row.dataset.studyId);
                row.classList.toggle('study-row-selected', isSelected);
            });

            if (selectedStudies.length > 0) {
                detailRows.sort((a, b) => {
                    const aSelected = selectedStudies.includes(a.dataset.studyId) ? 1 : 0;
                    const bSelected = selectedStudies.includes(b.dataset.studyId) ? 1 : 0;
                    if (aSelected !== bSelected) return bSelected - aSelected;

                    const srsColA = a.querySelector('.group-overview--siteRiskScore');
                    const srsColB = b.querySelector('.group-overview--siteRiskScore');
                    const srsA = srsColA ? parseFloat(srsColA.textContent || 0) : 0;
                    const srsB = srsColB ? parseFloat(srsColB.textContent || 0) : 0;
                    return srsB - srsA;
                });

                detailRows.forEach(row => tbody.appendChild(row));
            }
        });
    }

    function getSelectedStudies() {
        return Array.from(studyFilter.querySelectorAll('input[type="checkbox"]:checked')).map(box => box.value);
    }

    function handleStudyFilterChange() {
        const selectedStudies = getSelectedStudies();
        studyToggle.textContent = selectedStudies.length ? `Studies: ${selectedStudies.length}` : 'Studies: All';
        updateSiteMetrics(selectedStudies);
        applyStudyRowHighlighting(selectedStudies);
        applySorting();
        applyFilters();
    }

    // Update SRS slider values
    srsMinSlider.addEventListener('input', function() {
        const minVal = parseFloat(this.value);
        const maxVal = parseFloat(srsMaxSlider.value);
        if (minVal > maxVal) {
            this.value = maxVal;
        }
        srsMinValue.textContent = this.value;
        applyFilters();
    });
    
    srsMaxSlider.addEventListener('input', function() {
        const minVal = parseFloat(srsMinSlider.value);
        const maxVal = parseFloat(this.value);
        if (maxVal < minVal) {
            this.value = minVal;
        }
        srsMaxValue.textContent = this.value;
        applyFilters();
    });
    
    studyCountFilter.addEventListener('input', applyFilters);
    studyFilter.addEventListener('change', handleStudyFilterChange);
    searchBox.addEventListener('input', applyFilters);
    sortBy.addEventListener('change', applySorting);

    // Reset button
    resetButton.addEventListener('click', function() {
        srsMinSlider.value = srsMinSlider.min;
        srsMaxSlider.value = srsMaxSlider.max;
        srsMinValue.textContent = srsMinSlider.min;
        srsMaxValue.textContent = srsMaxSlider.max;
        studyCountFilter.value = 1;
        studyFilter.querySelectorAll('input[type="checkbox"]').forEach(box => {
            box.checked = false;
        });
        studyToggle.textContent = 'Studies: All';
        searchBox.value = '';
        sortBy.value = 'srs-desc';
        updateSiteMetrics([]);
        applyStudyRowHighlighting([]);
        applySorting();
        applyFilters();
    });
    
    // Expand/Collapse All buttons
    const expandAllBtn = el.querySelector('#expand-all');
    const collapseAllBtn = el.querySelector('#collapse-all');
    
    expandAllBtn.addEventListener('click', function() {
        const allTbodies = el.querySelectorAll('tbody[id^="site-tbody-"]');
        allTbodies.forEach(tbody => {
            const summaryRow = tbody.querySelector('.site-summary');
            const indicator = summaryRow ? summaryRow.querySelector('.toggle-indicator') : null;
            const studyRows = Array.from(tbody.querySelectorAll('tr:not(.site-summary)'));
            
            studyRows.forEach(row => {
                row.style.display = '';
            });
            
            if (indicator) {
                indicator.textContent = '−';
            }
        });
    });
    
    collapseAllBtn.addEventListener('click', function() {
        const allTbodies = el.querySelectorAll('tbody[id^="site-tbody-"]');
        allTbodies.forEach(tbody => {
            const summaryRow = tbody.querySelector('.site-summary');
            const indicator = summaryRow ? summaryRow.querySelector('.toggle-indicator') : null;
            const studyRows = Array.from(tbody.querySelectorAll('tr:not(.site-summary)'));
            
            studyRows.forEach(row => {
                row.style.display = 'none';
            });
            
            if (indicator) {
                indicator.textContent = '+';
            }
        });
    });
    
    // Initialize sorting and filters
    applySorting();
    applyFilters();
}

function getRiskScoreColors(score) {
    if (score >= 75) return { bg: '#d32f2f', text: '#fff' }; // Red
    if (score >= 50) return { bg: '#f57c00', text: '#fff' }; // Orange
    if (score >= 25) return { bg: '#ffa726', text: '#000' }; // Amber
    return { bg: '#388e3c', text: '#fff' }; // Green
}

function getRiskScoreBadge(score, label = 'SRS', role = '') {
    const colors = getRiskScoreColors(score);
    const roleAttr = role ? ` data-role="${role}"` : '';
    return `<span class="gsm-srs"${roleAttr} title="${score.toFixed(1)} ${label} across all studies" style="background-color:${colors.bg};color:${colors.text};padding:4px 8px; border-radius:4px;font-weight:bold;font-size:12px;margin-left:5px;">${score.toFixed(1)} ${label}</span>`;
}

function getStudyCountBadge(count) {
    const studyLabel = count === 1 ? 'Study' : 'Studies';
    return `<span class="gsm-studyCount" style="background-color:#757575;color:#fff;padding:4px 8px;border-radius:4px;font-weight:bold;font-size:12px;margin-left:8px;">${count} ${studyLabel}</span>`;
}

function getEnrollmentBadge(count) {
    return `<span class="gsm-enrollmentCount" title="${count} enrolled across all studies" style="background-color:#757575;color:#fff;padding:4px 8px;border-radius:4px;font-weight:bold;font-size:12px;margin-left:8px;">${count} Enrolled</span>`;
}
