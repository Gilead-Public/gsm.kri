// Flag changes section of the KRI report: a grid of previous flag by current
// flag, three counts, and a table of the changes by signal or by group. Grid
// cells and counts filter the table. Report_FlagChange() prints the data.
(function () {
  const LEVELS = ['red', 'amber', 'green', 'none'];
  const NAME = { red: 'Red', amber: 'Amber', green: 'Green', none: 'Not reported' };
  const SAMPLE = { red: 2, amber: 1, green: 0, none: null };
  const KIND = { worse: 'Worsened', first: 'First flag', better: 'Improved' };
  // Same shade steps as the points tiles in the overview table.
  const RAMP = ['#eef1f5', '#e2e7ee', '#d3dae4', '#c4cdd9', '#b6c0ce', '#a8b3c2'];

  const esc = (v) => String(v == null ? '' : v).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const level = (flag) => (flag == null ? 'none' : ['green', 'amber', 'red'][Math.min(2, Math.abs(flag))]);
  // A flag with no previous result is a first flag, not a worsening.
  const kind = (r) => (r.fp == null ? 'first' : Math.abs(r.f) < Math.abs(r.fp) ? 'better' : 'worse');
  const fmt = (v) => (v == null ? '–' : Number.isInteger(v) ? String(v) : Math.abs(v) >= 100 ? v.toFixed(0) : Math.abs(v) >= 10 ? v.toFixed(1) : String(+v.toFixed(3)));
  const delta = (now, prev) => {
    if (now == null || prev == null) return '<span class="gfc-delta"></span>';
    const d = now - prev;
    return `<span class="gfc-delta">${d > 0 ? '+' : d < 0 ? '−' : '±'}${fmt(Math.abs(+d.toFixed(3)))}</span>`;
  };
  const shade = (n) => (n ? RAMP[Math.min(5, Math.floor(Math.log2(n)))] : '#ffffff');

  function init(el) {
    const data = JSON.parse(el.querySelector('script[type="application/json"]').textContent);
    const rows = data.rows;
    const who = data.level || 'Group';
    const state = { view: 'signal', cell: null, kind: null };
    const icon = (flag) => `<span class="gfc-flag">${data.icons[flag == null ? 'NA' : String(flag)]}</span>`;
    const count = (list, k) => list.filter((r) => kind(r) === k).length;
    const shown = () => rows.filter((r) =>
      (!state.cell || (level(r.fp) === state.cell[0] && level(r.f) === state.cell[1])) &&
      (!state.kind || kind(r) === state.kind));

    function grid() {
      const to = LEVELS.slice(0, 3);
      let html = `<table class="gfc-grid"><thead><tr><th class="gfc-corner"><span>was</span><span>now</span></th>${to.map((t) => `<th scope="col">${icon(SAMPLE[t])}${NAME[t]}</th>`).join('')}</tr></thead><tbody>`;
      for (const from of LEVELS) {
        html += `<tr><th scope="row">${icon(SAMPLE[from])}${NAME[from]}</th>`;
        for (const t of to) {
          if (from === t) { html += '<td class="gfc-same" title="Unchanged flags are not listed"></td>'; continue; }
          const n = rows.filter((r) => level(r.fp) === from && level(r.f) === t).length;
          const on = !!state.cell && state.cell[0] === from && state.cell[1] === t;
          html += `<td><button type="button" class="gfc-cell" data-from="${from}" data-to="${t}" style="background-color:${shade(n)}" aria-pressed="${on}" aria-label="${NAME[from]} to ${NAME[t]}: ${n}"${n ? '' : ' disabled'}>${n || ''}</button></td>`;
        }
        html += '</tr>';
      }
      return html + '</tbody></table>';
    }

    const kinds = () => Object.keys(KIND).map((k) =>
      `<button type="button" class="gfc-kind gfc-kind--${k}" data-kind="${k}" aria-pressed="${state.kind === k}"><b>${count(rows, k)}</b><span>${KIND[k]}</span></button>`).join('');

    function bySignal(list) {
      const order = { worse: 0, first: 1, better: 2 };
      const sorted = [...list].sort((a, b) => Math.abs(b.f) - Math.abs(a.f) || order[kind(a)] - order[kind(b)] || a.g.localeCompare(b.g));
      const num = (now, prev) => `<td class="gfc-r">${fmt(now)}${delta(now, prev)}</td>`;
      return `<table class="gfc-table"><thead><tr><th class="gfc-l">${esc(who)}</th><th class="gfc-l">KRI</th><th>Was</th><th>Now</th><th class="gfc-r">Score</th><th class="gfc-r">Rate</th><th class="gfc-r">Numerator</th><th class="gfc-r">Denominator</th></tr></thead><tbody>` +
        sorted.map((r) => `<tr class="gfc-row--${kind(r)}"><td class="gfc-l gfc-group">${esc(r.g)}</td><td class="gfc-l"><span class="gfc-abbr">${esc(r.a)}</span><span class="gfc-muted">${esc(r.m)}</span></td><td>${icon(r.fp)}</td><td>${icon(r.f)}</td>${num(r.s, r.sp)}${num(r.r, r.rp)}${num(r.n, r.np)}${num(r.d, r.dp)}</tr>`).join('') +
        '</tbody></table>';
    }

    function byGroup(list) {
      const groups = new Map();
      for (const r of list) { if (!groups.has(r.g)) groups.set(r.g, []); groups.get(r.g).push(r); }
      const sorted = [...groups].sort((a, b) => count(b[1], 'worse') - count(a[1], 'worse') || b[1].length - a[1].length || a[0].localeCompare(b[0]));
      return `<table class="gfc-table"><thead><tr><th class="gfc-l">${esc(who)}</th>${Object.values(KIND).map((k) => `<th>${k}</th>`).join('')}<th class="gfc-l">Changed KRIs, was to now</th></tr></thead><tbody>` +
        sorted.map(([g, a]) => `<tr><td class="gfc-l gfc-group">${esc(g)}</td>` +
          Object.keys(KIND).map((k) => `<td class="gfc-n${count(a, k) ? '' : ' gfc-zero'}">${count(a, k)}</td>`).join('') +
          `<td class="gfc-l gfc-chips">${[...a].sort((x, y) => Math.abs(y.f) - Math.abs(x.f)).map((r) => `<span class="gfc-chip gfc-chip--${kind(r)}" title="${esc(r.m)}: score ${fmt(r.sp)} to ${fmt(r.s)}">${esc(r.a)}${icon(r.fp)}<i></i>${icon(r.f)}</span>`).join('')}</td></tr>`).join('') +
        '</tbody></table>';
    }

    function render() {
      const list = shown();
      const dated = rows.find((r) => r.prev) || rows[0];
      const filter = state.cell ? `${NAME[state.cell[0]]} to ${NAME[state.cell[1]]}` : state.kind ? KIND[state.kind] : null;
      const pair = `${esc(who.toLowerCase())} and KRI pair${rows.length === 1 ? '' : 's'}`;
      el.querySelector('.gfc-body').innerHTML =
        `<p class="gfc-summary">${rows.length} ${pair} changed flag${dated.prev ? ` between ${esc(dated.prev)} and ${esc(dated.now)}` : ''}.</p>` +
        `<div class="gfc-top">${grid()}<div class="gfc-kinds">${kinds()}</div></div>` +
        `<div class="gfc-bar"><span class="gfc-switch" role="group" aria-label="List view"><button type="button" data-view="signal" aria-pressed="${state.view === 'signal'}">By signal</button><button type="button" data-view="group" aria-pressed="${state.view === 'group'}">By ${esc(who.toLowerCase())}</button></span>` +
        `<span class="gfc-count">${filter ? `Showing ${list.length} of ${rows.length}: ${filter} <button type="button" class="gfc-clear">Show all</button>` : `Showing all ${rows.length}`}</span></div>` +
        `<div class="gfc-frame">${state.view === 'signal' ? bySignal(list) : byGroup(list)}</div>`;
    }

    el.insertAdjacentHTML('beforeend', '<div class="gfc-body"></div>');
    el.addEventListener('click', (e) => {
      const b = e.target.closest('button');
      if (!b || !el.contains(b)) return;
      if (b.dataset.from) {
        const on = state.cell && state.cell[0] === b.dataset.from && state.cell[1] === b.dataset.to;
        state.cell = on ? null : [b.dataset.from, b.dataset.to];
        state.kind = null;
      } else if (b.dataset.kind) {
        state.kind = state.kind === b.dataset.kind ? null : b.dataset.kind;
        state.cell = null;
      } else if (b.dataset.view) {
        state.view = b.dataset.view;
      } else if (b.classList.contains('gfc-clear')) {
        state.cell = state.kind = null;
      } else {
        return;
      }
      render();
    });
    render();
  }

  const start = () => document.querySelectorAll('.gsm-flag-changes').forEach(init);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
