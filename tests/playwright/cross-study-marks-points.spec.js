const { test, expect } = require('@playwright/test');
const fs = require('fs');
const path = require('path');
const { actionsSwitch, pointsSwitch, pick, isPicked, showMarksAndShading } = require('./switches');

const fixture = path.resolve(__dirname, 'fixture', 'CrossStudyMarks');
const cells = fs.readFileSync(`${fixture}.csv`, 'utf8').trim().split(/\r?\n/).slice(1)
  .map((line) => line.split(',').map((value) => value.replace(/^"|"$/g, '')))
  .map(([study, site, metric, expected, weight, effective]) => ({ study, site, metric, expected, weight, effective }));

// The metric cell of one study row inside a site, or null while it is not drawn.
const cellState = (page, { study, site, metric }) => page.evaluate(([studyId, siteId, metricId]) => {
  const summary = [...document.querySelectorAll('tr.site-summary')]
    .find((row) => row.dataset.siteId === siteId);
  const body = summary && summary.closest('tbody');
  const row = body && [...body.querySelectorAll('tr[data-study-id]')]
    .find((candidate) => candidate.dataset.studyId === studyId);
  const cell = row && [...row.querySelectorAll('td.group-overview--metric')]
    .find((candidate) => candidate.__data__.MetricID === metricId);
  const mark = cell && cell.querySelector('svg.gsm-action-mark');
  return cell && { state: mark ? mark.dataset.actionState : null, flag: cell.__data__.Flag };
}, [study, site, metric]);

const markCount = (page) => page.locator('svg.gsm-action-mark').count();

test.describe('Cross-Study action marks', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto(`file://${fixture}.html`);
    await page.waitForSelector('.site-summary', { timeout: 20000 });
    await page.locator('#expand-all').click();
    await showMarksAndShading(page);
  });

  test('each action cell carries the mark for its state (#406)', async ({ page }) => {
    expect(new Set(cells.map((c) => c.site)).size).toBeLessThan(cells.length);
    for (const cell of cells) {
      expect((await cellState(page, cell)).state, `${cell.study} ${cell.site} ${cell.metric}`).toBe(cell.expected);
    }
  });

  test('flagged cells without action detail are unaddressed and unflagged ones have no mark (#406)', async ({ page }) => {
    const listed = new Set(cells.map((c) => `${c.study}|${c.site}|${c.metric}`));
    const result = await page.evaluate(() => [...document.querySelectorAll('td.group-overview--metric')]
      .filter((cell) => cell.closest('tr[data-study-id]'))
      .map((cell) => ({
        key: `${cell.closest('tr').dataset.studyId}|${cell.__data__.GroupID.split(' ').slice(1).join(' ')}|${cell.__data__.MetricID}`,
        flag: Number(cell.__data__.Flag),
        state: cell.querySelector('svg.gsm-action-mark')?.dataset.actionState ?? null,
      })));
    const unlisted = result.filter((cell) => !listed.has(cell.key));
    const flagged = unlisted.filter((cell) => Number.isFinite(cell.flag) && cell.flag !== 0);
    const unflagged = unlisted.filter((cell) => !(Number.isFinite(cell.flag) && cell.flag !== 0));
    expect(flagged.length).toBeGreaterThan(0);
    expect(flagged.every((cell) => cell.state === 'unaddressed')).toBe(true);
    expect(unflagged.length).toBeGreaterThan(0);
    expect(unflagged.every((cell) => cell.state === null)).toBe(true);
  });

  test('the legend names the four states and no box highlight remains (#406)', async ({ page }) => {
    await expect(page.locator('.group-overview--recent-action')).toHaveCount(0);
    const legend = page.getByRole('list', { name: 'KRI cell legend' });
    expect(await legend.getByRole('listitem').allTextContents())
      .toEqual(['Closed action', 'Open action', 'No action needed', 'Not addressed in 90 days',
        'Points added to Adjusted Risk Score 1  32+']);
    await expect(isPicked(actionsSwitch(page.locator('.cross-study-controls')), 'On'))
      .toHaveAttribute('aria-pressed', 'true');
  });

  test('turning actions Off removes every mark (#406)', async ({ page }) => {
    expect(await markCount(page)).toBeGreaterThan(0);
    await pick(actionsSwitch(page), 'Off');
    expect(await markCount(page)).toBe(0);
    await pick(actionsSwitch(page), 'On');
    expect(await markCount(page)).toBeGreaterThan(0);
  });

  test('marks persist after sorting, selecting a study and collapse/expand (#406)', async ({ page }) => {
    const before = await markCount(page);
    await page.locator('#sort-by').selectOption('site-asc');
    expect(await markCount(page)).toBe(before);

    await page.locator('#study-filter-toggle').click();
    await page.locator('#study-filter input[type="checkbox"]').first().click();
    await page.locator('#study-filter-toggle').click();
    expect(await markCount(page)).toBeGreaterThan(0);
    await page.locator('#reset-filters').click();
    await page.locator('#expand-all').click();

    await page.locator('#collapse-all').click();
    await page.locator('#expand-all').click();
    expect(await markCount(page)).toBe(before);
    for (const cell of cells) {
      expect((await cellState(page, cell)).state).toBe(cell.expected);
    }
  });

  test('the detail XLSX keeps "No Action" as the state name (#406)', async ({ page }) => {
    await page.locator('#download-toggle').click();
    const pending = page.waitForEvent('download');
    await page.getByRole('button', { name: 'Download site/study detail (XLSX)' }).click();
    const bytes = fs.readFileSync(await (await pending).path());
    const text = bytes.toString('utf8');
    const sheet = text.slice(text.indexOf('<sheetData>'), text.indexOf('</sheetData>'));
    expect(sheet).toContain('No Action');
    expect(sheet).not.toContain('No action needed');
  });
});

