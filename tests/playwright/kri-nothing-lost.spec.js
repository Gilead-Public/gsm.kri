const { test, expect } = require('@playwright/test');
const { fixtureUrl } = require('./fingerprint');

// Presence-and-behaviour checks for the KRI report pages, meant to survive a
// layout change: selectors use roles, visible text and ids that stay. Controls
// that get replaced are reached through the helpers below, so only a helper
// body changes with them.
//
// Fixtures: render-kri-redesign-fixtures.R (the three example pages) and
// render-kri-fixture.R (Report_KRI.html, the only one built with delta data,
// which Flag Over Time and the flag-change list need).

// --- Controls that are replaced later: one helper each ---

// Opens the full study table.
const openStudyDetails = (page) => page.getByRole('button', { name: 'Study details' }).click();
const studyTableVisible = (page) => page.locator('#study_table_hide');

// Selects one study in the Cross-Study study filter.
const selectStudy = async (page, id) => {
  await page.locator('#study-filter-toggle').click();
  await page.locator(`#study-filter input[type=checkbox][value="${id}"]`).check();
};

// Triggers a Cross-Study download ('summary' or 'detail'); resolves to the file name.
const download = async (page, kind) => {
  await page.locator('#download-toggle').click();
  const [file] = await Promise.all([
    page.waitForEvent('download'),
    page.locator(`button[data-export="${kind}"]`).click(),
  ]);
  return file.suggestedFilename();
};

// Opens the SRS weighting explanation of the Cross-Study widget.
const openWeighting = (page) => page.locator('#weighting-toggle').click();

// Action status marks drawn in KRI cells.
const actionMarks = (page) => page.locator('svg.gsm-action-mark');

// The Site report's cell legend, by role so it survives a rename.
const actionLegend = (page) => page.locator('.Widget_GroupOverview').getByRole('list');

const actionCheckbox = (page) => page.getByRole('checkbox', { name: /actions within 90 days/i });

// --- Shared helpers ---

const pageErrors = (page) => {
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  return errors;
};

// Results headings with the size of the tab list that follows each one.
const resultSections = (page) =>
  page.evaluate(() => {
    const out = [];
    for (const el of document.querySelectorAll('#results h3, #results ul.nav-tabs')) {
      if (el.tagName === 'H3') {
        out.push({ name: el.firstChild.textContent.trim(), tabs: [] });
      } else if (out.length) {
        out[out.length - 1].tabs.push(el.querySelectorAll(':scope > li').length);
      }
    }
    return out;
  });

const metricDetails = (page) =>
  page.locator('.gt_table', { has: page.getByRole('columnheader', { name: 'Abbreviation' }) });

const overviewRows = (page) => page.locator('table.group-overview tbody tr');

const loadReport = async (page, file) => {
  const errors = pageErrors(page);
  await page.goto(fixtureUrl(file));
  // The floating table of contents is built client-side after load.
  await page.waitForSelector('#TOC li', { state: 'attached' });
  await page.waitForSelector('table.group-overview');
  return errors;
};

for (const [level, file] of [['Site', 'Example_SiteReport.html'], ['Country', 'Example_CountryReport.html']]) {
  test.describe(`${level} report keeps its features`, () => {
    let errors;
    test.beforeEach(async ({ page }) => {
      errors = await loadReport(page, file);
    });

    test('loads with zero page errors (#410)', async ({ page }) => {
      await page.waitForTimeout(1000);
      expect(errors).toEqual([]);
    });

    test('retired metric heading carries the Inactive badge (#410)', async ({ page }) => {
      const last = page.locator('#results h3').last();
      expect(await last.evaluate((el) => el.firstChild.textContent.trim())).toBe('Retired Metric');
      await expect(last.locator('.metric-inactive')).toHaveText('Inactive');
    });

    test('full study table is reachable in one click (#410)', async ({ page }) => {
      await expect(studyTableVisible(page)).toBeHidden();
      await openStudyDetails(page);
      await expect(studyTableVisible(page)).toBeVisible();
    });

    test('red and amber KRI counts are shown (#410)', async ({ page }) => {
      const text = await page.locator('body').innerText();
      expect(text).toMatch(/\d+ Red KRIs/i);
      expect(text).toMatch(/\d+ Amber KRIs/i);
    });

    test('overview table has rows and its group subset changes them (#410)', async ({ page }) => {
      const subset = page.locator('.Widget_GroupOverview select').first();
      await subset.selectOption('all');
      await expect.poll(() => overviewRows(page).count()).toBeGreaterThan(0);
      const all = await overviewRows(page).count();
      await subset.selectOption('amber');
      await expect.poll(() => overviewRows(page).count()).not.toBe(all);
      expect(await overviewRows(page).count()).toBeGreaterThan(0);
    });

    test('Select Group highlights the group in the charts (#410)', async ({ page }) => {
      const charts = '.gsm-widget.scatterPlot canvas';
      const selected = () =>
        page.locator(charts).first().evaluate((c) => c.chart.data.config.selectedGroupIDs);
      expect(await selected()).toEqual([]);
      const select = page.locator('#overall-group-select select');
      const group = await select.locator('option').nth(1).textContent();
      await select.selectOption(group);
      await expect.poll(selected).toEqual([group]);
      const all = await page.locator(charts).evaluateAll((cs) =>
        cs.map((c) => c.chart.data.config.selectedGroupIDs));
      // A metric without data for the group has nothing to highlight.
      expect(all.filter((ids) => ids.length === 1 && ids[0] === group).length).toBeGreaterThan(1);
      expect(all.every((ids) => ids.length === 0 || (ids.length === 1 && ids[0] === group))).toBe(true);
    });

    test('each metric has a Results section with chart tabs (#410)', async ({ page }) => {
      const sections = await resultSections(page);
      expect(sections.length).toBeGreaterThan(0);
      for (const { name, tabs } of sections) {
        expect(tabs.length, `${name} has a tab list`).toBeGreaterThan(0);
        expect(tabs[0], `${name} has chart tabs`).toBe(name === 'Retired Metric' ? 1 : 4);
      }
      // No SRS section: its widgets are the overview, not a Results chart.
      expect(await page.locator('#results .gsm-widget.Analysis_srs0001').count()).toBe(0);
    });

    test('Metric Details has one row per metric (#410)', async ({ page }) => {
      const sections = await resultSections(page);
      const srs = await page.locator('.srs-weighting-summary').count();
      await expect(metricDetails(page)).toHaveCount(1);
      // The SRS metric is listed too, but has no Results section.
      expect(await metricDetails(page).locator('tbody tr').count()).toBe(sections.length + (srs ? 1 : 0));
    });
  });
}

