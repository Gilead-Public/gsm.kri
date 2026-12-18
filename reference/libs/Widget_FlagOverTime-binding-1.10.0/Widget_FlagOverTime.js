// Folds each group's rows under its heading. Folding is a class and the subset
// filter an inline display, so neither undoes the other.
const addGroupCollapse = (el) => {
  const red = 'td:last-of-type > svg[style*="fill:#FF5859"]';
  const amber = 'td:last-of-type > svg[style*="fill:#FEAA02"]';
  const pill = (cls, text) => `<span class="fot-pill ${cls}">${text}</span>`;

  const groups = [...el.querySelectorAll('tr.gt_group_heading_row')].map(heading => {
    const rows = [];
    for (let row = heading.nextElementSibling;
         row && !row.matches('.gt_group_heading_row');
         row = row.nextElementSibling) {
      rows.push(row);
    }
    const count = (selector) => rows.filter(row => row.querySelector(selector)).length;
    const nRed = count(red);
    const nAmber = count(amber);

    const cell = heading.querySelector('th');
    cell.innerHTML =
      `<button type="button" class="fot-toggle">${cell.innerHTML}</button>` +
      (nRed ? pill('fot-count--red', nRed) : '') +
      (nAmber ? pill('fot-count--amber', nAmber) : '') +
      (count('td[headers$="FlagChange"]:not(:empty)') ? pill('fot-new', 'New flag') : '');
    const button = cell.querySelector('button');

    const setCollapsed = (collapsed) => {
      button.setAttribute('aria-expanded', !collapsed);
      rows.forEach(row => row.classList.toggle('fot-folded', collapsed));
    };
    heading.addEventListener('click', () => {
      setCollapsed(button.getAttribute('aria-expanded') === 'true');
    });
    setCollapsed(true);
    return setCollapsed;
  });

  const controls = el.querySelector('select').parentElement;
  [['Expand all', false], ['Collapse all', true]].forEach(([label, collapsed]) => {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'fot-all';
    button.textContent = label;
    button.addEventListener('click', () => groups.forEach(setCollapsed => setCollapsed(collapsed)));
    controls.appendChild(button);
  });
};

HTMLWidgets.widget({
  name: 'Widget_FlagOverTime',
  type: 'output',
  factory: function(el, width, height) {
    el.innerHTML = '';
    // Apply styles to make the content scrollable if it gets too long
    el.style.overflowY = 'auto';  // Enable vertical scrolling
    el.style.overflowX = 'hidden';  // Prevent horizontal scrolling
    el.style.maxHeight = '400px'; // Set the max height for the widget
    el.style.width = '100%';        // Set width to 100% to prevent overflow

    return {
      renderValue: function(x) {
        // Add group subset dropdown.
        addGroupSubsetLongitudinal(el, x.bExcludeEver);

        // Create container div for the flag over time content
        const contentDiv = document.createElement('div');
        contentDiv.classList.add('flag-over-time-content');
        contentDiv.innerHTML = x.gtFlagOverTime;
        el.appendChild(contentDiv);

        // Insert footnote if provided
        if (x.strFootnote) {
          const footnote = document.createElement('div');
          footnote.style.fontSize = '14px';
          footnote.style.color = '#555';
          footnote.innerHTML = x.strFootnote;
          el.insertBefore(footnote, el.firstChild);
        }

        addGroupSubsetLongitudinalListener(el); // Initial call for filtering
        addGroupCollapse(el);
      },

      resize: function(width, height) {
        // Resize function can be implemented if needed
      }
    };
  }
});