// Same lookup as cellState, returning the points the cell shows.
const pointsOf = (page, { study, site, metric }) => page.evaluate(([studyId, siteId, metricId]) => {
  const summary = [...document.querySelectorAll('tr.site-summary')]
    .find((row) => row.dataset.siteId === siteId);
  const row = [...summary.closest('tbody').querySelectorAll('tr[data-study-id]')]
    .find((candidate) => candidate.dataset.studyId === studyId);
  const cell = [...row.querySelectorAll('td.group-overview--metric')]
    .find((candidate) => candidate.__data__.MetricID === metricId);
  const number = cell.querySelector(':scope > span.gsm-points-number');
  return {
    shade: cell.classList.contains('gsm-points') ? cell.style.getPropertyValue('--gsm-points-color') : null,
    number: number ? number.textContent : null,
    title: cell.title,
  };
}, [study, site, metric]);

// Header rows must not change with the points feature.
const SUMMARY_HEADER = ['Site', 'Studies', 'Enrolled', 'Avg SRS', 'Max SRS'];
const DETAIL_HEADER = ['Site', 'Investigator', 'Study', 'Snapshot Date', 'Enrolled', 'Red Flags',
  'Amber Flags', 'Risk Score', 'Adjusted Risk Score', 'KRI', 'KRI Name', 'Metric ID', 'Flag', 'Score',
  'Numerator', 'Denominator', 'Metric', 'Action State', 'Last Addressed', 'Days Ago', 'Action Within 90 Days'];

const sheetRows = async (page, name) => {
  await page.locator('#download-toggle').click();
  const pending = page.waitForEvent('download');
  await page.getByRole('button', { name }).click();
  const text = fs.readFileSync(await (await pending).path()).toString('utf8');
  const sheet = text.slice(text.indexOf('<sheetData>'), text.indexOf('</sheetData>'));
  return [...sheet.matchAll(/<row r="\d+">(.*?)<\/row>/g)].map(([, row]) =>
    [...row.matchAll(/<c r="([A-Z]+)\d+"[^>]*>(.*?)<\/c>/g)].map(([, column, body]) => ({
      column,
      value: (body.match(/<t[^>]*>(.*?)<\/t>/) || body.match(/<v>(.*?)<\/v>/) || [, ''])[1],
    })));
};
const headerRow = async (page, name) => (await sheetRows(page, name))[0].map((cell) => cell.value);

