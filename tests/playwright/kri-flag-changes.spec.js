// Flag changes section of the KRI report (#415): the was/now grid, the three
// counts and the table of changes. Expected numbers are worked out from the
// section's own data, so the checks hold for any test data release.
//
// Fixture: Report_KRI.html (render-kri-fixture.R).
const { test, expect } = require('@playwright/test');
const { fixtureUrl } = require('./fingerprint');

const level = (flag) => (flag == null ? 'none' : ['green', 'amber', 'red'][Math.abs(flag)]);
const kind = (r) => (r.fp == null ? 'first' : Math.abs(r.f) < Math.abs(r.fp) ? 'better' : 'worse');

let errors;
let rows;
test.beforeEach(async ({ page }) => {
  errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(fixtureUrl('Report_KRI.html'));
  await page.waitForSelector('.gsm-flag-changes .gfc-table');
  rows = await page.locator('.gsm-flag-changes script[type="application/json"]')
    .evaluate((el) => JSON.parse(el.textContent).rows);
  expect(rows.length).toBeGreaterThan(0);
});
test.afterEach(() => expect(errors).toEqual([]));

const section = (page) => page.locator('.gsm-flag-changes');
const bodyRows = (page) => section(page).locator('.gfc-table tbody tr');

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
  // Unchanged flags are not listed, so the diagonal has no button.
  await expect(section(page).locator('.gfc-same')).toHaveCount(3);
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
  for (const k of ['worse', 'first', 'better']) {
    const n = rows.filter((r) => kind(r) === k).length;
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