test.describe('Site report only', () => {
  test.beforeEach(async ({ page }) => {
    await loadReport(page, 'Example_SiteReport.html');
  });

  test('SRS weighting summary is present (#410)', async ({ page }) => {
    await expect(page.locator('.srs-weighting-summary')).toHaveCount(1);
  });

  test('Adjusted Risk Score opens and closes its detail row (#410)', async ({ page }) => {
    const overview = page.locator('.Widget_GroupOverview');
    await expect(overview.locator('th', { hasText: 'Adjusted Risk Score' })).toHaveCount(1);
    const scores = overview.locator('td.group-overview--comparisonRiskScore');
    const detail = overview.locator('tr.group-overview--comparison-detail');
    await expect(detail).toHaveCount(0);
    const click = (i) => scores.nth(i).click();
    await click(0);
    await expect(detail).toHaveCount(1);
    await click(0);
    await expect(detail).toHaveCount(0);
  });

  test('action checkbox and legend control the highlights (#410)', async ({ page }) => {
    await expect(actionLegend(page)).toBeVisible();
    await expect(actionCheckbox(page)).toBeChecked();
    expect(await actionMarks(page).count()).toBeGreaterThan(0);
    await actionCheckbox(page).uncheck();
    await expect(actionMarks(page)).toHaveCount(0);
  });
});

test.describe('Country report only', () => {
  test('has no action checkbox (#410)', async ({ page }) => {
    await loadReport(page, 'Example_CountryReport.html');
    await expect(page.getByRole('checkbox', { name: /actions within/i })).toHaveCount(0);
  });
});

// The example data has several snapshots but empty previous-snapshot columns.
for (const file of ['Example_SiteReport.html', 'Example_CountryReport.html']) {
  test(`${file} keeps the Flags over Time tab across snapshots (#410)`, async ({ page }) => {
    await page.goto(fixtureUrl(file));
    await page.waitForSelector('table.group-overview');
    await expect(page.locator('.gsm-overview-table .nav-tabs')).toBeVisible();
    await page.getByRole('tab', { name: /Flags over Time/i }).click();
    await expect(page.locator('.gsm-widget.flagOverTime')).toBeVisible();
  });
}

test.describe('Report with delta data keeps its flag-change features', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto(fixtureUrl('Report_KRI.html'));
    await page.waitForSelector('table.group-overview');
  });

  test('Flag Over Time tab is present (#410)', async ({ page }) => {
    await expect(page.getByRole('tab', { name: /Flags over Time/i })).toHaveCount(1);
    await expect(page.locator('.gsm-widget.flagOverTime')).toHaveCount(1);
  });

  test('flag-change list expands its details (#410)', async ({ page }) => {
    expect(await page.locator('.flag-change-item').count()).toBeGreaterThan(0);
    const details = page.locator('.flag-change-details');
    await expect(details.first()).toBeHidden();
    await page.locator('.change-expand-all').click();
    await expect(details.first()).toBeVisible();
  });
});

