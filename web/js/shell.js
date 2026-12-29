// The desktop shell: boot, lock screen, menu bar and its panels, island, Dock,
// Applications panel, search, Control Center, banners and desktop widgets.
// Layout and behaviour follow MacDock 3.4 and macOS 27.
const Shell = (() => {
  const layer = $('#layer'), os = $('#os');
  const BATT = 86; // sample battery level
  let pop = null, popOwner = null, popScope = scope(), popSub = scope();
  function closePop() { popScope.end(); popSub.end(); if (pop) { pop.remove(); pop = null; } if (popOwner) { popOwner.setAttribute('aria-expanded', 'false'); popOwner = null; } }
  function showPop(el, owner) { closePop(); pop = el; el.classList.add('pop'); popOwner = owner || null; owner && owner.setAttribute('aria-expanded', 'true'); layer.append(el); return popScope; }
  addEventListener('pointerdown', (e) => { if (pop && !e.target.closest('.pop') && !e.target.closest('.mbar') && !e.target.closest('.island')) closePop(); }, true);
  const settings = (pane) => () => { closePop(); WM.open('settings', { pane }); };
  const time = (d, o) => d.toLocaleTimeString('en', Object.assign({ hour: 'numeric', minute: '2-digit' }, o));

  // ----- boot and lock screen -----
  function boot() {
    const bar = h('i', { style: 'width:0;background:#fff;transition:width 1.3s ease-out' });
    const b = $('#boot'); b.hidden = false; b.classList.remove('fadeout');
    put(b, svg('logo', 'bootlogo'), h('div', { class: 'bar', style: 'width:200px;height:5px;background:rgba(255,255,255,.18)' }, bar));
    requestAnimationFrame(() => requestAnimationFrame(() => { bar.style.width = '100%'; }));
    lock();
    setTimeout(() => { b.classList.add('fadeout'); setTimeout(() => { b.hidden = true; }, 380); }, 1500);
  }
  function lock() {
    closePop();
    const l = $('#login'); l.hidden = false; l.classList.remove('fadeout');
    const clock = h('div', { style: 'font-size:clamp(64px,12vw,116px);font-weight:600;line-height:1.05' });
    const date = h('div', { style: 'font-size:22px;font-weight:500' });
    const tick = () => { const d = new Date(); clock.textContent = time(d).replace(/\s?[AP]M/, ''); date.textContent = d.toLocaleDateString('en', { weekday: 'long', day: 'numeric', month: 'long' }); };
    tick(); const timer = setInterval(tick, 10000);
    const unlock = (e) => { e && e.preventDefault(); clearInterval(timer); l.classList.add('fadeout'); setTimeout(() => { l.hidden = true; }, 380); };
    const input = h('input', { type: 'password', 'aria-label': 'Password', placeholder: 'Enter Password', autocomplete: 'off', style: 'flex:1;min-width:0;border:0;background:none;font-size:14px;outline:none;-webkit-user-select:text;user-select:text' });
    put(l, h('div', { class: 'wall w' + state.wallpaper }),
      h('div', { style: 'position:absolute;top:8vh;left:0;right:0;text-align:center;text-shadow:0 2px 14px rgba(0,0,0,.35)' }, date, clock),
      h('form', { onsubmit: unlock, style: 'position:absolute;bottom:12vh;left:0;right:0;display:flex;flex-direction:column;align-items:center;gap:10px' },
        h('span', { class: 'glass', style: 'width:64px;height:64px;border-radius:50%;display:grid;place-items:center' }, svg('user')),
        h('div', { style: 'font-size:16px;font-weight:600;text-shadow:0 2px 10px rgba(0,0,0,.4)' }, '[Your name]'),
        h('label', { class: 'glass', style: 'display:flex;align-items:center;gap:8px;width:220px;height:34px;border-radius:999px;padding:0 4px 0 14px' }, input,
          h('button', { class: 'pill round', 'aria-label': 'Sign in', style: 'width:26px;height:26px' }, svg('fwd'))),
        h('div', { class: 'sm', style: 'text-shadow:0 1px 8px rgba(0,0,0,.5)' }, 'Any password works in this preview. Press Enter.')));
    setTimeout(() => input.focus(), 100);
  }
  function shutDown() {
    WM.list().forEach(WM.close); closePop();
    const b = $('#boot'); b.hidden = false; b.classList.remove('fadeout');
    put(b, h('button', { class: 'pill big', style: 'background:rgba(255,255,255,.14);color:#fff', onclick: boot }, svg('power'), 'Start WacOS'));
  }

  // ----- menus -----
  function menuEl(items) {
    return h('div', { class: 'menu glass soft panel', role: 'menu' }, items.map((it) => it === '-' ? h('hr') : h('button', { role: 'menuitem', disabled: !it[1], style: it[1] ? '' : 'opacity:.4', onclick: () => { closePop(); it[1](); } }, it[2] ? svg('check') : null, it[0])));
  }
  function place(el, x, y) { // keep a popup on screen
    const r = el.getBoundingClientRect();
    el.style.left = Math.max(6, Math.min(x, innerWidth - r.width - 6)) + 'px';
    el.style.top = Math.max(34, y + r.height > innerHeight - 6 ? y - r.height : y) + 'px';
  }
  function menu(owner, items) { const r = owner.getBoundingClientRect(), m = menuEl(items); showPop(m, owner); place(m, r.left, r.bottom + 5); }
  function menuAt(x, y, items) { const m = menuEl(items); showPop(m); place(m, x, y); }
  function menuItems(name) {
    const w = WM.front(), a = w ? APPS[w.app] : null;
    return {
      logo: [['About WacOS', settings('General')], '-', ['System Settings…', settings('Appearance')], ['App Store…', () => WM.open('store')], '-', ['Sleep', lock], ['StandBy', () => Extras.standBy()], ['Restart…', () => { WM.list().forEach(WM.close); boot(); }], ['Shut Down…', shutDown], '-', ['Lock Screen', lock]],
      app: a ? [['About ' + a.name, () => dialog({ icon: a.icon, color: a.color, title: a.name, text: a.system ? 'A built-in WacOS app.' : 'A ' + PLATFORM[a.platform] + ' app running through its layer.' })], '-', ['Quit ' + a.name, () => WM.list().filter((x) => x.app === w.app).forEach(WM.close)]]
        : [['Edit Widgets…', editWidgets], ['Change Wallpaper…', settings('Wallpaper')], '-', ['Desktop & Dock Settings…', settings('Dock')]],
      File: [['New Files Window', () => WM.open('files')], ['New Note', () => WM.open('notes')], '-', ['Close Window', w ? () => WM.close(w) : null]],
      Edit: [['Undo', null], ['Redo', null], '-', ['Cut', null], ['Copy', null], ['Paste', null], '-', [Extras.dictating() ? 'Stop Dictation' : 'Start Dictation…', () => Extras.dictate()]],
      View: [['Mission Control', WM.toggleOverview], ['Applications', launcher], ['Stage Manager', () => { state.stage = !state.stage; applyLook(); }, state.stage], ['Screenshot and Recording…', () => Extras.shotBar()], '-', [isDark() ? 'Use Light Appearance' : 'Use Dark Appearance', () => { state.theme = isDark() ? 'light' : 'dark'; applyLook(); }], [state.widgetsOn ? 'Hide Widgets' : 'Show Widgets', () => { state.widgetsOn = !state.widgetsOn; applyLook(); }]],
      Window: [['Minimize', w ? () => WM.minimize(w) : null], ['Zoom', w ? () => WM.zoom(w) : null]].concat(WM.list().length ? ['-'] : [], WM.list().map((x) => [APPS[x.app].name, () => WM.focus(x), x === w])),
      Help: [['WacOS Help', () => WM.open('browser')]],
    }[name];
  }

  // ----- menu bar -----
  function drawMenuBar() {
    const bar = $('#mbar'), w = WM.front();
    const mb = (key, label, cls) => { const b = h('button', { class: cls || 'mi', 'aria-haspopup': 'menu', 'aria-expanded': 'false', onclick: () => (popOwner === b ? closePop() : menu(b, menuItems(key))), onpointerenter: () => { if (pop && pop.classList.contains('menu') && popOwner && popOwner !== b) menu(b, menuItems(key)); } }, label); return b; };
    const pb = (label, kids, open, cls) => { const b = h('button', { class: cls || '', 'aria-label': label, title: label, 'aria-expanded': 'false', onclick: () => (popOwner === b ? closePop() : open(b)) }, kids); return b; };
    const stat = (id, cls) => h('span', { class: 'stat ' + (cls || ''), id, title: 'Simulated in this preview' });
    const sys = mb('logo', svg('apps4'), 'lg'); sys.setAttribute('aria-label', 'WacOS menu');
    put(bar, 
      h('div', { class: 'half' }, sys, mb('app', w ? APPS[w.app].name : 'Desktop', 'app'), ['File', 'Edit', 'View', 'Window', 'Help'].map((n) => mb(n, n))),
      h('span', { id: 'islgap', style: 'flex:none;width:100px' }),
      h('div', { class: 'half r' },
        state.rec ? pb('Stop Recording', svg('stop', 'f'), () => Extras.record(), 'recstop') : null,
        state.stats ? [stat('st-net', 'x n'), stat('st-cpu', 'x c'), stat('st-ram')] : null,
        pb('Quick Note', svg('note'), () => WM.open('notes'), 'opt'),
        pb('Weather', [svg('sunny'), '25°'], weatherPanel, 'opt'),
        pb('Sound', svg(state.mute ? 'mute' : 'vol'), soundPanel, 'opt'),
        pb('Wi-Fi', h('span', { style: state.wifi ? 'display:flex' : 'display:flex;opacity:.45' }, svg('wifi')), wifiPanel),
        pb('Battery', [BATT + '%', svg('batt')], batteryPanel, 'opt'),
        pb('Search', svg('search'), spotlight),
        pb('Control Center', svg('cc'), controlCenter),
        pb('Notifications', svg('bell'), noteCenter),
        pb('Date and time', h('span', { id: 'st-clock' }), calendarPanel),
        pb('Account', h('span', { class: 'ava' }, svg('user')), (b) => menu(b, [['[Your name]', null], '-', ['Account Settings…', settings('Users & Groups')], ['Lock Screen', lock]]))));
    tickBar(); drawIsland(); fitBar();
  }
  // Drop the least important readouts when the bar runs out of room.
  function fitBar() {
    const half = $('#mbar .half.r'); if (!half) return;
    half.className = 'half r';
    // The half is right-aligned, so overflow runs off its left edge where scrollWidth cannot see it.
    const over = () => { const k = [...half.children].find((e) => e.offsetWidth); return k && k.getBoundingClientRect().left < half.getBoundingClientRect().left - 1; };
    for (const c of ['t1', 't2', 't3']) { if (!over()) break; half.classList.add(c); }
  }
  function tickBar() {
    const set = (id, t) => { const e = document.getElementById(id); if (e && e.textContent !== t) e.textContent = t; };
    const d = new Date();
    set('st-clock', d.toLocaleDateString('en', { weekday: 'short' }) + ' ' + d.getDate() + ' ' + d.toLocaleDateString('en', { month: 'short' }) + '  ' + time(d));
    set('st-net', Stats.net + 'KB/s'); set('st-cpu', 'CPU ' + Stats.cpu + '%'); set('st-ram', 'RAM ' + Math.round(memoryUsed() / 80) + '%');
  }

  // ----- menu bar panels -----
  function panel(owner, kids) {
    const r = owner.getBoundingClientRect();
    const p = h('div', { class: 'panelpop glass soft panel', style: `right:${Math.max(8, innerWidth - r.right - 60)}px` }, kids);
    return p;
  }
  const head = (title, ctl) => h('div', { style: 'display:flex;align-items:center;padding:2px 6px 6px' }, h('span', { class: 'b', style: 'font-size:15px' }, title), h('span', { class: 'sp' }), ctl);
  const lab = (t) => h('div', { class: 'xs mut b', style: 'padding:6px 8px 2px;letter-spacing:.04em' }, t.toUpperCase());
  const link = (t, fn) => h('button', { class: 'row', onclick: fn }, t);
  const pick = (name, sub, on, fn) => h('button', { class: 'row', onclick: fn }, h('span', { style: 'width:16px;display:flex' }, on ? svg('check') : null), name, h('span', { class: 'sp' }), h('span', { class: 'mut sm' }, sub));
  function listPanel(owner, key, title, items, prefKey, settingsPane) {
    const p = panel(owner, []);
    const draw = () => {
      const cur = pref(prefKey, items[0][0]);
      put(p, head(title, toggle(state[key], title, (v) => { state[key] = v; applyLook(); draw(); })),
        state[key] ? [h('div', { style: 'display:flex;padding:0 8px 4px' }, h('span', { class: 'mut' }, 'Connected'), h('span', { class: 'sp' }), cur),
          lab(key === 'wifi' ? 'Networks' : 'Devices'), items.map(([n, s]) => pick(n, n === cur ? 'Disconnect' : s, n === cur, () => { setPref(prefKey, n); draw(); }))] : h('div', { class: 'mut', style: 'padding:4px 8px' }, title + ' is off.'),
        h('hr'), link(title + ' Settings…', settings(settingsPane)), h('div', { class: 'xs mut', style: 'padding:2px 8px' }, 'Names are examples.'));
    };
    draw(); showPop(p, owner);
  }
  const wifiPanel = (o) => listPanel(o, 'wifi', 'Wi-Fi', [['Home', 'Secured'], ['Office', 'Secured'], ['Cafe Guest', 'Open']], 'net', 'Wi-Fi');
  const btPanel = (o) => listPanel(o, 'bt', 'Bluetooth', [['Keyboard', 'Not connected'], ['Headphones', 'Not connected'], ['Mouse', 'Not connected']], 'btdev', 'Bluetooth');
  function soundPanel(owner) {
    const p = panel(owner, []);
    const draw = () => put(p, head('Sound'), h('div', { style: 'display:flex;align-items:center;gap:8px;padding:0 8px 6px' }, svg('vol'), range(0, 100, state.volume, 'Volume', (v) => { state.volume = v; if (state.mute) { state.mute = false; applyLook(); } else save(); })),
      lab('Output'), ['Speakers', 'Headphones'].map((n) => pick(n, '', pref('out', 'Speakers') === n, () => { setPref('out', n); draw(); })), h('hr'),
      pick('Mute', '', state.mute, () => { state.mute = !state.mute; applyLook(); draw(); }), link('Sound Settings…', settings('Sound')), h('div', { class: 'xs mut', style: 'padding:2px 8px' }, 'The preview does not play sound.'));
    draw(); showPop(p, owner);
  }
  function batteryPanel(owner) {
    const p = panel(owner, []);
    const draw = () => put(p, head('Battery', h('span', { class: 'b' }, BATT + '%')), h('div', { class: 'mut', style: 'padding:0 8px 4px' }, 'Power source: Battery'),
      h('div', { class: 'row' }, 'Battery Saver', h('span', { class: 'sp' }), toggle(state.saver, 'Battery Saver', (v) => { state.saver = v; save(); })), h('hr'),
      link('Battery Settings…', settings('Battery')), h('div', { class: 'xs mut', style: 'padding:2px 8px' }, 'The battery level is a sample figure.'));
    draw(); showPop(p, owner);
  }
  function weatherPanel(owner) {
    showPop(panel(owner, [h('div', { class: 'wd weather', style: 'border-radius:14px;color:#fff;gap:2px' }, h('div', { class: 'b' }, 'Sample City'), h('div', { class: 'big' }, '25°'), h('div', { style: 'display:flex;gap:6px;align-items:center;margin-top:6px' }, svg('sunny'), 'Clear'), h('div', { class: 'sm', style: 'opacity:.8' }, 'H:30°  L:15°')),
      h('div', { style: 'display:grid;grid-template-columns:repeat(5,1fr);text-align:center;padding:8px 0 4px' }, [['Now', 25], ['+1h', 26], ['+2h', 27], ['+3h', 26], ['+4h', 24]].map(([t, v]) => h('div', {}, h('div', { class: 'xs mut' }, t), h('div', { class: 'b' }, v + '°')))),
      h('div', { class: 'xs mut', style: 'padding:2px 8px' }, 'Sample weather. The real system reads it from your location.')]), owner);
  }
  function monthGrid(d) {
    const first = new Date(d.getFullYear(), d.getMonth(), 1).getDay(), n = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate(), out = [];
    'SMTWTFS'.split('').forEach((c) => out.push(h('span', { class: 'h' }, c)));
    for (let i = 0; i < first; i++) out.push(h('span'));
    for (let i = 1; i <= n; i++) { const wd = (first + i - 1) % 7; out.push(h('span', { class: i === d.getDate() ? 'td' : wd === 0 || wd === 6 ? 'we' : '' }, i)); }
    return h('div', { class: 'mcal' }, out);
  }
  function calendarPanel(owner) {
    const d = new Date(), zones = [['London', 'Europe/London'], ['New York', 'America/New_York'], ['Tokyo', 'Asia/Tokyo']];
    const g = monthGrid(d); g.style.cssText = 'font-size:12px;row-gap:5px;padding:4px';
    showPop(panel(owner, [head(d.toLocaleDateString('en', { month: 'long', year: 'numeric' })), g, h('hr'), lab('World Clock'),
      zones.map(([n, z]) => h('div', { class: 'row' }, n, h('span', { class: 'sp' }), h('span', { class: 'mut' }, time(d, { timeZone: z })))), h('hr'), link('Open Calendar', () => { closePop(); WM.open('calendar'); })]), owner);
  }
  function noteCenter(owner) {
    const p = panel(owner, []);
    const draw = () => put(p, head('Notifications', notifications.length ? h('button', { class: 'pill', onclick: () => { notifications.length = 0; draw(); } }, 'Clear All') : null),
      notifications.length ? notifications.slice(0, 10).map(noteRow) : h('div', { class: 'mut', style: 'padding:14px;text-align:center' }, 'No notifications'));
    draw(); showPop(p, owner);
  }
  const noteRow = (n) => h('div', { style: 'display:flex;gap:10px;padding:8px;border-radius:12px;background:var(--fill)' }, h('span', { style: 'position:relative;display:flex;flex:none;align-self:flex-start' }, ic(n.icon, n.color, 's'), n.phone ? h('span', { class: 'pbadge', title: 'From your phone' }, svg('phone')) : null), h('div', { style: 'flex:1;min-width:0' }, h('div', { style: 'display:flex' }, h('span', { class: 'xs mut b' }, n.app.toUpperCase()), h('span', { class: 'sp' }), h('span', { class: 'mut xs' }, time(n.at))), h('div', { class: 'b' }, n.title), h('div', { class: 'mut sm' }, n.text)));

  // ----- island -----
  const clips = [];
  document.addEventListener('copy', () => { const t = String(getSelection()).trim(); if (t) { clips.unshift(t.slice(0, 200)); clips.splice(8); } });
  let recAt = 0, islTab = 'home';
  const island = h('button', { class: 'island', 'aria-label': 'Island. Shows the timer, the player and notifications.', onclick: () => (pop && pop.classList.contains('isl') ? closePop() : openIsland()) });
  os.append(island);
  function drawIsland() {
    island.hidden = !state.island;
    const showMedia = Media.on && pref('islMedia', true), live = Timer.on || state.rec || showMedia, gap = $('#islgap');
    island.classList.toggle('live', live);
    if (gap) { const w = (state.island ? (live ? 290 : 100) : 0) + 'px'; if (gap.style.width !== w) { gap.style.width = w; fitBar(); } }
    const badge = (i, col) => h('span', { class: 'badge', style: 'color:' + col }, svg(i));
    put(island, ...(Timer.on ? [badge('timer', '#ff9f0a'), h('span', { class: 'b', style: 'font-size:14px' }, 'Timer'), h('span', { class: 'sp' }), h('span', { style: 'color:#ff9f0a;font-size:15px;font-variant-numeric:tabular-nums' }, fmtClock(Timer.left))]
      : state.rec ? [badge('record', '#ff453a'), h('span', { class: 'b', style: 'font-size:14px' }, 'Recording'), h('span', { class: 'sp' }), h('span', { style: 'color:#ff453a;font-size:15px;font-variant-numeric:tabular-nums' }, fmtClock((Date.now() - recAt) / 1000))]
      : showMedia ? [badge('music', '#ff375f'), h('span', { class: 'b', style: 'font-size:14px;white-space:nowrap' }, Media.cur[0]), h('span', { class: 'sp' }), h('span', { style: 'opacity:.6;white-space:nowrap' }, Media.cur[1])]
      : [h('span', { class: 'lens' }), h('span', { style: 'width:22px' }), h('span', { class: 'eq' }, [5, 8, 6, 9, 5].map((x) => h('i', { style: 'height:' + x + 'px' })))]));
  }
  function playerBox(sc, big) {
    const title = h('div', { class: 'b', style: 'white-space:nowrap;overflow:hidden;text-overflow:ellipsis' }), artist = h('div', { class: 'sm', style: 'opacity:.65;white-space:nowrap;overflow:hidden;text-overflow:ellipsis' });
    const cover = h('div', { class: 'cover', style: `width:${big ? 44 : 34}px;height:${big ? 44 : 34}px` }), fill = h('i', { style: 'background:#fff' }), t1 = h('span'), t2 = h('span'), pp = h('button', { 'aria-label': 'Play or pause', onclick: () => Media.toggle() });
    const upd = () => { const c = Media.cur; title.textContent = c[0]; artist.textContent = c[1]; cover.className = 'cover k' + Media.i; fill.style.width = (Media.pos / c[2] * 100) + '%'; t1.textContent = fmtClock(Media.pos).replace(/^0/, ''); t2.textContent = '-' + fmtClock(c[2] - Media.pos).replace(/^0/, ''); put(pp, svg(Media.on ? 'pause' : 'play', 'f')); };
    sc.on('media', upd); upd();
    return [h('div', { style: 'display:flex;gap:10px;align-items:center' }, cover, h('div', { style: 'min-width:0;flex:1' }, title, artist)),
      h('div', { style: 'display:flex;align-items:center;gap:8px;font-size:11px;font-variant-numeric:tabular-nums;margin:8px 0 4px' }, t1, h('div', { class: 'bar', style: 'flex:1;height:4px' }, fill), t2),
      h('div', { class: 'ctl' }, h('button', { 'aria-label': 'Previous track', onclick: () => Media.skip(-1) }, svg('prev', 'f')), pp, h('button', { 'aria-label': 'Next track', onclick: () => Media.skip(1) }, svg('next', 'f')))];
  }
  function assistant(text) { // a small command helper, not a real assistant
    const q = text.toLowerCase().trim(), a = allApps().find((x) => q.includes(x.name.toLowerCase())), m = q.match(/(\d+)\s*(min|sec)/);
    if (/timer/.test(q) && m) { Timer.set(+m[1] * (m[2] === 'min' ? 60 : 1)); Timer.start(); return 'Timer started for ' + fmtClock(Timer.total) + '.'; }
    if (/dark/.test(q)) { state.theme = 'dark'; applyLook(); return 'Dark appearance is on.'; }
    if (/light/.test(q)) { state.theme = 'light'; applyLook(); return 'Light appearance is on.'; }
    // Whole words only: "display" is not "play", and "clock" is not "lock".
    if (/\b(pause|play|music)\b/.test(q)) { const want = /\bpause\b/.test(q) ? false : /\bplay\b/.test(q) ? true : !Media.on; if (want !== Media.on) Media.toggle(); return Media.on ? 'Playing.' : 'Paused.'; }
    if (/\b(next|skip)\b/.test(q)) { Media.skip(1); return 'Skipped to ' + Media.cur[0] + '.'; }
    if (/\block\b/.test(q)) { setTimeout(lock, 300); return 'Locking the screen.'; }
    if (/\b(time|date)\b/.test(q)) return 'It is ' + time(new Date()) + ' on ' + new Date().toLocaleDateString('en', { weekday: 'long', day: 'numeric', month: 'long' }) + '.';
    if (a) { setTimeout(() => { closePop(); WM.open(a.id); }, 300); return 'Opening ' + a.name + '.'; }
    return 'Try "open Notes", "timer 2 minutes", "dark mode", "pause" or "what time is it".';
  }
  function openIsland() {
    const body = h('div', { style: 'display:flex;flex-direction:column;gap:10px' }), clock = h('div', { style: 'font-size:30px;font-weight:600;line-height:1' }), date = h('div', { style: 'opacity:.65' });
    const tabs = h('div', { class: 'tabs', role: 'group', 'aria-label': 'Island sections' });
    const p = h('div', { class: 'isl', role: 'dialog', 'aria-label': 'Island' }, h('div', { style: 'display:flex;align-items:flex-start;padding:2px 6px 0' }, h('div', {}, clock, date), h('span', { class: 'sp' }),
      h('div', { style: 'text-align:center;font-size:11px', title: 'Sample battery level' }, h('div', { class: 'ring', style: '--p:' + BATT + '%' }, h('span', {}, svg('mac'))), BATT + '%')), tabs, body);
    const sc = showPop(p, island), sub = popSub;
    const tick = () => { const d = new Date(); clock.textContent = time(d).replace(/\s?[AP]M/, ''); date.textContent = d.toLocaleDateString('en', { weekday: 'short', day: 'numeric', month: 'short' }); };
    function draw() {
      sub.end();
      put(tabs, ...[['home', 'music', 'Now'], ['notes', 'bell', 'Notifications'], ['clip', 'clip', 'Clipboard'], ['ask', 'spark', 'Assistant']].map(([id, i, n]) => h('button', { 'aria-label': n, title: n, 'aria-pressed': String(islTab === id), onclick: () => { islTab = id; draw(); } }, svg(i))));
      if (islTab === 'home') {
        const tl = h('span', { style: 'font-size:22px;font-variant-numeric:tabular-nums;flex:1' }), tb = h('button', { class: 'wbtn', style: 'flex:none', onclick: () => (Timer.on ? Timer.stop() : Timer.start()) });
        const tu = () => { tl.textContent = fmtClock(Timer.left); tb.textContent = Timer.on ? 'Pause' : 'Start'; }; sub.on('timer', tu); tu();
        const d = new Date();
        put(body, h('div', { class: 'box' }, playerBox(sub, true)),
          h('div', { class: 'box', style: 'display:flex;align-items:center;gap:8px' }, h('span', { class: 'org', style: 'display:flex' }, svg('timer')), tl, tb, h('button', { class: 'wbtn', style: 'flex:none', onclick: () => Timer.reset() }, 'Reset')),
          h('div', { class: 'box', style: 'display:flex;gap:12px' }, h('div', { style: 'flex:none' }, h('div', { class: 'red b' }, d.toLocaleDateString('en', { month: 'long' })), h('div', { style: 'font-size:28px;font-weight:500' }, d.getDate()), h('div', { style: 'opacity:.65' }, d.toLocaleDateString('en', { weekday: 'long' }))), h('div', { style: 'flex:1' }, monthGrid(d))));
      } else if (islTab === 'notes') {
        put(body, ...(notifications.length ? notifications.slice(0, 4).map(noteRow) : [h('div', { class: 'box', style: 'text-align:center;opacity:.7' }, 'No notifications')]));
      } else if (islTab === 'clip') {
        put(body, ...(clips.length ? clips.map((c) => h('button', { class: 'box sel-t', style: 'border:0;text-align:left;color:inherit', title: 'Copy again', onclick: () => { navigator.clipboard && navigator.clipboard.writeText(c).catch(() => {}); } }, c)) : [h('div', { class: 'box', style: 'text-align:center;opacity:.7' }, 'Text you copy in an app shows up here.')]));
      } else {
        const out = h('div', { style: 'opacity:.8;min-height:34px', 'aria-live': 'polite' }, 'Type a command. This is a small helper that understands a few phrases.');
        const inp = h('input', { class: 'field', style: 'width:100%;height:34px;border-radius:999px;padding:0 14px', placeholder: 'Ask WacOS to do something', 'aria-label': 'Command' });
        put(body, h('form', { class: 'box', style: 'display:flex;flex-direction:column;gap:10px', onsubmit: (e) => { e.preventDefault(); if (inp.value.trim()) { out.textContent = assistant(inp.value); inp.value = ''; } } }, inp, out));
        setTimeout(() => inp.focus(), 50);
      }
    }
    sc.on('tick', tick); sc.on('notes', () => { if (islTab === 'notes') draw(); });
    tick(); draw();
  }

  // ----- Dock -----
  const dockEl = $('#dock');
  let dragApp = null;
  function stack(owner) {
    const files = FS.kids.find((k) => k.name === 'Downloads').kids, style = pref('stack', 'Fan'), r = owner.getBoundingClientRect();
    const open = (f) => () => { closePop(); f.kids ? WM.open('files', { path: ['Downloads', f.name] }) : openFile(f); };
    const all = h('button', { class: style === 'Fan' ? '' : style === 'Grid' ? 'item' : 'row', onclick: () => { closePop(); WM.open('files', { path: ['Downloads'] }); } }, ic('files', 'c1', 's'), h('span', { class: 'nm' }, 'Open in Files'));
    const kids = files.map((f, i) => { const [ico, c] = fileLook(f);
      return h('button', { class: style === 'Fan' ? '' : style === 'Grid' ? 'item' : 'row', style: style === 'Fan' ? `transform:translateX(${-(i + 1) * (i + 1) * 2}px) rotate(${-(i + 1) * 2.5}deg)` : '', onclick: open(f) }, ic(ico, c, 's'), h('span', { class: 'nm' }, f.name)); });
    const s = h('div', { class: 'stack glass soft panel ' + (style === 'Fan' ? 'fan' : style === 'Grid' ? 'grid2' : 'list'), style: `right:${Math.max(8, innerWidth - r.right - (style === 'Fan' ? 0 : 60))}px;bottom:${innerHeight - r.top + 10}px` }, style === 'Fan' ? [all, kids] : [kids, all]);
    if (!files.length) s.append(h('div', { class: 'mut', style: 'padding:8px' }, 'Downloads is empty'));
    showPop(s, owner);
  }
  // App folders in the Dock. A folder is the entry "folder:<id>" in the pinned list.
  const fid = (k) => (k.startsWith('folder:') ? k.slice(7) : null);
  function newFolder(apps, at) {
    const id = 'f' + Date.now().toString(36);
    state.folders[id] = { name: 'Folder', apps };
    state.pinned = state.pinned.filter((x) => !apps.includes(x));
    state.pinned.splice(Math.max(0, Math.min(at, state.pinned.length)), 0, 'folder:' + id);
    save(); drawDock();
    const b = dockEl.querySelector('[data-app="folder:' + id + '"]'); if (b) folderPop(b, id, true);
  }
  function intoFolder(id, appId) {
    Object.values(state.folders).forEach((f) => { f.apps = f.apps.filter((a) => a !== appId); });
    state.pinned = state.pinned.filter((x) => x !== appId);
    state.folders[id].apps.push(appId); tidyFolders(); save(); drawDock();
  }
  function outOfFolder(id, appId) {
    const f = state.folders[id]; f.apps = f.apps.filter((a) => a !== appId);
    state.pinned.splice(state.pinned.indexOf('folder:' + id) + 1, 0, appId); tidyFolders(); save(); closePop(); drawDock();
  }
  function ungroup(id) {
    const at = state.pinned.indexOf('folder:' + id);
    state.pinned.splice(at, 1, ...state.folders[id].apps); delete state.folders[id]; save(); closePop(); drawDock();
  }
  function tidyFolders() { Object.keys(state.folders).forEach((k) => { if (!state.folders[k].apps.length) { delete state.folders[k]; state.pinned = state.pinned.filter((x) => x !== 'folder:' + k); } }); }
  function folderPop(owner, id, rename) {
    const f = state.folders[id]; if (!f) return;
    const r = owner.getBoundingClientRect(), apps = f.apps.filter((a) => APPS[a] && isInstalled(a));
    const name = h('input', { class: 'fname', value: f.name, 'aria-label': 'Folder name', maxlength: 24, onchange: () => { f.name = name.value.trim() || 'Folder'; save(); drawDock(); }, onkeydown: (e) => { if (e.key === 'Enter') name.blur(); } });
    const p = h('div', { class: 'stack dfold glass soft panel', role: 'dialog', 'aria-label': f.name + ' folder', style: `left:${Math.max(8, Math.min(innerWidth - 308, r.left + r.width / 2 - 150))}px;bottom:${innerHeight - r.top + 12}px` }, name,
      h('div', { class: 'grid2', style: 'display:grid;grid-template-columns:repeat(3,88px);gap:6px' }, apps.map((a) => { const A = APPS[a];
        const b = h('button', { class: 'item', style: 'color:inherit', onclick: () => { closePop(); WM.open(a); },
          oncontextmenu: (e) => { e.preventDefault(); menuAt(e.clientX, e.clientY - 8, [['Open', () => WM.open(a)], ['Remove from Folder', () => outOfFolder(id, a)]]); } }, ic(A.icon, A.color), h('span', { class: 'nm' }, A.name), h('span', { class: 'out', role: 'button', tabindex: 0, 'aria-label': 'Remove ' + A.name + ' from folder', title: 'Remove from folder', onclick: (e) => { e.stopPropagation(); outOfFolder(id, a); } }, svg('minus')));
        return b; })),
      h('div', { class: 'mut xs', style: 'text-align:center;padding-top:6px' }, 'Drag a Dock icon onto another to make a folder.'));
    showPop(p, owner);
    if (rename) { name.focus(); name.select(); }
  }
  function drawDock() {
    const open = WM.list().map((w) => w.app).filter((id, i, a) => a.indexOf(id) === i);
    const pinned = state.pinned.filter((k) => (fid(k) ? state.folders[fid(k)] : APPS[k] && isInstalled(k)));
    const inFolder = Object.values(state.folders).flatMap((f) => f.apps);
    const extra = open.filter((id) => !pinned.includes(id) && !inFolder.includes(id) && !APPS[id].hidden);
    const dragProps = (key, b) => ({ 'data-app': key, draggable: state.dockLock ? null : 'true',
      ondragstart: (e) => { dragApp = key; dockEl.querySelectorAll('button').forEach((x) => x.style.setProperty('--s', 1)); e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', key); b().classList.add('drag'); },
      ondragend: (e) => { b().classList.remove('drag'); if (dragApp && !fid(key) && e.clientY < dockEl.getBoundingClientRect().top - 60 && state.pinned.includes(key)) { state.pinned = state.pinned.filter((x) => x !== key); save(); drawDock(); } dragApp = null; } });
    const lockItem = [state.dockLock ? 'Unlock Dock Position' : 'Lock Dock Position', () => { state.dockLock = !state.dockLock; save(); drawDock(); }];
    const folderBtn = (id) => { const f = state.folders[id], apps = f.apps.filter((a) => APPS[a] && isInstalled(a));
      const b = h('button', Object.assign({ 'aria-label': f.name + ' folder', 'aria-expanded': 'false', 'data-apps': apps.join(' '), class: apps.some((a) => open.includes(a)) ? 'run' : '', onclick: () => (popOwner === b ? closePop() : folderPop(b, id)),
        oncontextmenu: (e) => { e.preventDefault(); const r = b.getBoundingClientRect(); menuAt(r.left, r.top - 8, [['Open', () => folderPop(b, id)], ['Rename…', () => folderPop(b, id, true)], ['Ungroup', () => ungroup(id)], '-', lockItem]); } }, dragProps('folder:' + id, () => b)),
        h('span', { class: 'ic fold' }, apps.slice(0, 4).map((a) => ic(APPS[a].icon, APPS[a].color))), h('span', { class: 'tip' }, f.name));
      return b; };
    const btn = (label, icon, color, run, o) => h('button', Object.assign({ 'aria-label': label, onclick: run }, o || {}), ic(icon, color), h('span', { class: 'tip' }, label));
    const fileDrop = (fn) => ({ ondragover: (e) => { if (window.dragFile) { e.preventDefault(); e.currentTarget.classList.add('over'); } }, ondragleave: (e) => e.currentTarget.classList.remove('over'), ondrop: (e) => { e.preventDefault(); e.currentTarget.classList.remove('over'); if (window.dragFile) fn(window.dragFile); window.dragFile = null; } });
    const appBtn = (id) => { const a = APPS[id], isOpen = open.includes(id), isPinned = pinned.includes(id);
      const b = btn(a.name, a.icon, a.color, () => WM.open(id), Object.assign(fileDrop((d) => openFile(d.f)), dragProps(id, () => b), { class: isOpen ? 'run' : '',
        oncontextmenu: (e) => { e.preventDefault(); const r = b.getBoundingClientRect();
          menuAt(r.left, r.top - 8, [[isOpen ? 'Show Window' : 'Open', () => WM.open(id)], '-', isPinned ? ['Remove from Dock', () => { state.pinned = state.pinned.filter((x) => x !== id); save(); drawDock(); }] : ['Keep in Dock', () => { state.pinned.push(id); save(); drawDock(); }],
            ['New Folder with ' + a.name, () => { newFolder([id], state.pinned.indexOf(id)); }], ...Object.keys(state.folders).map((k) => ['Move to “' + state.folders[k].name + '”', () => intoFolder(k, id)]),
            lockItem, '-', ['Quit', isOpen ? () => WM.list().filter((w) => w.app === id).forEach(WM.close) : null]]); } }));
      return b; };
    const mins = state.minInDock ? WM.list().filter((w) => w.minimized) : [];
    const dl = btn('Downloads', 'down', 'c9', () => (popOwner === dl ? closePop() : stack(dl)), { 'data-id': 'downloads', 'aria-expanded': 'false' });
    const tr = btn(trash.length ? 'Trash (' + trash.length + ')' : 'Trash', 'trash', trash.length ? 'c0' : 'c9', () => WM.open('files', { path: ['@trash'] }), Object.assign(fileDrop((d) => trashFile(d.f, d.dir)), { 'data-id': 'trash',
      oncontextmenu: (e) => { e.preventDefault(); const r = tr.getBoundingClientRect(); menuAt(r.left - 60, r.top - 8, [['Open', () => WM.open('files', { path: ['@trash'] })], ['Empty Trash', trash.length ? () => { trash.length = 0; emit('trash'); } : null]]); } }));
    put(dockEl, ...[state.lpBtn ? btn('Applications', 'apps4', 'c6', launcher, { 'data-id': 'launchpad' }) : null, ...pinned.map((k) => (fid(k) ? folderBtn(fid(k)) : appBtn(k))),
      extra.length ? h('span', { class: 'dv' }) : null, ...extra.map(appBtn), h('span', { class: 'dv' }), dl,
      ...mins.map((w) => { const a = APPS[w.app]; return h('button', { 'aria-label': 'Restore ' + a.name, onclick: () => WM.focus(w) }, h('span', { class: 'thumb' }, ic(a.icon, a.color)), h('span', { class: 'tip' }, a.name)); }), tr].filter(Boolean));
  }
  dockEl.addEventListener('contextmenu', (e) => { if (e.target !== dockEl) return; e.preventDefault();
    menuAt(e.clientX, e.clientY - 8, [[state.magnify ? 'Turn Magnification Off' : 'Turn Magnification On', () => { state.magnify = !state.magnify; applyLook(); }], [state.dockHide ? 'Turn Hiding Off' : 'Turn Hiding On', () => { state.dockHide = !state.dockHide; applyLook(); }], [state.dockLock ? 'Unlock Dock Position' : 'Lock Dock Position', () => { state.dockLock = !state.dockLock; save(); drawDock(); }], '-', ['Dock Settings…', settings('Dock')]]); });
  // Reorder: drop a dragged icon anywhere on the Dock; it lands beside the nearest icon.
  dockEl.addEventListener('dragover', (e) => { if (dragApp) e.preventDefault(); });
  dockEl.addEventListener('drop', (e) => {
    if (!dragApp) return; e.preventDefault();
    let best = null, bd = 1e9, right = false;
    dockEl.querySelectorAll('button[data-app]').forEach((b) => { const r = b.getBoundingClientRect(), c = r.left + r.width / 2, d = Math.abs(e.clientX - c); if (b.dataset.app !== dragApp && state.pinned.includes(b.dataset.app) && d < bd) { bd = d; best = b.dataset.app; right = e.clientX > c; } });
    // Dropped on the middle of another icon: put the two in a folder, or add to the folder that is there.
    const hit = [...dockEl.querySelectorAll('button[data-app]')].find((b) => { const r = b.getBoundingClientRect(); return b.dataset.app !== dragApp && Math.abs(e.clientX - (r.left + r.width / 2)) < r.width * 0.22; });
    if (hit && !fid(dragApp) && APPS[dragApp]) {
      const app = dragApp; dragApp = null;
      if (fid(hit.dataset.app)) return intoFolder(fid(hit.dataset.app), app);
      if (state.pinned.includes(hit.dataset.app)) return newFolder([hit.dataset.app, app], state.pinned.indexOf(hit.dataset.app));
    }
    const list = state.pinned.filter((x) => x !== dragApp);
    list.splice(best ? list.indexOf(best) + (right ? 1 : 0) : list.length, 0, dragApp);
    state.pinned = list; dragApp = null; save(); drawDock();
  });
  // Magnify: the icon under the pointer grows most, its neighbours a little less.
  dockEl.addEventListener('pointermove', (e) => {
    if (!state.magnify || state.nomotion || e.pointerType === 'touch' || dragApp) return;
    const reach = state.dockSize * 3;
    dockEl.querySelectorAll('button').forEach((b) => { const r = b.getBoundingClientRect(), d = Math.abs(e.clientX - (r.left + r.width / 2)); b.style.setProperty('--s', (1 + (state.magAmount - 1) * Math.max(0, 1 - d / reach) ** 1.4).toFixed(3)); });
  });
  dockEl.addEventListener('pointerleave', () => { dockEl.querySelectorAll('button').forEach((b) => b.style.setProperty('--s', 1)); hideDock(); });
  // Auto-hide: the Dock slides away while a window is in front and returns at the bottom edge.
  function hideDock() { dockEl.classList.toggle('away', !!(state.dockHide && WM.front() && !WM.isOverview())); }
  addEventListener('pointermove', (e) => { if (state.dockHide && e.clientY > innerHeight - 4) dockEl.classList.remove('away'); });

  // ----- Applications panel (Launchpad) -----
  const CATS = { files: 'Utilities', text: 'Productivity', notes: 'Productivity', reminders: 'Productivity', calendar: 'Productivity', writer: 'Productivity', code: 'Productivity', photos: 'Creativity', photoeditor: 'Creativity', sketch: 'Creativity', browser: 'Internet', chat: 'Social', calc: 'Utilities', terminal: 'Utilities', monitor: 'Utilities', store: 'System', settings: 'System', shooter: 'Games' };
  let lpCat = 'All Apps';
  function launcher() {
    const full = pref('lpstyle', 'Panel') === 'Full screen';
    const grid = h('div', { class: 'lgrid' }), chips = h('div', { class: 'chips', role: 'group', 'aria-label': 'Categories' });
    const input = h('input', { 'aria-label': 'Search applications', placeholder: 'Applications', oninput: draw });
    function draw() {
      const q = input.value.toLowerCase(), apps = allApps(), cats = ['All Apps'].concat([...new Set(apps.map((a) => CATS[a.id] || 'Utilities'))].sort(), ['Windows', 'Android', 'Mac'].filter((p) => apps.some((a) => !a.system && PLATFORM[a.platform] === p)));
      if (!cats.includes(lpCat)) lpCat = 'All Apps';
      put(chips, ...cats.map((c) => h('button', { class: 'chip', 'aria-pressed': String(c === lpCat), onclick: () => { lpCat = c; draw(); } }, c)));
      const list = apps.filter((a) => a.name.toLowerCase().includes(q) && (q || lpCat === 'All Apps' || (CATS[a.id] || 'Utilities') === lpCat || (!a.system && PLATFORM[a.platform] === lpCat)));
      put(grid, ...list.map((a) => h('button', { class: 'item', style: 'color:inherit', onclick: () => { closePop(); WM.open(a.id); } }, ic(a.icon, a.color, 'l'), h('span', {}, a.name), tagFor(a.system ? null : a.platform))));
      if (!list.length) grid.append(h('div', { style: 'grid-column:1/-1;text-align:center;padding:30px' }, q ? 'No apps match "' + input.value + '"' : 'No apps in this category'));
    }
    const box = h('div', { class: 'lp glass panel' + (full ? ' full' : ''), role: 'dialog', 'aria-label': 'Applications' },
      h('div', { class: 'hd' }, svg('launch'), input, h('button', { class: 'pill round', title: full ? 'Show as a panel' : 'Show full screen', 'aria-label': full ? 'Show as a panel' : 'Show full screen', onclick: () => { setPref('lpstyle', full ? 'Panel' : 'Full screen'); launcher(); } }, svg('dots'))), chips, grid);
    const s = h('div', { class: 'scrim' + (full ? '' : ' clear'), onclick: (e) => { if (e.target === s || (full && (e.target === box || e.target === grid))) closePop(); } }, box);
    draw(); showPop(s); input.focus();
  }

  // ----- Search -----
  function spotlight() {
    const results = h('div', {}); let hits = [], sel = 0;
    const input = h('input', { 'aria-label': 'Search', placeholder: 'Spotlight Search' });
    const files = []; (function walk(d, path) { d.kids.forEach((f) => { files.push([f, path]); if (f.kids) walk(f, path.concat(f.name)); }); })(FS, []);
    function draw() {
      const q = input.value.trim().toLowerCase(); hits = [];
      if (q) {
        allApps().filter((a) => a.name.toLowerCase().includes(q)).forEach((a) => hits.push({ icon: a.icon, color: a.color, title: a.name, sub: 'Application', tag: a.system ? null : a.platform, run: () => WM.open(a.id) }));
        files.filter(([f]) => f.name.toLowerCase().includes(q)).forEach(([f, p]) => { const [i, c] = fileLook(f); hits.push({ icon: i, color: c, title: f.name, sub: (f.kids ? 'Folder in ' : 'File in ') + (p[p.length - 1] || 'Home'), run: () => f.kids ? WM.open('files', { path: p.concat(f.name) }) : openFile(f) }); });
        SETTINGS_ALL.filter(([n]) => n.toLowerCase().includes(q)).forEach(([n, i, c]) => hits.push({ icon: i, color: c, title: n, sub: 'System Settings', run: () => WM.open('settings', { pane: n }) }));
        if (/^[\d\s.+\-*/()]+$/.test(q) && /\d/.test(q) && /[+\-*/]/.test(q)) { try { const v = Function('"use strict";return (' + q + ')')(); if (isFinite(v)) hits.unshift({ icon: 'calc', color: 'c6', title: String(+v.toPrecision(10)), sub: 'Calculator', run: () => WM.open('calc') }); } catch (e) { /* not a sum */ } }
      }
      sel = Math.min(sel, Math.max(0, hits.length - 1));
      put(results, ...hits.slice(0, 8).map((x, i) => h('button', { class: 'row' + (i === sel ? ' on' : ''), style: 'padding:7px 10px;gap:12px', onclick: () => { closePop(); x.run(); } }, ic(x.icon, x.color, 's'), h('div', {}, h('div', { class: 'b' }, x.title), h('div', { class: 'sm', style: 'opacity:.75' }, x.sub)), h('span', { class: 'sp' }), tagFor(x.tag))));
      if (q && !hits.length) results.append(h('div', { class: 'mut', style: 'padding:12px' }, 'No results for "' + input.value + '"'));
    }
    input.addEventListener('input', () => { sel = 0; draw(); });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown') { sel = Math.min(sel + 1, Math.min(hits.length, 8) - 1); draw(); e.preventDefault(); }
      else if (e.key === 'ArrowUp') { sel = Math.max(sel - 1, 0); draw(); e.preventDefault(); }
      else if (e.key === 'Enter' && hits[sel]) { closePop(); hits[sel].run(); }
    });
    showPop(h('div', { class: 'spot glass panel' }, h('label', { style: 'display:flex;align-items:center;gap:12px;padding:8px 12px' }, svg('search'), input), results));
    input.focus();
  }

  // ----- Control Center -----
  const flip = (k) => () => { state[k] = !state[k]; applyLook(); };
  const go = (fn) => () => { closePop(); fn(); };
  // id: [name, icon, sub(), active(), run, more panel]
  const CC = {
    wifi: ['Wi-Fi', 'wifi', () => state.wifi ? pref('net', 'Home') : 'Off', () => state.wifi, flip('wifi'), wifiPanel],
    bt: ['Bluetooth', 'bt', () => state.bt ? 'On' : 'Off', () => state.bt, flip('bt'), btPanel],
    share: ['File', 'share', () => state.share ? 'Share on' : 'Share', () => state.share, flip('share')],
    focus: ['Focus', 'moon', () => state.focus ? 'On' : 'Off', () => state.focus, flip('focus')],
    night: ['Night Light', 'sunny', () => state.night ? 'On' : 'Off', () => state.night, flip('night')],
    mirror: ['Mirroring', 'mirror', null, () => false, go(() => dialog({ icon: 'mirror', color: 'c6', title: 'No displays found', text: 'Screen mirroring looks for nearby displays. There are none in this preview.' }))],
    record: ['Record', 'record', () => state.rec ? 'Stop' : 'Screen', () => state.rec, () => { closePop(); Extras.record(); }],
    stage: ['Stage', 'stage', () => 'Manager', () => state.stage, flip('stage')],
    shot: ['Capture', 'camera', () => 'Screen', () => false, go(() => Extras.shotBar())],
    standby: ['StandBy', 'standby', null, () => false, go(() => Extras.standBy())],
    dictate: ['Dictation', 'mic', () => Extras.dictating() ? 'Listening' : 'Off', () => Extras.dictating(), go(() => Extras.dictate())],
    phone: ['Phone', 'phone', () => state.phone.paired ? (state.phone.on ? 'Connected' : 'Paused') : 'Not paired', () => state.phone.paired && state.phone.on, go(() => WM.open('settings', { pane: 'Phone' }))],
    dark: ['Dark Mode', 'contrast', () => isDark() ? 'On' : 'Off', () => isDark(), () => { state.theme = isDark() ? 'light' : 'dark'; applyLook(); }, null, 'full'],
    note: ['Quick', 'note', () => 'Note', () => false, go(() => WM.open('notes'))],
    settings: ['System', 'gear', () => 'Settings', () => false, go(() => WM.open('settings'))],
    saver: ['Battery', 'batt', () => state.saver ? 'Saver on' : 'Saver off', () => state.saver, flip('saver')],
    timer: ['Timer', 'timer', () => Timer.on ? fmtClock(Timer.left) : null, () => Timer.on, () => (Timer.on ? Timer.stop() : Timer.start())],
    layers: ['App Layers', 'layers', () => ['win', 'and', 'mac'].filter((p) => running[p]).length + ' running', () => false, go(() => WM.open('settings', { pane: 'App Compatibility' }))],
    lock: ['Lock', 'lock', () => 'Screen', () => false, go(lock)],
    mute: ['Mute', 'mute', () => state.mute ? 'On' : 'Off', () => state.mute, flip('mute')],
    mission: ['Mission', 'grid', () => 'Control', () => false, go(() => WM.toggleOverview())],
    calc: ['Calculator', 'calc', null, () => false, go(() => WM.open('calc'))],
    hidedock: ['Hide Dock', 'down', () => state.dockHide ? 'On' : 'Off', () => state.dockHide, flip('dockHide')],
    media: ['Now Playing'], display: ['Display'], sound: ['Sound'],
  };
  const CC_NAMES = { shot: 'Screenshot', stage: 'Stage Manager', phone: 'Phone Notifications', share: 'File Share', note: 'Quick Note', settings: 'System Settings', saver: 'Battery Saver', lock: 'Lock Screen', mission: 'Mission Control' };
  const CC_ALL = Object.keys(CC).map((id) => [id, CC_NAMES[id] || CC[id][0]]);
  function controlCenter(owner) {
    let editing = false, dragId = null;
    const grid = h('div', { class: 'cc', role: 'group', 'aria-label': 'Control Center' }), add = h('div', { class: 'ccadd glass panel', hidden: true });
    const wrap = h('div', { style: 'display:contents' }, grid, add);
    const sc = showPop(wrap, owner), sub = popSub;
    const setCC = (list) => { state.cc = list; save(); draw(); };
    // Tile sizes: s = one column, w = two columns, l = two columns and two rows. The player is s or w.
    const fixed = (id) => id === 'display' || id === 'sound';
    const sizeOf = (id) => { const z = state.ccSize[id] || 's'; return id === 'media' && z === 'l' ? 'w' : z; };
    const dims = (id) => { const z = sizeOf(id); return id === 'media' ? [z === 'w' ? 2 : 1, 2] : fixed(id) ? [2, 1] : z === 'l' ? [2, 2] : z === 'w' ? [2, 1] : [1, 1]; };
    const setSize = (id, z) => { if (z === 's') delete state.ccSize[id]; else state.ccSize[id] = z; save(); draw(); };
    function sizer(id) {
      const b = h('button', { class: 'rz', 'aria-label': 'Resize ' + (CC_NAMES[id] || CC[id][0]) + '. Drag, or press to change size.', title: 'Drag to resize' }, svg('resize'));
      b.addEventListener('click', (e) => { if (e.detail === 0) setSize(id, id === 'media' ? (sizeOf(id) === 's' ? 'w' : 's') : { s: 'w', w: 'l', l: 's' }[sizeOf(id)]); });
      b.addEventListener('pointerdown', (e) => {
        e.preventDefault(); b.setPointerCapture(e.pointerId);
        const sx = e.clientX, sy = e.clientY, [c0, r0] = dims(id), hold = b.parentNode;
        const want = (ev) => { const dx = ev.clientX - sx, dy = ev.clientY - sy;
          if (Math.abs(dx) < 6 && Math.abs(dy) < 6) return id === 'media' ? (sizeOf(id) === 's' ? 'w' : 's') : { s: 'w', w: 'l', l: 's' }[sizeOf(id)];
          const cols = Math.max(1, Math.min(2, c0 + Math.round(dx / 110))), rows = Math.max(1, Math.min(2, r0 + Math.round(dy / 56)));
          return id === 'media' ? (cols === 2 ? 'w' : 's') : cols === 1 ? 's' : rows === 2 ? 'l' : 'w'; };
        const move = (ev) => { const dx = ev.clientX - sx, dy = ev.clientY - sy; hold.style.outline = Math.abs(dx) + Math.abs(dy) > 6 ? '2px dashed rgba(255,255,255,.7)' : ''; hold.style.outlineOffset = '2px'; hold.dataset.to = want(ev); };
        const up = (ev) => { b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up); b.removeEventListener('pointercancel', up); setSize(id, want(ev)); };
        b.addEventListener('pointermove', move); b.addEventListener('pointerup', up); b.addEventListener('pointercancel', up);
      });
      return b;
    }
    function tileFor(id) {
      const c = CC[id]; let el;
      if (id === 'media') el = h('div', { class: 'tile media glass sz-' + sizeOf(id) }, playerBox(sub));
      else if (id === 'display' || id === 'sound') { const key = id === 'display' ? 'brightness' : 'volume';
        el = h('div', { class: 'tile wide glass' }, h('div', { class: 'b' }, c[0]), h('div', { style: 'display:flex;align-items:center;gap:10px' }, svg(id === 'display' ? 'sun' : 'vol'), range(id === 'display' ? 30 : 0, 100, state[key], c[0], (v) => { state[key] = v; if (id === 'display') $('#dim').style.opacity = (100 - v) / 100 * 0.6; save(); }), svg(id === 'display' ? 'sunny' : 'vol')));
      } else { const subt = c[2] && c[2]();
        el = h('button', { class: 'tile glass sz-' + sizeOf(id) + ' ' + (c[6] || ''), 'aria-label': CC_NAMES[id] || c[0], 'aria-pressed': String(!!c[3]()), onclick: () => { if (editing) return; c[4](); if (pop === wrap) draw(); },
          oncontextmenu: (e) => { if (c[5] && !editing) { e.preventDefault(); c[5](owner); } } }, h('span', { class: 'dot' }, svg(c[1])), h('div', { class: 'tx' }, h('div', { class: 'b' }, c[0]), subt ? h('div', { class: 'mut xs', 'data-t': id === 'timer' ? '' : null }, subt) : null)); }
      if (editing) {
        el.draggable = true; el.style.cursor = 'grab';
        el.addEventListener('dragstart', (e) => { dragId = id; e.dataTransfer.setData('text/plain', id); });
        el.addEventListener('dragover', (e) => { if (dragId && dragId !== id) e.preventDefault(); });
        el.addEventListener('drop', (e) => { e.preventDefault(); const list = state.cc.filter((x) => x !== dragId); list.splice(list.indexOf(id), 0, dragId); dragId = null; setCC(list); });
        const [cs, rs] = dims(id);
        const hold = h('div', { class: 'hold', style: `grid-column:span ${cs};grid-row:span ${rs}` }, el, h('button', { class: 'rm', 'aria-label': 'Remove ' + (CC_NAMES[id] || c[0]), onclick: () => setCC(state.cc.filter((x) => x !== id)) }, svg('minus')), fixed(id) ? null : sizer(id));
        return hold;
      }
      return el;
    }
    function draw() {
      sub.end();
      put(grid, ...state.cc.filter((id) => CC[id]).map(tileFor),
        h('div', { style: 'grid-column:span 2;display:flex;justify-content:center;gap:8px' }, editing ? [h('button', { class: 'pill glass sm', onclick: () => { state.ccSize = {}; setCC(defaults.cc.slice()); } }, 'Reset to Default'), h('button', { class: 'pill pri sm', onclick: () => { editing = false; draw(); } }, 'Done')]
          : h('button', { class: 'pill glass sm', onclick: () => { editing = true; draw(); } }, 'Edit Controls')));
      add.hidden = !editing;
      if (editing) { const free = CC_ALL.filter(([id]) => !state.cc.includes(id));
        put(add, h('div', { class: 'b', style: 'font-size:15px' }, 'Edit Controls'), h('div', { class: 'mut sm' }, 'Drag a tile to move it. Drag its corner handle to resize it. Use the minus badge to remove it. Add more from here.'),
          free.length ? h('div', { style: 'display:grid;grid-template-columns:1fr 1fr;gap:8px' }, free.map(([id, n]) => h('button', { class: 'pill', style: 'justify-content:flex-start;height:34px', onclick: () => setCC(state.cc.concat(id)) }, svg('plus'), n))) : h('div', { class: 'mut' }, 'Every control is already in Control Center.')); }
      sub.on('timer', () => { const t = grid.querySelector('[data-t]'); if (t && Timer.on) t.textContent = fmtClock(Timer.left); else if (!editing && state.cc.includes('timer') && !!t !== Timer.on) draw(); });
    }
    sc.on('look', () => { if (pop === wrap) draw(); });
    draw();
  }

  // ----- desktop widgets -----
  const wscope = scope();
  const clockFace = (sc) => {
    const hh = h('i', { style: 'height:26%' }), mm = h('i', { style: 'height:38%' }), ss = h('i', { class: 's', style: 'height:42%' });
    const face = h('div', { class: 'face', role: 'img', 'aria-label': 'Analog clock' }, [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].map((n, i) => h('b', { style: `left:${50 + 39 * Math.sin(i * Math.PI / 6)}%;top:${50 - 39 * Math.cos(i * Math.PI / 6)}%` }, n)), hh, mm, ss, h('u'));
    const upd = () => { const d = new Date(), s = d.getSeconds(), m = d.getMinutes() + s / 60, hr = d.getHours() % 12 + m / 60; hh.style.transform = `rotate(${hr * 30}deg)`; mm.style.transform = `rotate(${m * 6}deg)`; ss.style.transform = `rotate(${s * 6}deg)`; };
    sc.on('tick', upd); upd(); return face;
  };
  const wopen = (id) => ({ onclick: () => WM.open(id), style: 'cursor:pointer' });
  const WIDGETS = {
    calendar: ['Calendar', 'Today’s date and the month.', 'sml', (z) => { const d = new Date();
      const left = h('div', { style: 'display:flex;flex-direction:column;justify-content:center;gap:6px;flex:1' }, h('div', { class: 'hd red' }, d.toLocaleDateString('en', { weekday: 'long' }).toUpperCase()), h('div', { class: 'big', style: z === 'l' ? 'font-size:64px' : '' }, d.getDate()), h('div', { class: 'sm', style: 'opacity:.8' }, d.toLocaleDateString('en', { month: 'long', year: 'numeric' })));
      return z === 's' ? left : h('div', { style: 'display:flex;gap:10px;flex:1;' + (z === 'l' ? 'flex-direction:column' : '') }, left, h('div', { style: 'flex:1.1;display:grid' }, monthGrid(d))); }],
    clock: ['Clock', 'An analog clock.', 'sml', (z, sc) => { const d = new Date();
      return z === 'm' ? h('div', { style: 'display:flex;gap:14px;flex:1;align-items:center' }, clockFace(sc), h('div', {}, h('div', { class: 'hd org' }, d.toLocaleDateString('en', { weekday: 'long' })), h('div', { style: 'font-size:17px;font-weight:600' }, d.toLocaleDateString('en', { day: 'numeric', month: 'long' })), h('div', { class: 'xs', style: 'opacity:.7' }, 'Local time'))) : clockFace(sc); }],
    digital: ['Digital Clock', 'The time in large digits.', 'sm', (z, sc) => { const t = h('div', { class: 'big', style: 'font-variant-numeric:tabular-nums;font-size:' + (z === 'm' ? 54 : 38) + 'px' }), d = h('div', { style: 'opacity:.8' });
      const u = () => { const n = new Date(); t.textContent = time(n).replace(/\s?[AP]M/, ''); d.textContent = n.toLocaleDateString('en', { weekday: 'short', day: 'numeric', month: 'short' }); }; sc.on('tick', u); u();
      return h('div', { style: 'flex:1;display:flex;flex-direction:column;justify-content:center;gap:6px' }, t, d); }],
    weather: ['Weather', 'Current conditions. Sample data in this preview.', 'sm', (z) => [h('div', { class: 'b' }, 'Sample City'), h('div', { class: 'big', style: 'margin-top:4px' }, '25°'), h('span', { class: 'sp' }),
      z === 'm' ? h('div', { style: 'display:flex;gap:18px' }, [['Now', 25], ['+1h', 26], ['+2h', 27], ['+3h', 26], ['+4h', 24]].map(([t, v]) => h('div', { style: 'text-align:center' }, h('div', { class: 'xs', style: 'opacity:.75' }, t), h('div', { class: 'b' }, v + '°'))))
        : [h('span', { style: 'color:#ffd60a;display:flex' }, svg('sunny')), h('div', { class: 'b sm' }, 'Clear'), h('div', { class: 'xs', style: 'opacity:.8' }, 'H:30°  L:15°')]]],
    timer: ['Timer', 'A countdown that also shows in the island.', 'sm', (z, sc) => { const t = h('div', { style: 'font-size:32px;text-align:center;font-variant-numeric:tabular-nums' }), b = h('button', { class: 'wbtn', onclick: () => (Timer.on ? Timer.stop() : Timer.start()) });
      const u = () => { t.textContent = fmtClock(Timer.left); b.textContent = Timer.on ? 'Pause' : 'Start'; }; sc.on('timer', u); u();
      return [h('div', { class: 'hd org', style: 'text-align:center;padding-top:8px' }, 'Timer'), h('span', { class: 'sp' }), t, h('span', { class: 'sp' }), h('div', { style: 'display:flex;gap:8px' }, b, h('button', { class: 'wbtn', onclick: () => Timer.reset() }, 'Reset'), z === 'm' ? [1, 5, 15].map((m) => h('button', { class: 'wbtn', onclick: () => Timer.set(m * 60) }, m + ' min')) : null)]; }],
    memory: ['Memory', 'How much memory the desktop and app layers use. Simulated.', 'sm', (z, sc) => { const a = h('div', { style: 'font-size:19px' }), b = h('div', { style: 'font-size:19px' }), bar = h('i');
      const u = () => { const m = memoryUsed(); a.textContent = fmtMem(m); b.textContent = ['win', 'and', 'mac'].filter((p) => running[p]).length + ' of 3'; bar.style.width = (m / 80) + '%'; }; ['wins', 'layers'].forEach((e) => sc.on(e, u)); u();
      return [h('div', { class: 'hd org' }, 'Memory'), h('div', { class: 'xs b', style: 'opacity:.7;margin-top:6px' }, 'Used of 8 GB'), a, h('div', { class: 'xs b', style: 'opacity:.7;margin-top:6px' }, 'App layers awake'), b, h('span', { class: 'sp' }), z === 'm' ? h('div', { class: 'bar' }, bar) : h('div', { class: 'xs', style: 'opacity:.6' }, 'Simulated')]; }],
    layers: ['App Layers', 'Which app layers are awake or asleep.', 'm', (z, sc) => { const box = h('div', { style: 'display:grid;grid-template-columns:1fr 1fr;gap:6px 14px;flex:1;align-content:center' });
      const u = () => put(box, ...[['lin', 'linux', 'c3'], ['win', 'win', 'c1'], ['and', 'android', 'c2'], ['mac', 'mac', 'c5']].map(([p, i, c]) => h('div', { style: 'display:flex;align-items:center;gap:8px' }, ic(i, c, 's'), h('div', {}, h('div', { class: 'b sm' }, PLATFORM[p]), h('div', { class: 'xs', style: 'opacity:.75' }, layerStatus(p)))))); sc.on('layers', u); u();
      return [h('div', { class: 'hd org' }, 'App Layers'), box]; }],
    music: ['Now Playing', 'The player, with its controls.', 'sm', (z, sc) => { const title = h('div', { class: 'b', style: 'white-space:nowrap;overflow:hidden;text-overflow:ellipsis' }), artist = h('div', { class: 'sm red', style: 'white-space:nowrap;overflow:hidden;text-overflow:ellipsis' }), cover = h('div', { class: 'cover', style: z === 'm' ? 'width:120px;height:120px;border-radius:12px' : 'width:40px;height:40px' }), fill = h('i', { style: 'background:#ff375f' }), t1 = h('span'), t2 = h('span'), pp = h('button', { 'aria-label': 'Play or pause', onclick: () => Media.toggle() });
      const u = () => { const c = Media.cur; title.textContent = c[0]; artist.textContent = c[1]; cover.className = 'cover k' + Media.i; fill.style.width = (Media.pos / c[2] * 100) + '%'; t1.textContent = fmtClock(Media.pos).replace(/^0/, ''); t2.textContent = '-' + fmtClock(c[2] - Media.pos).replace(/^0/, ''); put(pp, svg(Media.on ? 'pause' : 'play', 'f')); }; sc.on('media', u); u();
      const ctl = h('div', { class: 'ctl red' }, h('button', { 'aria-label': 'Previous track', onclick: () => Media.skip(-1) }, svg('prev', 'f')), pp, h('button', { 'aria-label': 'Next track', onclick: () => Media.skip(1) }, svg('next', 'f')));
      const prog = [h('div', { class: 'bar', style: 'height:3px;margin-top:8px' }, fill), h('div', { class: 'xs', style: 'display:flex;justify-content:space-between;opacity:.8;font-variant-numeric:tabular-nums;margin:3px 0' }, t1, t2)];
      return z === 'm' ? h('div', { style: 'display:flex;gap:12px;flex:1;min-width:0' }, cover, h('div', { style: 'flex:1;min-width:0;display:flex;flex-direction:column;padding-top:10px' }, h('div', { style: 'display:flex' }, h('div', { style: 'flex:1;min-width:0' }, title, artist), h('span', { class: 'red', style: 'display:flex' }, svg('music'))), prog, h('span', { class: 'sp' }), ctl))
        : [h('div', { style: 'display:flex;gap:8px;align-items:center' }, cover, h('span', { class: 'sp' }), h('span', { class: 'red', style: 'display:flex' }, svg('music'))), h('div', { style: 'margin-top:8px' }, title, artist), h('span', { class: 'sp' }), ctl]; }],
    reminders: ['Reminders', 'Your open reminders.', 'sml', (z, sc) => { const box = h('div', Object.assign({ }, wopen('reminders')));
      const u = () => { const open = state.reminders.filter((r) => !r.done); put(box, h('div', { style: 'display:flex' }, h('span', { class: 'hd org' }, 'Reminders'), h('span', { class: 'sp' }), h('span', { class: 'b' }, open.length)), ...open.slice(0, z === 's' ? 3 : z === 'm' ? 4 : 10).map((r) => h('div', { class: 'sm', style: 'display:flex;gap:6px;margin-top:6px;align-items:flex-start' }, h('span', { style: 'width:12px;height:12px;border-radius:50%;box-shadow:inset 0 0 0 1.5px currentColor;flex:none;margin-top:2px;opacity:.7' }), h('span', { style: 'overflow:hidden;text-overflow:ellipsis;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical' }, r.t))), open.length ? null : h('div', { class: 'sm', style: 'opacity:.7;margin-top:8px' }, 'All done')); };
      sc.on('reminders', u); u(); box.style.cssText = 'cursor:pointer;flex:1'; return box; }],
    notes: ['Notes', 'The start of your note.', 'sm', (z, sc) => { const text = h('div', { class: 'sm', style: 'margin-top:6px;white-space:pre-wrap;overflow:hidden;max-height:96px' });
      const u = () => { text.textContent = state.notes.slice(0, 160); }; sc.on('notetext', u); u();
      return h('div', Object.assign({}, wopen('notes')), h('div', { class: 'hd', style: 'color:#ffd60a' }, 'Notes'), text); }],
    battery: ['Battery', 'Battery level. A sample figure in this preview.', 's', () => [h('div', { class: 'hd', style: 'color:#30d158' }, 'Battery'), h('span', { class: 'sp' }), h('div', { class: 'ring', style: `--p:${BATT}%;width:64px;height:64px;align-self:center` }, h('span', { style: 'width:54px;height:54px;background:#2a2a2e;color:#fff' }, svg('mac'))), h('span', { class: 'sp' }), h('div', { class: 'b', style: 'text-align:center' }, BATT + '%')]],
    world: ['World Clock', 'The time in other cities.', 'sm', (z, sc) => { const zones = [['London', 'Europe/London'], ['New York', 'America/New_York'], ['Tokyo', 'Asia/Tokyo'], ['Sydney', 'Australia/Sydney']].slice(0, z === 'm' ? 4 : 3), box = h('div', { style: z === 'm' ? 'display:grid;grid-template-columns:1fr 1fr;gap:8px 16px' : 'display:flex;flex-direction:column;gap:6px' });
      const u = () => put(box, ...zones.map(([n, tz]) => h('div', { style: 'display:flex' }, h('span', { class: 'sm' }, n), h('span', { class: 'sp' }), h('span', { class: 'b sm' }, time(new Date(), { timeZone: tz }))))); sc.on('tick', u); u();
      return [h('div', { class: 'hd org', style: 'margin-bottom:8px' }, 'World Clock'), box]; }],
    system: ['System', 'Processor, memory and network. Simulated.', 's', (z, sc) => { const rows = ['CPU', 'RAM', 'Net'].map((n) => [n, h('span', { class: 'b' })]);
      const u = () => { rows[0][1].textContent = Stats.cpu + '%'; rows[1][1].textContent = Math.round(memoryUsed() / 80) + '%'; rows[2][1].textContent = Stats.net + ' KB/s'; }; sc.on('tick', u); u();
      return [h('div', { class: 'hd org', style: 'margin-bottom:6px' }, 'System'), rows.map(([n, v]) => h('div', { style: 'display:flex;padding:5px 0' }, n, h('span', { class: 'sp' }), v)), h('span', { class: 'sp' }), h('div', { class: 'xs', style: 'opacity:.6' }, 'Simulated')]; }],
  };
  const SIZES = { s: 'Small', m: 'Medium', l: 'Large' };
  function widgetEl(wd, sc) { const def = WIDGETS[wd.k]; return h('div', { class: 'wd glass ' + wd.s + ' ' + wd.k, 'aria-label': def[0] + ' widget' }, def[3](wd.s, sc)); }
  function drawWidgets() {
    wscope.end();
    const box = $('#widgets'); box.hidden = !state.widgetsOn;
    if (!state.widgetsOn) { put(box); return; }
    let from = -1;
    put(box, ...state.widgets.filter((w) => WIDGETS[w.k]).map((wd, i) => {
      const el = widgetEl(wd, wscope), def = WIDGETS[wd.k];
      el.draggable = true;
      el.addEventListener('dragstart', (e) => { from = i; e.dataTransfer.setData('text/plain', 'widget'); });
      el.addEventListener('dragover', (e) => { if (from >= 0 && from !== i) { e.preventDefault(); el.classList.add('dragover'); } });
      el.addEventListener('dragleave', () => el.classList.remove('dragover'));
      el.addEventListener('drop', (e) => { e.preventDefault(); const list = state.widgets.slice(), [m] = list.splice(from, 1); list.splice(i, 0, m); state.widgets = list; from = -1; save(); drawWidgets(); });
      el.addEventListener('contextmenu', (e) => { e.preventDefault();
        menuAt(e.clientX, e.clientY, def[2].split('').map((z) => [SIZES[z], () => { wd.s = z; save(); drawWidgets(); }, wd.s === z]).concat(['-', ['Remove Widget', () => { state.widgets.splice(state.widgets.indexOf(wd), 1); save(); drawWidgets(); }], ['Edit Widgets…', editWidgets]])); });
      return el; }));
  }
  function editWidgets() {
    let kind = 'clock';
    const kinds = h('div', { class: 'kinds' }), det = h('div', { class: 'det' });
    const box = h('div', { class: 'wgal glass panel', role: 'dialog', 'aria-label': 'Widgets' }, h('div', { style: 'flex:1.15;display:flex;flex-direction:column;min-width:0' }, h('div', { class: 'b', style: 'font-size:19px;padding:18px 22px 0' }, 'Widgets'), kinds), det);
    const s = h('div', { class: 'scrim clear', onclick: (e) => { if (e.target === s) closePop(); } }, box);
    showPop(s); const sub = popSub;
    function draw() {
      sub.end(); const def = WIDGETS[kind];
      put(kinds, ...Object.keys(WIDGETS).map((k) => h('button', { class: 'row' + (k === kind ? ' on' : ''), style: 'height:30px;border-radius:8px', onclick: () => { kind = k; draw(); } }, WIDGETS[k][0])));
      put(det, h('div', {}, h('div', { class: 'b', style: 'font-size:19px' }, def[0]), h('div', { class: 'mut sm' }, def[1])),
        h('div', { class: 'prev' }, def[2].split('').map((z) => h('button', { 'aria-label': 'Add ' + SIZES[z] + ' ' + def[0] + ' widget', onclick: () => { state.widgetsOn = true; state.widgets.push({ k: kind, s: z }); save(); drawWidgets(); notify('grid', 'c6', 'Widgets', def[0] + ' added', 'It is at the end of the widget column.'); } }, (() => { const el = widgetEl({ k: kind, s: z === 'l' ? 'm' : z }, sub); el.classList.remove('glass'); return el; })(), '+ ' + SIZES[z]))),
        h('span', { class: 'sp' }), h('div', { class: 'mut sm' }, 'Click a size to add it.', h('br'), 'Drag widgets on the desktop to move them.', h('br'), 'Right-click a widget to resize or remove it.'),
        h('div', { style: 'display:flex;gap:8px;justify-content:flex-end' }, h('button', { class: 'pill', onclick: () => { state.widgetsOn = !state.widgetsOn; applyLook(); draw(); } }, state.widgetsOn ? 'Hide Widgets' : 'Show Widgets'), h('button', { class: 'pill pri', onclick: closePop }, 'Done')));
    }
    draw();
  }

  // ----- desktop context menu and keys -----
  $('#wall').addEventListener('contextmenu', (e) => { e.preventDefault();
    menuAt(e.clientX, e.clientY, [['New Note', () => WM.open('notes')], ['Edit Widgets…', editWidgets], ['Change Wallpaper…', settings('Wallpaper')], '-', ['Mission Control', WM.toggleOverview]]); });
  $('#wall').addEventListener('click', () => { if (WM.isOverview()) WM.toggleOverview(); });
  addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { if (pop) closePop(); else if (WM.isOverview()) WM.toggleOverview(); }
    if (e.code === 'Space' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); spotlight(); }
    if (e.key === 'F3') { e.preventDefault(); WM.toggleOverview(); }
    if (e.key === 'F4') { e.preventDefault(); launcher(); }
  });

  ['focus', 'look'].forEach((e) => on(e, drawMenuBar));
  addEventListener('resize', fitBar);
  ['wins', 'apps', 'trash', 'look'].forEach((e) => on(e, drawDock));
  on('look', drawWidgets);
  on('tick', tickBar); on('tick', () => { if (state.rec) drawIsland(); });
  ['timer', 'media'].forEach((e) => on(e, drawIsland));
  on('wins', () => { os.classList.toggle('maxed', WM.list().some((w) => w.restore && !w.minimized)); hideDock(); });
  on('look', hideDock);
  applyLook(); boot();
  const setRec = (v) => { state.rec = v; recAt = Date.now(); drawMenuBar(); };
  return { lock, boot, launcher, spotlight, menuAt, editWidgets, CC_ALL, closePop, showPop, setRec, clockFace, monthGrid, drawDock };
})();