test.describe('Cross-Study score points', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto(`file://${fixture}.html`);
    await page.waitForSelector('.site-summary', { timeout: 20000 });
    await page.locator('#expand-all').click();
    await showMarksAndShading(page);
  });

  test('flagged cells are shaded by points and the excluded one is not (#409)', async ({ page }) => {
    expect((await pointsOf(page, cells[0])).shade).toBe('rgb(198, 205, 215)');
    expect((await pointsOf(page, cells[2])).shade).toBeNull();
  });

  test('the same site shows each study its own total (#409)', async ({ page }) => {
    expect((await pointsOf(page, cells[0])).title).toMatch(/Adds 8 of 218 points$/);
    expect((await pointsOf(page, cells[1])).title).toMatch(/Adds 2 of 100 points$/);
  });

  test('the excluded cell says what it would have added (#409)', async ({ page }) => {
    expect((await pointsOf(page, cells[2])).title)
      .toMatch(/Excluded from Adjusted Risk Score \(would add 16 of (218|100) points\)$/);
  });

  test('Numbers mode and points Off survive redraws (#409)', async ({ page }) => {
    await pick(pointsSwitch(page), 'Numbers');
    expect((await pointsOf(page, cells[0])).number).toBe('8');
    await page.locator('#sort-by').selectOption('site-asc');
    expect((await pointsOf(page, cells[0])).number).toBe('8');
    await page.locator('#study-filter-toggle').click();
    await page.locator('#study-filter input[type="checkbox"]').first().click();
    await page.locator('#study-filter-toggle').click();
    await page.locator('#reset-filters').click();
    await page.locator('#expand-all').click();
    expect((await pointsOf(page, cells[0])).number).toBe('8');

    await pick(pointsSwitch(page), 'Off');
    await page.locator('#sort-by').selectOption('site-desc');
    await page.locator('#reset-filters').click();
    await page.locator('#expand-all').click();
    await expect(isPicked(pointsSwitch(page), 'Off')).toHaveAttribute('aria-pressed', 'true');
    const off = await pointsOf(page, cells[0]);
    expect(off.number).toBeNull();
    expect(off.shade).toBeNull();
  });

  test('XLSX headers are unchanged (#409)', async ({ page }) => {
    expect(await headerRow(page, 'Download site summary (XLSX)')).toEqual(SUMMARY_HEADER);
    expect(await headerRow(page, 'Download site/study detail (XLSX)')).toEqual(DETAIL_HEADER);
  });
});

test.describe('Cross-Study points without action dates', () => {
  const pointsOnly = path.resolve(__dirname, 'fixture', 'CrossStudyPointsOnly.html');

  test('points show and action marks and controls do not (#409)', async ({ page }) => {
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.goto(`file://${pointsOnly}`);
    await page.waitForSelector('.site-summary', { timeout: 20000 });
    await page.locator('#expand-all').click();

    expect(errors).toEqual([]);
    await expect(page.locator('.cross-study-controls').getByRole('group')).toHaveCount(1);
    await expect(actionsSwitch(page)).toHaveCount(0);
    await showMarksAndShading(page);
    await expect(isPicked(pointsSwitch(page), 'Shading')).toHaveAttribute('aria-pressed', 'true');
    const first = await pointsOf(page, cells[0]);
    expect(first.shade).toBe('rgb(198, 205, 215)');
    expect(first.title).toMatch(/Adds 8 of 218 points$/);
    await expect(page.locator('svg.gsm-action-mark')).toHaveCount(0);
    expect(await page.getByRole('list', { name: 'KRI cell legend' }).getByRole('listitem').allTextContents())
      .toHaveLength(1);
    await expect(page.getByRole('list', { name: 'KRI cell legend' })).toContainText('Points added to Adjusted Risk Score');
  });

  test('the detail XLSX keeps its header and leaves the action columns empty (#409)', async ({ page }) => {
    await page.goto(`file://${pointsOnly}`);
    await page.waitForSelector('.site-summary', { timeout: 20000 });
    const rows = await sheetRows(page, 'Download site/study detail (XLSX)');
    expect(rows[0].map((cell) => cell.value)).toEqual(DETAIL_HEADER);
    const actionColumns = new Set(rows[0].slice(-4).map((cell) => cell.column));
    const filled = rows.slice(1).flat().filter((cell) => actionColumns.has(cell.column) && cell.value !== '');
    expect(filled).toEqual([]);
  });
});

test.describe('Cross-Study as loaded', () => {
  test('opens with actions and points off, and Both reaches the study rows (#416)', async ({ page }) => {
    await page.goto(`file://${fixture}.html`);
    await page.waitForSelector('.site-summary', { timeout: 20000 });
    await page.locator('#expand-all').click();
    await expect(page.getByRole('checkbox', { name: /actions|points/i })).toHaveCount(0);
    await expect(isPicked(actionsSwitch(page), 'Off')).toHaveAttribute('aria-pressed', 'true');
    await expect(isPicked(pointsSwitch(page), 'Off')).toHaveAttribute('aria-pressed', 'true');
    await expect(page.locator('svg.gsm-action-mark')).toHaveCount(0);
    await expect(page.locator('td.gsm-points')).toHaveCount(0);
    await pick(pointsSwitch(page), 'Both');
    // CrossStudyMarks.csv lists every cell with score detail; cells with points added are shaded and numbered.
    const expected = cells.filter((c) => Number(c.effective) > 0).length;
    expect(expected).toBeGreaterThan(0);
    await expect(page.locator('td.gsm-points')).toHaveCount(expected);
    await expect(page.locator('td.gsm-points > span.gsm-points-number')).toHaveCount(expected);
    expect((await pointsOf(page, cells[0])).number).toBe('8');
  });
});
