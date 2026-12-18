// Screenshots of the three example pages at 1440 x 900: the top of the page and
// the overview table. Usage (after render-kri-redesign-fixtures.R):
//   node capture-kri-screenshots.js <label>
// Writes artifacts/<label>/{site,country,cross}-{top,table}.png.
const { chromium } = require('@playwright/test');
const fs = require('fs');
const path = require('path');
const { fixtureUrl } = require('./fingerprint');
const { showMarksAndShading } = require('./switches');

const label = process.argv[2];
if (!label) {
  console.error('usage: node capture-kri-screenshots.js <label>');
  process.exit(1);
}

const PAGES = {
  site: { file: 'Example_SiteReport.html', table: 'table.group-overview' },
  country: { file: 'Example_CountryReport.html', table: 'table.group-overview' },
  cross: { file: 'Example_CrossStudySRS.html', table: '#unified-thead' },
};

(async () => {
  const dir = path.resolve(__dirname, 'artifacts', label);
  fs.mkdirSync(dir, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
  for (const [name, { file, table }] of Object.entries(PAGES)) {
    await page.goto(fixtureUrl(file));
    await page.waitForSelector(table, { state: 'attached' });
    await page.waitForTimeout(1500); // let Chart.js canvases paint
    // The switches start Off; screenshots show the marks and shading the docs describe.
    await showMarksAndShading(page);
    await page.screenshot({ path: path.join(dir, `${name}-top.png`) });
    await page.locator(table).first().evaluate((el) => el.scrollIntoView({ block: 'start' }));
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(dir, `${name}-table.png`) });
    // thead position at the top of the page, for before/after comparison.
    await page.evaluate(() => window.scrollTo(0, 0));
    const y = await page.locator(`${table === '#unified-thead' ? table : 'table.group-overview thead'}`)
      .first().evaluate((el) => Math.round(el.getBoundingClientRect().top + window.scrollY));
    console.log(`${name}: thead top y = ${y}`);
  }
  await browser.close();
})();
