// Flag changes tab of the KRI report (#415): the was/now grid, the three
// counts and the table of changes. Expected numbers are worked out from the
// section's own data, so the checks hold for any test data release.
//
// Fixture: Report_KRI.html (render-kri-fixture.R).
const { test, expect } = require('@playwright/test');
const path = require('path');
const { fixtureUrl } = require('./fingerprint');

const SCRIPT = path.resolve(__dirname, '../../inst/report/lib/flagChanges.js');
const LEVELS = ['red', 'amber', 'green', 'none'];
const level = (flag) => (flag == null ? 'none' : ['green', 'amber', 'red'][Math.abs(flag)]);
const kind = (r) => {
  if (r.fp == null) return 'first';
  if (r.f == null || Math.abs(r.f) === Math.abs(r.fp)) return 'other';
  return Math.abs(r.f) < Math.abs(r.fp) ? 'better' : 'worse';
};

let errors;
let rows;
test.beforeEach(async ({ page }) => {
  errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(fixtureUrl('Report_KRI.html'));
  await page.locator('.gsm-overview-table').getByRole('tab', { name: /Flag changes/i }).click();
  await page.waitForSelector('.gsm-flag-changes .gfc-table');
  rows = await page.locator('.gsm-flag-changes script[type="application/json"]')
    .evaluate((el) => JSON.parse(el.textContent).rows);
  expect(rows.length).toBeGreaterThan(0);
});
test.afterEach(() => expect(errors).toEqual([]));

const section = (page) => page.locator('.gsm-flag-changes');
const bodyRows = (page) => section(page).locator('.gfc-table tbody tr');

test('sits in a tab after the overview and Flags over Time, with no heading of its own (#415)', async ({ page }) => {
  const tabs = page.locator('.gsm-overview-table .nav-tabs [role=tab]');
  await expect(tabs).toHaveCount(3);
  await expect(tabs.nth(1)).toHaveText(/Flags over Time/i);
  await expect(tabs.nth(2)).toHaveText(/Flag changes/i);
  await expect(page.locator('.gsm-overview-table .tab-pane.active .gsm-flag-changes')).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Flag changes' })).toHaveCount(0);
  await expect(page.locator('#TOC li', { hasText: 'Flag changes' })).toHaveCount(0);
});

test('the summary and the table list every changed flag (#415)', async ({ page }) => {
  await expect(section(page).locator('.gfc-summary')).toContainText(`${rows.length} site and KRI pair`);
  await expect(section(page).locator('.gfc-count')).toHaveText(`Showing all ${rows.length}`);
  await expect(bodyRows(page)).toHaveCount(rows.length);
  await expect(page.locator('.flag-change-list')).toHaveCount(0);
});

test('each grid cell shows how many flags made that move (#415)', async ({ page }) => {
  for (const cell of await section(page).locator('.gfc-cell').all()) {
    const from = await cell.getAttribute('data-from');
    const to = await cell.getAttribute('data-to');
    const n = rows.filter((r) => level(r.fp) === from && level(r.f) === to).length;
    await expect(cell).toHaveText(n ? String(n) : '');
    if (!n) await expect(cell).toBeDisabled();
  }
  // Every was/now pair has a cell; one nothing can sit in has no button.
  const moves = LEVELS.filter((l) => rows.some((r) => level(r.fp) === l && level(r.f) === l)).length;
  await expect(section(page).locator('.gfc-same')).toHaveCount(4 - moves);
  await expect(section(page).locator('.gfc-cell')).toHaveCount(12 + moves);
});

test('a grid cell filters the table and Show all clears it (#415)', async ({ page }) => {
  const cell = section(page).locator('.gfc-cell:not([disabled])').first();
  const n = Number(await cell.innerText());
  await cell.click();
  await expect(section(page).locator('.gfc-cell[aria-pressed="true"]')).toHaveCount(1);
  await expect(bodyRows(page)).toHaveCount(n);
  await expect(section(page).locator('.gfc-count')).toContainText(`Showing ${n} of ${rows.length}`);
  await section(page).locator('.gfc-clear').click();
  await expect(bodyRows(page)).toHaveCount(rows.length);
  await expect(section(page).locator('.gfc-cell[aria-pressed="true"]')).toHaveCount(0);
});

test('the three counts match the data and filter the table (#415)', async ({ page }) => {
  for (const k of ['worse', 'first', 'better', 'other']) {
    const n = rows.filter((r) => kind(r) === k).length;
    if (k === 'other' && !n) {
      await expect(section(page).locator('.gfc-kind[data-kind="other"]')).toHaveCount(0);
      continue;
    }
    const button = section(page).locator(`.gfc-kind[data-kind="${k}"]`);
    await expect(button.locator('b')).toHaveText(String(n));
    await button.click();
    await expect(bodyRows(page)).toHaveCount(n);
    await button.click();
    await expect(bodyRows(page)).toHaveCount(rows.length);
  }
});

