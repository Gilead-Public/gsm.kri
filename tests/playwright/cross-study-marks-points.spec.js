const { test, expect } = require('@playwright/test');
const fs = require('fs');
const path = require('path');

const fixture = path.resolve(__dirname, 'fixture', 'CrossStudyMarks');
const cells = fs.readFileSync(`${fixture}.csv`, 'utf8').trim().split(/\r?\n/).slice(1)
  .map((line) => line.split(',').map((value) => value.replace(/^"|"$/g, '')))
  .map(([study, site, metric, expected]) => ({ study, site, metric, expected }));

const checkbox = (page) => page.getByRole('checkbox', { name: 'Show actions within 90 days' });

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
      .toEqual(['Closed action', 'Open action', 'No action needed', 'Not addressed in 90 days']);
    await expect(page.locator('.cross-study-controls').getByRole('checkbox', { name: 'Show actions within 90 days' }))
      .toBeChecked();
  });

  test('unchecking the actions checkbox removes every mark (#406)', async ({ page }) => {
    expect(await markCount(page)).toBeGreaterThan(0);
    await checkbox(page).uncheck();
    expect(await markCount(page)).toBe(0);
    await checkbox(page).check();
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