test.describe('Cross-Study report keeps its features', () => {
  const sites = (page) => page.locator('tbody[id^="site-tbody-"]:visible');
  const firstSites = (page, n) =>
    page.locator('tbody[id^="site-tbody-"] tr.site-summary').evaluateAll(
      (rows, k) => rows.slice(0, k).map((r) => r.textContent.replace(/\s+/g, ' ').trim()), n);

  test.beforeEach(async ({ page }) => {
    await page.goto(fixtureUrl('Example_CrossStudySRS.html'));
    await page.waitForSelector('.site-summary');
  });

  test('loads with zero page errors (#410)', async ({ page }) => {
    const errors = pageErrors(page);
    await page.reload();
    await page.waitForSelector('.site-summary');
    expect(errors).toEqual([]);
  });

  test('site search reduces the visible sites (#410)', async ({ page }) => {
    const all = await sites(page).count();
    const id = await page.locator('tbody[id^="site-tbody-"] tr.site-summary').first()
      .evaluate((r) => r.textContent.match(/SITE\d+/)[0]);
    await page.locator('#site-search').fill(id);
    await expect.poll(() => sites(page).count()).toBeLessThan(all);
    expect(await sites(page).count()).toBeGreaterThan(0);
  });

  test('selecting a study filters and highlights its rows (#410)', async ({ page }) => {
    const before = await page.locator('#filter-info').innerText();
    await selectStudy(page, 'STUDY001');
    await expect(page.locator('#filter-info')).not.toHaveText(before);
    await expect(page.locator('#filter-info')).toContainText('STUDY001');
    expect(await page.locator('tr.study-row-selected').count()).toBeGreaterThan(0);
  });

  test('SRS range, minimum studies and sort change the sites; reset restores them (#410)', async ({ page }) => {
    const all = await sites(page).count();
    const order = await firstSites(page, 3);

    await page.locator('#srs-min-slider').evaluate((el) => {
      el.value = String(Number(el.min) + (Number(el.max) - Number(el.min)) * 0.8);
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    });
    await expect.poll(() => sites(page).count()).toBeLessThan(all);
    await page.locator('#reset-filters').click();
    await expect.poll(() => sites(page).count()).toBe(all);

    await page.locator('#srs-max-slider').evaluate((el) => {
      el.value = String(Number(el.min) + (Number(el.max) - Number(el.min)) * 0.2);
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    });
    await expect.poll(() => sites(page).count()).toBeLessThan(all);
    await page.locator('#reset-filters').click();
    await expect.poll(() => sites(page).count()).toBe(all);

    await page.locator('#study-count-filter').fill('2');
    await expect.poll(() => sites(page).count()).toBeLessThan(all);
    await page.locator('#reset-filters').click();
    await expect.poll(() => sites(page).count()).toBe(all);

    await page.locator('#sort-by').selectOption('site-asc');
    await expect.poll(() => firstSites(page, 3)).not.toEqual(order);
    await page.locator('#reset-filters').click();
    await expect.poll(() => firstSites(page, 3)).toEqual(order);
  });

  test('filter info shows a site count (#410)', async ({ page }) => {
    await expect(page.locator('#filter-info')).toHaveText(/\d+ sites?/);
  });

  test('expand all shows study rows and collapse all hides them (#410)', async ({ page }) => {
    const studyRows = page.locator('tbody[id^="site-tbody-"] tr:not(.site-summary):visible');
    // Study rows start expanded.
    expect(await studyRows.count()).toBeGreaterThan(0);
    await page.locator('#collapse-all').click();
    await expect(studyRows).toHaveCount(0);
    await page.locator('#expand-all').click();
    expect(await studyRows.count()).toBeGreaterThan(0);
  });

  test('both downloads produce xlsx files (#410)', async ({ page }) => {
    expect(await download(page, 'summary')).toMatch(/\.xlsx$/);
    expect(await download(page, 'detail')).toMatch(/\.xlsx$/);
  });

  test('action checkbox toggles highlights whose tooltip names the latest action (#410)', async ({ page }) => {
    await expect(actionCheckbox(page)).toBeChecked();
    const marks = actionMarks(page);
    expect(await marks.count()).toBeGreaterThan(0);
    const recent = page.locator('td:has(svg.gsm-action-mark:not([data-action-state="unaddressed"]))');
    expect(await recent.first().getAttribute('title')).toContain('Latest action:');
    await actionCheckbox(page).uncheck();
    await expect(marks).toHaveCount(0);
    await actionCheckbox(page).check();
    expect(await marks.count()).toBeGreaterThan(0);
  });

  test('SRS weighting content can be opened (#410)', async ({ page }) => {
    await expect(page.locator('.srs-weighting-summary')).toBeHidden();
    await openWeighting(page);
    await expect(page.locator('.srs-weighting-summary')).toBeVisible();
    await expect(page.getByText('How SRS Weighting Works').first()).toBeVisible();
  });
});
