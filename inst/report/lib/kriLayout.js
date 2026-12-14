// Site and Country KRI report: header card panels, the slim contents list and
// its Hide / Show contents control in the highlight strip.
(function () {
  var byId = function (id) { return document.getElementById(id); };

  // Hides the contents column so the sections use the full width.
  function setToc(hidden) {
    var toc = byId('TOC');
    var btn = byId('rm-toc-toggle');
    if (!toc || !btn) return;
    toc.parentElement.style.display = hidden ? 'none' : '';
    document.body.classList.toggle('rm-toc-hidden', hidden);
    btn.setAttribute('aria-pressed', String(hidden));
    btn.textContent = hidden ? 'Show contents' : 'Hide contents';
    // Widgets size to their container.
    window.dispatchEvent(new Event('resize'));
  }

  document.addEventListener('click', function (e) {
    var t = e.target;
    if (!t.closest) return;
    var panelBtn = t.closest('#kri-header .rm-title [aria-controls]');
    if (panelBtn) {
      var panel = byId(panelBtn.getAttribute('aria-controls'));
      panel.hidden = !panel.hidden;
      panelBtn.setAttribute('aria-expanded', String(!panel.hidden));
    } else if (t.closest('#rm-toc-hide')) {
      setToc(true);
      // The sidebar button goes with the sidebar; the strip button restores it.
      byId('rm-toc-toggle').focus();
    } else if (t.closest('#rm-toc-toggle')) {
      setToc(!document.body.classList.contains('rm-toc-hidden'));
    }
  });

  // The KRI sections are many; they open under Results on request.
  function foldResults(toc) {
    var item = Array.prototype.find.call(toc.querySelectorAll('li.tocify-item'), function (li) {
      return li.textContent.trim() === 'Results';
    });
    var sub = item && item.nextElementSibling;
    if (!sub || !sub.classList.contains('tocify-subheader')) return;
    sub.id = 'kri-toc-results';
    sub.classList.add('kri-toc-fold');
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'kri-toc-exp';
    btn.setAttribute('aria-label', 'KRI sections');
    btn.setAttribute('aria-controls', sub.id);
    var n = sub.querySelectorAll('li').length;
    var label = function (open) {
      btn.setAttribute('aria-expanded', String(open));
      btn.title = (open ? 'Hide ' : 'Show ') + n + ' KRI sections';
      btn.innerHTML = n + (open ? ' &#9662;' : ' &#9656;');
    };
    label(false);
    // Kept from the item's click handler, which scrolls to Results.
    btn.addEventListener('click', function (e) {
      e.stopPropagation();
      label(!sub.classList.toggle('kri-toc-fold'));
    });
    item.appendChild(btn);
  }

  // Slims the floating contents list into an "On this page" list and adds its
  // toggle to the strip.
  function init() {
    var toc = byId('TOC');
    var strip = byId('overall-group-select');
    if (!toc || !toc.parentElement || byId('rm-toc-hide')) return;
    toc.classList.add('rm-toc');
    toc.parentElement.classList.add('rm-toc-col');
    var head = document.createElement('div');
    head.className = 'rm-toc-head';
    head.innerHTML = '<span>On this page</span><button id="rm-toc-hide" type="button" ' +
      'class="rm-toc-hide" aria-label="Hide contents" title="Hide contents">&laquo;</button>';
    toc.insertBefore(head, toc.firstChild);
    foldResults(toc);
    if (strip) {
      var sp = document.createElement('span');
      sp.className = 'kri-sp';
      var btn = document.createElement('button');
      btn.id = 'rm-toc-toggle';
      btn.type = 'button';
      btn.className = 'rm-ghost';
      btn.setAttribute('aria-pressed', 'false');
      btn.textContent = 'Hide contents';
      strip.append(sp, btn);
    }
  }
  // tocify fills #TOC from a ready handler that can run after this script.
  function whenToc() {
    var toc = byId('TOC');
    if (!toc) return;
    if (toc.querySelector('li')) return init();
    var observer = new MutationObserver(function () {
      if (!toc.querySelector('li')) return;
      observer.disconnect();
      init();
    });
    observer.observe(toc, { childList: true, subtree: true });
  }
  // A tab bar with one tab only repeats the section name. rmarkdown builds the
  // tab bars from a ready handler, so wait for them.
  function hideLoneTab() {
    var navs = document.querySelectorAll('.gsm-overview-table .nav-tabs');
    navs.forEach(function (nav) {
      nav.classList.toggle('kri-single-tab', nav.querySelectorAll(':scope > li').length === 1);
    });
    return navs.length > 0;
  }
  function ready() {
    whenToc();
    if (hideLoneTab()) return;
    var observer = new MutationObserver(function () {
      if (hideLoneTab()) observer.disconnect();
    });
    observer.observe(document.body, { childList: true, subtree: true });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ready);
  else ready();
})();
