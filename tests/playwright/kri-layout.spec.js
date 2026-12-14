const { test, expect } = require('@playwright/test');
const { fixtureUrl } = require('./fingerprint');

// Layout of the Site and Country KRI reports: header card, sticky highlight
// strip, contents list and the overview table's frame.
// Fixtures: render-kri-redesign-fixtures.R (example pages) and
// render-kri-fixture.R (standalone Report_KRI.html).

test.use({ viewport: { width: 1440, height: 900 } });

const load = async (page, file) => {
  await page.goto(fixtureUrl(file));
  await page.waitForSelector('#TOC li', { state: 'attached' });
  await page.waitForSelector('table.group-overview');
};

const frame = (page) => page.locator('.group-overview--scroll');
const strip = (page) => page.locator('#overall-group-select');
const fits = (page) => frame(page).evaluate((el) => el.scrollWidth <= el.clientWidth);

const PAGES = [
  ['Site', 'Example_SiteReport.html'],
  ['Country', 'Example_CountryReport.html'],
];

for (const [level, file] of PAGES) {
  test.describe(`${level} report layout`, () => {
    test.beforeEach(async ({ page }) => {
      await load(page, file);
    });

    test('overview table header starts within the first 350 px (#410)', async ({ page }) => {
      const box = await page.locator('table.group-overview thead').boundingBox();
      expect(box.y).toBeLessThan(350);
    });

    test('old headings and stray output are gone (#410)', async ({ page }) => {
      const headings = await page.locator('h1, h2').allInnerTexts();
      for (const name of ['Report', 'Study Status', 'Study Overview', 'Set Up']) {
        expect(headings.map((h) => h.trim())).not.toContain(name);
      }
      const all = await page.locator('h1, h2, h3, h4, h5, h6').allInnerTexts();
      expect(all.map((h) => h.trim())).not.toContain('Summary Charts');
      const text = await page.locator('body').innerText();
      expect(text).not.toContain('Missing delta columns');
      expect(text.split('\n').map((l) => l.trim())).not.toContain('NULL');
    });

    test('header card carries the flag counts and opens the full study table (#410)', async ({ page }) => {
      const card = page.locator('.rm-header');
      await expect(card).toBeVisible();
      await expect(card).toContainText(/\d+ Red KRIs/);
      await expect(card).toContainText(/\d+ Amber KRIs/);
      const button = card.getByRole('button', { name: 'Study details' });
      await expect(page.locator('#study_table_hide')).toBeHidden();
      await button.click();
      await expect(page.locator('#study_table_hide')).toBeVisible();
      await expect(page.locator('#study_table')).toBeHidden();
      await expect(card.getByText('Show Details', { exact: true })).toBeHidden();
      await button.click();
      await expect(page.locator('#study_table_hide')).toBeHidden();
    });

    test('highlight strip stays in view and names the group level (#410)', async ({ page }) => {
      await expect(strip(page).locator('label')).toHaveText(`Highlight ${level.toLowerCase()}`);
      await page.locator('#results h3').last().evaluate((el) => el.scrollIntoView());
      await expect.poll(() => strip(page).evaluate((el) => el.getBoundingClientRect().top)).toBe(0);
    });

    test('summary sentence comes before the overview table (#410)', async ({ page }) => {
      const before = await page.evaluate(() => {
        const table = document.querySelector('table.group-overview');
        const text = [...document.querySelectorAll('div')].find((el) =>
          !el.querySelector('div') && el.textContent.includes('Study Overview Table below'));
        return Boolean(text) && Boolean(text.compareDocumentPosition(table) & Node.DOCUMENT_POSITION_FOLLOWING);
      });
      expect(before).toBe(true);
    });

    test('table fits its frame and pins the group column (#410)', async ({ page }) => {
      if (level === 'Site' && !(await fits(page))) {
        await strip(page).getByRole('button', { name: 'Hide contents' }).click();
      }
      await expect.poll(() => fits(page)).toBe(true);
      const position = await page.locator('table.group-overview tbody tr').first()
        .locator('td').first().evaluate((el) => getComputedStyle(el).position);
      expect(position).toBe('sticky');
    });

    test('contents list hides and shows, with KRI sections folded under Results (#410)', async ({ page }) => {
      const toc = page.locator('#TOC');
      const kriLink = toc.locator('li', { hasText: await page.locator('#results h3').first()
        .evaluate((el) => el.firstChild.textContent.trim()) }).first();
      await expect(kriLink).toBeHidden();
      await toc.getByRole('button', { name: 'KRI sections' }).click();
      await expect(kriLink).toBeVisible();

      await strip(page).getByRole('button', { name: 'Hide contents' }).click();
      await expect(toc).toBeHidden();
      await strip(page).getByRole('button', { name: 'Show contents' }).click();
      await expect(toc).toBeVisible();
    });

    test('example code sits collapsed at the end, page title block hidden (#410)', async ({ page }) => {
      await expect(page.locator('#header')).toBeHidden();
      const last = page.locator('h2').last();
      await expect(last).toHaveText('Example code');
      const details = page.locator('details', { has: page.locator('summary', { hasText: 'Show the code' }) });
      await expect(details).toHaveCount(1);
      expect(await details.evaluate((el) => el.open)).toBe(false);
      expect(await last.evaluate((h, d) => Boolean(h.compareDocumentPosition(d) & Node.DOCUMENT_POSITION_FOLLOWING),
        await details.elementHandle())).toBe(true);
    });
  });
}

test('Site: How to read explains the action scoring (#410)', async ({ page }) => {
  await load(page, 'Example_SiteReport.html');
  const card = page.locator('.rm-header');
  await card.getByRole('button', { name: 'How to read' }).click();
  await expect(card.locator('#kri-how')).toBeVisible();
  await expect(card.locator('#kri-how')).toContainText('snapshot-date proxies');
});

test('Site: no metric cell paints over the pinned group column (#410)', async ({ page }) => {
  await load(page, 'Example_SiteReport.html');
  await frame(page).evaluate((el) => { el.scrollLeft = el.scrollWidth; });
  const pinned = await page.evaluate(() => {
    const hit = (cell) => {
      const r = cell.getBoundingClientRect();
      const el = document.elementFromPoint(r.left + 4, r.top + r.height / 2);
      const found = el && el.closest('td, th');
      return Boolean(found) && found.parentElement.firstElementChild === found;
    };
    const table = document.querySelector('table.group-overview');
    return {
      body: hit(table.querySelector('tbody tr td')),
      header: hit(table.querySelector('thead th')),
    };
  });
  expect(pinned).toEqual({ body: true, header: true });
});

test('standalone report keeps its page title (#410)', async ({ page }) => {
  await page.goto(fixtureUrl('Report_KRI.html'));
  expect(await page.title()).toBe('Site KRI Overview');
});
