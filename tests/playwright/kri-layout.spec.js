const { test, expect } = require('@playwright/test');
const { fixtureUrl } = require('./fingerprint');

// Layout of the Site and Country KRI reports: header card, sticky highlight
// strip, contents list and the overview table's frame.
// Fixtures: render-kri-redesign-fixtures.R (example pages and the
// single-snapshot report) and render-kri-fixture.R (standalone Report_KRI.html).

test.use({ viewport: { width: 1440, height: 900 } });

const load = async (page, file) => {
  await page.goto(fixtureUrl(file));
  await page.waitForSelector('#TOC li', { state: 'attached' });
  await page.waitForSelector('table.group-overview');
};

const frame = (page) => page.locator('.group-overview--scroll');
const strip = (page) => page.locator('#overall-group-select');
const fits = (page) => frame(page).evaluate((el) => el.scrollWidth <= el.clientWidth);

// The Site report has a controls row and a legend above its table, so its
// header may start a little lower than the Country report's.
const PAGES = [
  ['Site', 'Example_SiteReport.html', 360],
  ['Country', 'Example_CountryReport.html', 350],
];

for (const [level, file, maxTop] of PAGES) {
  test.describe(`${level} report layout`, () => {
    test.beforeEach(async ({ page }) => {
      await load(page, file);
    });

    test(`overview table header starts within the first ${maxTop} px (#410)`, async ({ page }) => {
      const box = await page.locator('table.group-overview thead').boundingBox();
      expect(box.y).toBeLessThan(maxTop);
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
          !el.querySelector('div') && el.textContent.includes('overview table below'));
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

test.describe('Cross-Study report layout', () => {
  const stripOf = (page) => page.locator('.rm-filter-strip');
  const lastBody = (page) => page.locator('tbody[id^="site-tbody-"]').last();

  test.beforeEach(async ({ page }) => {
    await page.goto(fixtureUrl('Example_CrossStudySRS.html'));
    await page.waitForSelector('.site-summary', { timeout: 20000 });
  });

  test('table header starts within the first 300 px and the table fits its frame (#410)', async ({ page }) => {
    const box = await page.locator('#unified-thead').boundingBox();
    expect(box.y).toBeLessThan(300);
    const fitsFrame = await page.locator('.cross-study-frame').evaluate((el) => el.scrollWidth <= el.clientWidth);
    expect(fitsFrame).toBe(true);
  });

  test('header card replaces the heading and carries the context pills (#410)', async ({ page }) => {
    const headings = await page.locator('h1, h2, h3').allInnerTexts();
    expect(headings.map((h) => h.trim())).not.toContain('Cross-Study Site Risk Score Summary');
    const card = page.locator('.rm-header');
    await expect(card.locator('h1')).toHaveText('Cross-Study KRI Report');
    await expect(card.locator('.rm-pill', { hasText: /Studies\s*10/ })).toHaveCount(1);
    await expect(card.locator('.rm-pill', { hasText: /Sites\s*\d+/ })).toHaveCount(1);
    await expect(card.locator('.rm-pill', { hasText: /Snapshot\s*2025-06-01/ })).toHaveCount(1);
    await expect(card.locator('.rm-pill', { hasText: /Action window\s*90 days/ })).toHaveCount(1);
  });

  test('filter strip stays in view while scrolling (#410)', async ({ page }) => {
    await lastBody(page).evaluate((el) => el.scrollIntoView());
    await expect.poll(() => stripOf(page).evaluate((el) => el.getBoundingClientRect().top)).toBe(0);
  });

  test('widget grows with the table and example code follows it (#410)', async ({ page }) => {
    const height = await page.locator('.cross-study-widget')
      .evaluate((el) => parseFloat(getComputedStyle(el).height));
    expect(height).toBeGreaterThan(500);
    const tableBottom = await page.locator('.cross-study-frame').evaluate((el) => el.getBoundingClientRect().bottom);
    const codeTop = await page.locator('h2', { hasText: 'Example code' }).evaluate((el) => el.getBoundingClientRect().top);
    expect(codeTop).toBeGreaterThan(tableBottom);
  });

  test('no tab list, weighting opens from a button and its examples calculate (#410)', async ({ page }) => {
    await expect(page.locator('.html-widget [role="tablist"]')).toHaveCount(0);
    await expect(page.locator('.srs-weighting-summary')).toBeHidden();
    await page.locator('#weighting-toggle').click();
    const summary = page.locator('.srs-weighting-summary');
    await expect(summary).toBeVisible();
    await summary.locator('.srs-weighting-calculator-toggle').click();
    const total = summary.locator('.srs-weighting-total-score');
    await expect(total).toBeVisible();
    await expect(total).toHaveText('0.0');
    await summary.locator('.srs-weighting-flag-select').first().selectOption({ index: 1 });
    await expect(total).not.toHaveText('0.0');
  });

  test('download menu lists exactly the two exports (#410)', async ({ page }) => {
    await expect(page.locator('button[data-export]').first()).toBeHidden();
    await page.locator('#download-toggle').click();
    await expect(page.locator('button[data-export]')).toHaveCount(2);
    await expect(page.locator('button[data-export]').first()).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(page.locator('button[data-export]').first()).toBeHidden();
  });

  test('studies menu selects by checkbox, shows a count and resets (#410)', async ({ page }) => {
    const toggle = page.locator('#study-filter-toggle');
    await expect(toggle).toHaveText(/Studies: All/);
    await toggle.click();
    await page.locator('#study-filter input[type=checkbox][value="STUDY001"]').check();
    await expect(toggle).toHaveText(/Studies: 1/);
    await page.locator('#reset-filters').click();
    await expect(toggle).toHaveText(/Studies: All/);
  });

  test('summary rows use a rule and a bold label instead of a grey band (#410)', async ({ page }) => {
    const style = await page.locator('tr.site-summary').nth(1).evaluate((el) => ({
      bg: getComputedStyle(el).backgroundColor,
      top: getComputedStyle(el.firstElementChild).borderTopWidth,
    }));
    expect(style.bg).not.toBe('rgb(187, 187, 187)');
    expect(style.top).toBe('1px');
  });
});

test('a lone overview tab shows no tab bar (#410)', async ({ page }) => {
  await load(page, 'Report_KRI_SingleSnapshot.html');
  await expect(page.locator('.gsm-overview-table .nav-tabs [role=tab]')).toHaveCount(1);
  await expect(page.locator('.gsm-overview-table .nav-tabs')).toBeHidden();
});

test('the overview tab bar stays when delta data adds a second tab (#410)', async ({ page }) => {
  await load(page, 'Report_KRI.html');
  await expect(page.locator('.gsm-overview-table .nav-tabs')).toBeVisible();
  await page.getByRole('tab', { name: /Flags over Time/i }).click();
  await expect(page.locator('.gsm-widget.flagOverTime')).toBeVisible();
});

// The red and amber counts stay in the DOM (gsm.viz sorts and the subset
// filter reads them) but are not shown.
for (const [name, file] of [['Site', 'Example_SiteReport.html'], ['Country', 'Example_CountryReport.html'],
  ['Cross-Study', 'Example_CrossStudySRS.html']]) {
  test(`${name} overview hides the red and amber count columns (#416)`, async ({ page }) => {
    await page.goto(fixtureUrl(file));
    await page.waitForSelector('table.group-overview tbody tr td', { timeout: 20000 });
    const out = await page.evaluate(() => {
      const visible = (cell) => getComputedStyle(cell).display !== 'none';
      const counts = [...document.querySelectorAll(
        'table.group-overview .group-overview--nRedFlags, table.group-overview .group-overview--nAmberFlags')];
      const head = [...document.querySelector('table.group-overview thead tr:last-child').children].filter(visible);
      const rows = [...document.querySelectorAll('table.group-overview tbody tr')]
        .filter((row) => !row.querySelector('td[colspan]'));
      return {
        counts: counts.length, shown: counts.filter(visible).length,
        headers: head.map((th) => th.textContent.trim()),
        aligned: rows.every((row) => [...row.children].filter(visible).length === head.length),
        rows: rows.length
      };
    });
    expect(out.counts).toBeGreaterThan(0);
    expect(out.shown).toBe(0);
    expect(out.headers).not.toContain('Red Flags');
    expect(out.headers).not.toContain('Amber Flags');
    expect(out.rows).toBeGreaterThan(0);
    expect(out.aligned).toBe(true);
  });
}

test('Cross-Study site rows sit on a tinted band above indented study rows (#416)', async ({ page }) => {
  await page.goto(fixtureUrl('Example_CrossStudySRS.html'));
  await page.waitForSelector('.site-summary', { timeout: 20000 });
  await page.locator('#expand-all').click();
  const style = () => page.evaluate(() => {
    const read = (el) => {
      const s = getComputedStyle(el);
      return { background: s.backgroundColor, color: s.color, size: s.fontSize, weight: s.fontWeight,
        ruleWidth: parseFloat(s.borderTopWidth), ruleColor: s.borderTopColor, indent: s.paddingLeft };
    };
    const bodies = [...document.querySelectorAll('tbody[id^="site-tbody-"]')]
      .filter((body) => body.style.display !== 'none');
    return {
      first: read(bodies[0].querySelector('tr.site-summary > td')),
      second: read(bodies[1].querySelector('tr.site-summary > td')),
      label: read(bodies[0].querySelector('tr[data-study-id] > td.group-overview--GroupLabel')),
      selected: [...document.querySelectorAll('tr.study-row-selected > td:first-child')].map(read)
    };
  });
  const out = await style();
  expect(out.second).toMatchObject({ background: 'rgb(233, 238, 245)', color: 'rgb(27, 45, 74)',
    size: '14.5px', weight: '700', ruleColor: 'rgb(140, 149, 159)' });
  expect(out.second.ruleWidth).toBeGreaterThan(0);
  expect(out.first.background).toBe('rgb(233, 238, 245)');
  expect(out.first.ruleWidth).toBe(0);
  expect(out.label).toMatchObject({ color: 'rgb(87, 96, 106)', indent: '36px' });

  // A selected study keeps its highlight over the new study-label style.
  await page.locator('#study-filter-toggle').click();
  await page.locator('#study-filter input[type="checkbox"]').first().click();
  await page.locator('#study-filter-toggle').click();
  const selected = (await style()).selected;
  expect(selected.length).toBeGreaterThan(0);
  selected.forEach((cell) => expect(cell.background).toBe('rgb(255, 243, 205)'));
});

test('the Cross-Study study-label style stays inside its own table (#416)', async ({ page }) => {
  await page.goto(fixtureUrl('Example_CrossStudySRS.html'));
  await page.waitForSelector('.site-summary', { timeout: 20000 });
  // A group overview table from another widget on the same page.
  const other = await page.evaluate(() => {
    const table = document.createElement('table');
    table.className = 'group-overview';
    table.innerHTML = '<tbody><tr><td class="group-overview--GroupLabel">0X1 (Doe)</td></tr></tbody>';
    document.body.appendChild(table);
    return getComputedStyle(table.querySelector('td')).paddingLeft;
  });
  expect(other).not.toBe('36px');
});

test('Site subset filter still filters by the hidden amber count (#416)', async ({ page }) => {
  await load(page, 'Example_SiteReport.html');
  const rows = page.locator('.Widget_GroupOverview table.group-overview tbody tr');
  const select = page.locator('.Widget_GroupOverview .group-overview--action-controls select, .Widget_GroupOverview select').first();
  await select.selectOption('all');
  const all = await rows.count();
  await select.selectOption('amber');
  await expect.poll(() => rows.count()).toBeLessThan(all);
  expect(await rows.count()).toBeGreaterThan(0);
});

// Flags over Time: one heading row per site or country, its risk signals folded underneath.
for (const [level, file] of PAGES) {
  test.describe(`${level} Flags over Time groups`, () => {
    const widget = (page) => page.locator('.Widget_FlagOverTime');
    const headings = (page) => widget(page).locator('tr.gt_group_heading_row');
    const signals = (page) => widget(page).locator('tbody tr:not(.gt_group_heading_row)');
    const shown = (page) => signals(page).filter({ visible: true });

    test.beforeEach(async ({ page }) => {
      await load(page, file);
      await page.getByRole('tab', { name: /Flags over Time/i }).click();
    });

    test('groups start collapsed and open one at a time (#410)', async ({ page }) => {
      expect(await headings(page).count()).toBeGreaterThan(0);
      await expect(shown(page)).toHaveCount(0);

      const first = headings(page).first().getByRole('button');
      await expect(first).toHaveAttribute('aria-expanded', 'false');
      await first.click();
      await expect(first).toHaveAttribute('aria-expanded', 'true');
      const open = await shown(page).count();
      expect(open).toBeGreaterThan(0);
      expect(open).toBeLessThan(await signals(page).count());

      await first.click();
      await expect(shown(page)).toHaveCount(0);
    });

    test('Expand all and Collapse all act on every group (#410)', async ({ page }) => {
      await widget(page).getByRole('button', { name: 'Expand all' }).click();
      await expect(shown(page)).toHaveCount(await signals(page).count());
      await widget(page).getByRole('button', { name: 'Collapse all' }).click();
      await expect(shown(page)).toHaveCount(0);
    });

    test('a heading counts its latest flags and marks a new flag (#410)', async ({ page }) => {
      const groups = await widget(page).evaluate((el) => {
        const out = [];
        for (const row of el.querySelectorAll('tbody tr')) {
          if (row.matches('.gt_group_heading_row')) {
            const count = (colour) => Number(row.querySelector(`.fot-count--${colour}`)?.textContent ?? 0);
            out.push({
              pills: { red: count('red'), amber: count('amber'), changed: !!row.querySelector('.fot-new') },
              rows: { red: 0, amber: 0, changed: false },
            });
            continue;
          }
          const group = out[out.length - 1].rows;
          const latest = row.querySelector('td:last-of-type > svg')?.style.fill;
          if (latest === 'rgb(255, 88, 89)') group.red++;
          if (latest === 'rgb(254, 170, 2)') group.amber++;
          if (row.querySelector('td[headers$="FlagChange"]:not(:empty)')) group.changed = true;
        }
        return out;
      });
      expect(groups.some((group) => group.pills.red + group.pills.amber > 0)).toBe(true);
      for (const group of groups) expect(group.pills).toEqual(group.rows);
    });

    test('the subset filter still applies inside opened groups (#410)', async ({ page }) => {
      await widget(page).locator('select').selectOption('red');
      await widget(page).getByRole('button', { name: 'Expand all' }).click();
      const red = 'td:last-of-type > svg[style*="fill:#FF5859"]';
      expect(await shown(page).count()).toBe(await signals(page).filter({ has: page.locator(red) }).count());
      await widget(page).getByRole('button', { name: 'Collapse all' }).click();
      await widget(page).locator('select').selectOption('all');
      await expect(shown(page)).toHaveCount(0);
    });
  });
}
