// The desktop shell: boot, lock screen, menu bar, Dock, launcher, search,
// Control Center, Notification Center and desktop widgets.
const Shell = (() => {
  const layer = $('#layer');
  let pop = null, popOwner = null;
  function closePop() { if (pop) { pop.remove(); pop = null; } if (popOwner) { popOwner.setAttribute('aria-expanded', 'false'); popOwner = null; } }
  function showPop(el, owner) { closePop(); pop = el; el.classList.add('pop'); popOwner = owner || null; owner && owner.setAttribute('aria-expanded', 'true'); layer.append(el); }
  addEventListener('pointerdown', (e) => { if (pop && !e.target.closest('.pop') && !e.target.closest('.mbar')) closePop(); }, true);

  // ----- boot and lock screen -----
  function boot() {
    const bar = h('i', { style: 'width:0;background:#fff;transition:width 1.3s ease-out' });
    const b = $('#boot'); b.hidden = false; b.classList.remove('fadeout');
    b.replaceChildren(svg('logo', 'bootlogo'), h('div', { class: 'bar', style: 'width:220px;height:5px;background:rgba(255,255,255,.18)' }, bar));
    requestAnimationFrame(() => requestAnimationFrame(() => { bar.style.width = '100%'; }));
    lock();
    setTimeout(() => { b.classList.add('fadeout'); setTimeout(() => { b.hidden = true; }, 380); }, 1500);
  }
  function lock() {
    closePop();
    const l = $('#login'); l.hidden = false; l.classList.remove('fadeout');
    const time = h('div', { style: 'font-size:clamp(64px,12vw,112px);font-weight:600;line-height:1.05' });
    const date = h('div', { style: 'font-size:22px;font-weight:500' });
    const tick = () => { const d = new Date(); time.textContent = d.toLocaleTimeString('en', { hour: 'numeric', minute: '2-digit' }).replace(/\s?[AP]M/, ''); date.textContent = d.toLocaleDateString('en', { weekday: 'long', day: 'numeric', month: 'long' }); };
    tick(); const timer = setInterval(tick, 10000);
    const unlock = (e) => { e && e.preventDefault(); clearInterval(timer); l.classList.add('fadeout'); setTimeout(() => { l.hidden = true; }, 380); };
    const input = h('input', { type: 'password', 'aria-label': 'Password', placeholder: 'Enter Password', autocomplete: 'off', style: 'flex:1;min-width:0;border:0;background:none;font-size:15px;outline:none;-webkit-user-select:text;user-select:text' });
    l.replaceChildren(h('div', { class: 'wall w' + state.wallpaper }),
      h('div', { style: 'position:absolute;top:8vh;left:0;right:0;text-align:center;text-shadow:0 2px 14px rgba(0,0,0,.35)' }, date, time),
      h('form', { onsubmit: unlock, style: 'position:absolute;bottom:14vh;left:0;right:0;display:flex;flex-direction:column;align-items:center;gap:12px' },
        h('span', { class: 'glass', style: 'width:84px;height:84px;border-radius:50%;display:grid;place-items:center;color:var(--tx)' }, svg('user', 'biglogo')),
        h('div', { style: 'font-size:18px;font-weight:600;text-shadow:0 2px 10px rgba(0,0,0,.4)' }, '[Your name]'),
        h('label', { class: 'glass', style: 'display:flex;align-items:center;gap:8px;width:250px;height:40px;border-radius:999px;padding:0 6px 0 16px;color:var(--tx)' }, input,
          h('button', { class: 'pill pri', 'aria-label': 'Sign in', style: 'width:28px;height:28px;padding:0' }, svg('fwd'))),
        h('div', { style: 'text-shadow:0 1px 8px rgba(0,0,0,.5)' }, 'Any password works in this preview. Press Enter.')));
    setTimeout(() => input.focus(), 100);
  }
  function shutDown() {
    WM.list().forEach(WM.close); closePop();
    const b = $('#boot'); b.hidden = false; b.classList.remove('fadeout');
    b.replaceChildren(h('button', { class: 'pill big', style: 'background:rgba(255,255,255,.14);color:#fff', onclick: boot }, svg('power'), 'Start WacOS'));
  }

  // ----- menu bar -----
  function menu(owner, items) {
    const r = owner.getBoundingClientRect();
    const m = h('div', { class: 'menu glass', role: 'menu', style: `top:${r.bottom + 4}px;left:${Math.max(6, Math.min(r.left, innerWidth - 230))}px` },
      items.map((it) => it === '-' ? h('hr') : h('button', { role: 'menuitem', disabled: !it[1], style: it[1] ? '' : 'opacity:.4', onclick: () => { closePop(); it[1](); } }, it[0])));
    showPop(m, owner);
  }
  function menuItems(name) {
    const w = WM.front(), a = w ? APPS[w.app] : APPS.files;
    const settings = (pane) => () => WM.open('settings', { pane });
    return {
      logo: [['About WacOS', settings('General')], '-', ['System Settings…', settings('Appearance')], ['App Store…', () => WM.open('store')], '-', ['Sleep', lock], ['Restart…', () => { WM.list().forEach(WM.close); boot(); }], ['Shut Down…', shutDown], '-', ['Lock Screen', lock]],
      app: [['About ' + a.name, () => dialog({ icon: a.icon, color: a.color, title: a.name, text: a.system ? 'A built-in WacOS app.' : 'A ' + PLATFORM[a.platform] + ' app running through its layer.' })], '-', ['Quit ' + a.name, w ? () => WM.list().filter((x) => x.app === w.app).forEach(WM.close) : null]],
      File: [['New Window', () => WM.open(a.multi ? a.id : 'files')], ['Close Window', w ? () => WM.close(w) : null]],
      Edit: [['Undo', null], ['Redo', null], '-', ['Cut', null], ['Copy', null], ['Paste', null]],
      View: [['Show Overview', WM.toggleOverview], ['Show Apps', launcher], '-', [isDark() ? 'Use Light Appearance' : 'Use Dark Appearance', () => { state.theme = isDark() ? 'light' : 'dark'; applyLook(); }]],
      Window: [['Minimize', w ? () => WM.minimize(w) : null], ['Zoom', w ? () => WM.zoom(w) : null]].concat(WM.list().length ? ['-'] : [], WM.list().map((x) => [APPS[x.app].name, () => WM.focus(x)])),
      Help: [['WacOS Help', () => WM.open('browser')]],
    }[name];
  }
  function drawMenuBar() {
    const bar = $('#mbar'), w = WM.front(), a = w ? APPS[w.app] : APPS.files;
    const mb = (key, label, cls) => { const b = h('button', { class: cls || 'mi', 'aria-haspopup': 'menu', 'aria-expanded': 'false', onclick: () => (popOwner === b ? closePop() : menu(b, menuItems(key))), onpointerenter: () => { if (pop && pop.classList.contains('menu') && popOwner !== b) menu(b, menuItems(key)); } }, label); return b; };
    const clock = h('button', { 'aria-label': 'Notification Center', onclick: () => (popOwner === clock ? closePop() : noteCenter(clock)) });
    const tick = () => { const d = new Date(); clock.textContent = d.toLocaleDateString('en', { weekday: 'short', day: 'numeric', month: 'short' }) + '  ' + d.toLocaleTimeString('en', { hour: 'numeric', minute: '2-digit' }); };
    tick(); clearInterval(drawMenuBar.t); drawMenuBar.t = setInterval(tick, 10000);
    const ccBtn = h('button', { 'aria-label': 'Control Center', onclick: () => (popOwner === ccBtn ? closePop() : controlCenter(ccBtn)) }, svg('cc'));
    bar.replaceChildren(mb('logo', svg('logo'), 'lg'), mb('app', a.name, 'app'), ...['File', 'Edit', 'View', 'Window', 'Help'].map((n) => mb(n, n)),
      h('span', { class: 'sp' }), h('span', { class: 'stat mi', id: 'ramstat', title: 'Simulated memory use' }, 'RAM ' + Math.round(memoryUsed() / 80) + '%'), h('span', { class: 'stat', title: 'Battery' }, svg('batt')), state.wifi ? h('span', { class: 'stat', title: 'Wi-Fi' }, svg('wifi')) : null,
      h('button', { 'aria-label': 'Search', onclick: spotlight }, svg('search')), ccBtn, clock);
    bar.querySelector('.lg').setAttribute('aria-label', 'WacOS menu');
  }

  // ----- Dock -----
  const PINNED = ['files', 'browser', 'notes', 'calendar', 'photos', 'store', 'terminal', 'settings'];
  function drawDock() {
    const open = WM.list().map((w) => w.app);
    const ids = PINNED.concat(open.filter((id, i) => !PINNED.includes(id) && open.indexOf(id) === i && !APPS[id].hidden));
    const btn = (label, icon, color, run, isOpen) => h('button', { class: isOpen ? 'run' : '', 'aria-label': label, onclick: run }, ic(icon, color), h('span', { class: 'tip glass' }, label));
    $('#dock').replaceChildren(btn('Apps', 'grid', 'c9', launcher),
      ...ids.map((id) => btn(APPS[id].name, APPS[id].icon, APPS[id].color, () => WM.open(id), open.includes(id))),
      h('span', { class: 'dv' }),
      btn('Downloads', 'down', 'c9', () => WM.open('files', { path: ['Downloads'] })),
      btn('Trash', 'trash', 'c6', () => dialog({ icon: 'trash', color: 'c6', title: 'Trash is empty', text: 'Nothing has been deleted in this preview.' })));
  }

  // Magnify: the icon under the pointer grows most, its neighbours a little less.
  const dockEl = $('#dock');
  dockEl.addEventListener('pointermove', (e) => {
    if (!state.magnify || state.nomotion || e.pointerType === 'touch') return;
    dockEl.querySelectorAll('button').forEach((b) => {
      const r = b.getBoundingClientRect(), d = Math.abs(e.clientX - (r.left + r.width / 2));
      b.style.setProperty('--s', (1 + 0.55 * Math.max(0, 1 - d / 130)).toFixed(3));
    });
  });
  dockEl.addEventListener('pointerleave', () => dockEl.querySelectorAll('button').forEach((b) => b.style.setProperty('--s', 1)));

  // ----- Apps launcher -----
  function launcher() {
    const grid = h('div', { class: 'lgrid' });
    const input = h('input', { 'aria-label': 'Search apps', placeholder: 'Search apps', style: 'flex:1;min-width:0;border:0;background:none;font-size:15px;outline:none;-webkit-user-select:text;user-select:text', oninput: draw });
    function draw() {
      const q = input.value.toLowerCase();
      const list = allApps().filter((a) => a.name.toLowerCase().includes(q));
      grid.replaceChildren(...list.map((a) => h('button', { class: 'item', style: 'color:inherit', onclick: () => { closePop(); WM.open(a.id); } }, ic(a.icon, a.color, 'l'), h('span', { style: 'font-weight:500' }, a.name), tagFor(a.system ? null : a.platform))));
      if (!list.length) grid.append(h('div', { style: 'grid-column:1/-1;text-align:center' }, 'No apps match "' + input.value + '"'));
    }
    const s = h('div', { class: 'scrim', style: 'padding-top:64px', onclick: (e) => { if (e.target === s || e.target === grid) closePop(); } },
      h('label', { class: 'glass', style: 'display:flex;align-items:center;gap:8px;width:min(360px,calc(100vw - 32px));height:40px;border-radius:999px;padding:0 16px;color:var(--tx)' }, svg('search'), input), grid);
    draw(); showPop(s); input.focus();
  }

  // ----- Search -----
  function spotlight() {
    const results = h('div', {}); let hits = [], sel = 0;
    const input = h('input', { 'aria-label': 'Search', placeholder: 'Search apps, files and settings' });
    const files = []; (function walk(d, path) { d.kids.forEach((f) => { files.push([f, path]); if (f.kids) walk(f, path.concat(f.name)); }); })(FS, []);
    function draw() {
      const q = input.value.trim().toLowerCase(); hits = [];
      if (q) {
        allApps().filter((a) => a.name.toLowerCase().includes(q)).forEach((a) => hits.push({ icon: a.icon, color: a.color, title: a.name, sub: 'App', tag: a.system ? null : a.platform, run: () => WM.open(a.id) }));
        files.filter(([f]) => f.name.toLowerCase().includes(q)).forEach(([f, p]) => { const [i, c] = fileLook(f); hits.push({ icon: i, color: c, title: f.name, sub: (f.kids ? 'Folder in ' : 'File in ') + (p[p.length - 1] || 'Home'), run: () => f.kids ? WM.open('files', { path: p.concat(f.name) }) : openFile(f) }); });
        SETTINGS_GROUPS.flat().filter(([n]) => n.toLowerCase().includes(q)).forEach(([n, i, c]) => hits.push({ icon: i, color: c, title: n, sub: 'System Settings', run: () => WM.open('settings', { pane: n }) }));
      }
      sel = Math.min(sel, Math.max(0, hits.length - 1));
      results.replaceChildren(...hits.slice(0, 8).map((x, i) => h('button', { class: 'row' + (i === sel ? ' on' : ''), style: 'padding:8px 10px;gap:12px', onclick: () => { closePop(); x.run(); } }, ic(x.icon, x.color, 's'), h('div', {}, h('div', { class: 'b' }, x.title), h('div', { class: 'sm', style: 'opacity:.8' }, x.sub)), h('span', { class: 'sp' }), tagFor(x.tag))));
      if (q && !hits.length) results.append(h('div', { class: 'mut', style: 'padding:12px' }, 'No results for "' + input.value + '"'));
    }
    input.addEventListener('input', () => { sel = 0; draw(); });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown') { sel = Math.min(sel + 1, Math.min(hits.length, 8) - 1); draw(); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { sel = Math.max(sel - 1, 0); draw(); e.preventDefault(); }
      else if (e.key === 'Enter' && hits[sel]) { closePop(); hits[sel].run(); }
    });
    showPop(h('div', { class: 'spot glass' }, h('label', { style: 'display:flex;align-items:center;gap:12px;padding:8px 12px' }, svg('search'), input), results));
    input.focus();
  }

  // ----- Control Center -----
  function controlCenter(owner) {
    const tile = (icon, name, key, sub) => h('button', { class: 'tile glass', 'aria-pressed': String(!!sub[0]), onclick: () => { sub[1](); redraw(); } }, h('span', { class: 'dot' }, svg(icon)), h('div', {}, h('div', { class: 'b' }, name), h('div', { class: 'mut sm' }, sub[2])));
    const slider = (icon, name, key) => h('div', { class: 'glass mod' }, h('div', { class: 'b', style: 'margin-bottom:6px' }, name), h('div', { style: 'display:flex;align-items:center;gap:10px' }, svg(icon), h('input', { type: 'range', min: key === 'brightness' ? 30 : 0, max: 100, value: state[key], 'aria-label': name, oninput: (e) => { state[key] = +e.target.value; applyLook(); } })));
    const flip = (k) => () => { state[k] = !state[k]; applyLook(); drawMenuBar.keep = true; };
    const panel = h('div', { class: 'cc mods' });
    const mod = (...kids) => h('div', { class: 'glass mod' }, kids);
    function redraw() {
      panel.replaceChildren(
        h('div', { style: 'display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px' },
          tile('wifi', 'Wi-Fi', 'wifi', [state.wifi, flip('wifi'), state.wifi ? 'Home' : 'Off']),
          tile('bt', 'Bluetooth', 'bt', [state.bt, flip('bt'), state.bt ? 'On' : 'Off']),
          tile('moon', 'Focus', 'focus', [state.focus, flip('focus'), state.focus ? 'Do Not Disturb' : 'Off']),
          tile('sun', 'Dark Mode', 'theme', [isDark(), () => { state.theme = isDark() ? 'light' : 'dark'; applyLook(); }, isDark() ? 'On' : 'Off'])),
        slider('sun', 'Display', 'brightness'), slider('vol', 'Sound', 'volume'),
        mod(h('div', { class: 'b', style: 'margin-bottom:4px' }, 'App layers'),
          ['win', 'and', 'mac'].map((p) => h('div', { class: 'row', style: 'padding:5px 0' }, svg({ win: 'win', and: 'android', mac: 'mac' }[p]), PLATFORM[p], h('span', { class: 'sp' }), h('span', { class: 'mut sm' }, layerStatus(p)),
            toggle(state.layers[p], PLATFORM[p] + ' layer', (v) => { state.layers[p] = v; if (!v) { running[p] = false; WM.list().filter((w) => APPS[w.app].platform === p).forEach(WM.close); } save(); emit('layers'); redraw(); })))),
        h('button', { class: 'pill glass', style: 'align-self:center', onclick: () => { closePop(); WM.open('settings', { pane: 'Control Center' }); } }, 'Edit Controls'));
    }
    redraw(); showPop(panel, owner);
  }
  function noteCenter(owner) {
    const panel = h('div', { class: 'cc glass' });
    const draw = () => panel.replaceChildren(h('div', { style: 'display:flex;align-items:center' }, h('span', { class: 'b', style: 'font-size:15px' }, 'Notification Center'), h('span', { class: 'sp' }), notifications.length ? h('button', { class: 'pill', onclick: () => { notifications.length = 0; draw(); } }, 'Clear All') : null),
      ...(notifications.length ? notifications.slice(0, 12).map((n) => h('div', { class: 'card', style: 'display:flex;gap:12px;padding:12px' }, ic(n.icon, n.color, 's'), h('div', { style: 'flex:1' }, h('div', { style: 'display:flex' }, h('span', { class: 'b' }, n.app), h('span', { class: 'sp' }), h('span', { class: 'mut sm' }, n.at.toLocaleTimeString('en', { hour: 'numeric', minute: '2-digit' }))), h('div', { class: 'b' }, n.title), h('div', { class: 'mut' }, n.text))))
        : [h('div', { class: 'mut', style: 'padding:18px;text-align:center' }, 'No notifications')]));
    draw(); showPop(panel, owner);
  }

  // ----- desktop widgets and context menu -----
  function drawWidgets() {
    const d = new Date(), used = memoryUsed(), box = $('#widgets');
    box.hidden = state.prefs.widgets === false;
    box.replaceChildren(
      h('div', { class: 'glass' }, h('div', { class: 'mut b sm' }, d.toLocaleDateString('en', { weekday: 'long' }).toUpperCase()), h('div', { style: 'font-size:40px;font-weight:600;line-height:1.1' }, d.toLocaleDateString('en', { day: 'numeric', month: 'long' }))),
      h('div', { class: 'glass' }, h('div', { style: 'display:flex;justify-content:space-between' }, h('span', { class: 'b' }, 'Memory'), h('span', { class: 'mut' }, fmtMem(used) + ' of 8 GB')), h('div', { class: 'bar', style: 'margin:10px 0 6px' }, h('i', { style: 'width:' + (used / 80) + '%' })), h('div', { class: 'mut sm' }, 'Simulated. App layers sleep until you need them.')),
      h('div', { class: 'glass' }, h('div', { class: 'b', style: 'margin-bottom:4px' }, 'App layers'), [['lin', 'linux', 'c3'], ['win', 'win', 'c1'], ['and', 'android', 'c2'], ['mac', 'mac', 'c5']].map(([p, i, c]) => h('div', { class: 'row', style: 'padding:5px 0' }, ic(i, c, 's'), PLATFORM[p] + ' apps', h('span', { class: 'sp' }), h('span', { class: 'mut' }, layerStatus(p))))));
  }
  $('#wall').addEventListener('contextmenu', (e) => {
    e.preventDefault();
    const m = h('div', { class: 'menu glass', role: 'menu', style: `top:${Math.min(e.clientY, innerHeight - 160)}px;left:${Math.min(e.clientX, innerWidth - 230)}px` },
      [['New Note', () => WM.open('notes')], ['Change Wallpaper…', () => WM.open('settings', { pane: 'Wallpaper' })], ['Show Overview', WM.toggleOverview]].map(([l, fn]) => h('button', { role: 'menuitem', onclick: () => { closePop(); fn(); } }, l)));
    showPop(m);
  });
  $('#wall').addEventListener('click', () => { if (WM.isOverview()) WM.toggleOverview(); });

  addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { if (pop) closePop(); else if (WM.isOverview()) WM.toggleOverview(); }
    if (e.code === 'Space' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); spotlight(); }
    if (e.key === 'F3') { e.preventDefault(); WM.toggleOverview(); }
  });

  ['focus', 'look'].forEach((e) => on(e, drawMenuBar));
  ['wins', 'apps'].forEach((e) => on(e, drawDock));
  ['wins', 'layers', 'look'].forEach((e) => on(e, drawWidgets));
  ['wins', 'layers'].forEach((e) => on(e, () => { const r = $('#ramstat'); if (r) r.textContent = 'RAM ' + Math.round(memoryUsed() / 80) + '%'; $('#os').classList.toggle('maxed', WM.list().some((w) => w.restore && !w.minimized)); }));
  applyLook(); drawMenuBar(); drawDock(); drawWidgets(); boot();
  return { lock, boot, launcher, spotlight };
})();