test('By site lists one row per site and keeps the active filter (#415)', async ({ page }) => {
  const worse = rows.filter((r) => kind(r) === 'worse');
  await section(page).locator('.gfc-kind[data-kind="worse"]').click();
  await section(page).getByRole('button', { name: 'By site' }).click();
  await expect(bodyRows(page)).toHaveCount(new Set(worse.map((r) => r.g)).size);
  await expect(section(page).locator('.gfc-chip')).toHaveCount(worse.length);
  await expect(section(page).getByRole('button', { name: 'By site' })).toHaveAttribute('aria-pressed', 'true');
});

test('the table uses the overview table look (#415)', async ({ page }) => {
  const style = await section(page).evaluate((el) => {
    const c = (s) => getComputedStyle(el.querySelector(s));
    return {
      head: c('.gfc-table th').fontSize,
      headColor: c('.gfc-table th').color,
      row: el.querySelector('.gfc-table td').getBoundingClientRect().height,
      radius: c('.gfc-frame').borderRadius,
      pressed: c('.gfc-switch button[aria-pressed="true"]').backgroundColor,
    };
  });
  expect(style).toEqual({ head: '11px', headColor: 'rgb(87, 96, 106)', row: 30, radius: '8px', pressed: 'rgb(60, 88, 127)' });
});

// Moves the bundled data may not hold, run through the package's own script.
test.describe('with flags that stop being reported or switch direction', () => {
  const MOVES = [
    { g: 'A', fp: 2, f: null },
    { g: 'B', fp: 0, f: null },
    { g: 'C', fp: -2, f: 2 },
    { g: 'D', fp: 0, f: 2, sp: 1.226, s: 1.234 },
    { g: 'E', fp: null, f: 1 },
    { g: 'F', fp: 2, f: 0 },
  ];
  test.beforeEach(async ({ page }) => {
    await section(page).evaluate((el, moves) => {
      const data = JSON.parse(el.querySelector('script').textContent);
      const fresh = document.createElement('div');
      fresh.className = 'gsm-flag-changes';
      const json = document.createElement('script');
      json.type = 'application/json';
      json.textContent = JSON.stringify({ ...data, rows: moves.map((r) => ({ ...data.rows[0], ...r })) });
      fresh.append(json);
      el.replaceWith(fresh);
    }, MOVES);
    await page.addScriptTag({ path: SCRIPT });
  });
  const count = (page, k) => section(page).locator(`.gfc-kind[data-kind="${k}"] b`);
  const cell = (page, from, to) => section(page).locator(`.gfc-cell[data-from="${from}"][data-to="${to}"]`);

  test('they are counted as other changes, not as better or worse (#415)', async ({ page }) => {
    await expect(count(page, 'worse')).toHaveText('1');
    await expect(count(page, 'first')).toHaveText('1');
    await expect(count(page, 'better')).toHaveText('1');
    await expect(count(page, 'other')).toHaveText('3');
    await section(page).locator('.gfc-kind[data-kind="other"]').click();
    await expect(bodyRows(page).locator('.gfc-group')).toHaveText(['C', 'A', 'B']);
  });

  test('the grid has a cell for each of them (#415)', async ({ page }) => {
    await expect(cell(page, 'red', 'none')).toHaveText('1');
    await expect(cell(page, 'green', 'none')).toHaveText('1');
    await expect(cell(page, 'red', 'red')).toHaveText('1');
    await expect(section(page).locator('.gfc-same')).toHaveCount(3);
    await cell(page, 'red', 'none').click();
    await expect(bodyRows(page)).toHaveCount(1);
    await expect(section(page).locator('.gfc-count')).toContainText('Red to Not reported');
  });

  test('a score change smaller than the shown precision still shows (#415)', async ({ page }) => {
    const score = bodyRows(page).filter({ has: page.locator('.gfc-group', { hasText: 'D' }) }).locator('td').nth(4);
    await expect(score).toHaveText('1.23+0.01');
  });

  test('keyboard focus stays on the control that was used (#415)', async ({ page }) => {
    const focused = () => page.evaluate(() => {
      const a = document.activeElement;
      return a.dataset.kind || a.dataset.view || `${a.dataset.from}-${a.dataset.to}`;
    });
    await cell(page, 'red', 'none').focus();
    await page.keyboard.press('Enter');
    expect(await focused()).toBe('red-none');
    await section(page).locator('.gfc-kind[data-kind="worse"]').focus();
    await page.keyboard.press('Enter');
    expect(await focused()).toBe('worse');
    await section(page).locator('.gfc-clear').focus();
    await page.keyboard.press('Enter');
    expect(await focused()).toBe('signal');
  });
});
