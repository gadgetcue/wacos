// System Settings. The sidebar follows the grouping of Mac system settings.
// Rows marked "real" change the preview; the rest are saved choices only.
const SETTINGS_GROUPS = [
  [['Wi-Fi', 'wifi', 'c1'], ['Bluetooth', 'bt', 'c1'], ['Network', 'web', 'c1'], ['Battery', 'batt', 'c2']],
  [['General', 'settings', 'c9'], ['Accessibility', 'user', 'c1'], ['Appearance', 'sun', 'c6'], ['Control Center', 'cc', 'c9'], ['Desktop & Dock', 'display', 'c6'], ['Displays', 'sun', 'c1'], ['Wallpaper', 'image', 'c7']],
  [['Notifications', 'bell', 'c4'], ['Sound', 'vol', 'c4'], ['Focus', 'moon', 'c5']],
  [['Lock Screen', 'lock', 'c6'], ['Privacy & Security', 'shield', 'c1'], ['Users & Groups', 'user', 'c9']],
  [['App Compatibility', 'linux', 'c3']],
];
const pref = (k, d) => (k in state.prefs ? state.prefs[k] : d);
const setPref = (k, v) => { state.prefs[k] = v; save(); };

app('settings', { name: 'System Settings', icon: 'settings', color: 'c9', w: 800, h: 540, chrome: 'none', render(win, args) {
  let pane = args.pane || 'Appearance', query = '';
  const search = h('input', { class: 'field', placeholder: 'Search', 'aria-label': 'Search settings', style: 'width:100%;margin-bottom:6px', oninput: () => { query = search.value.toLowerCase(); drawSide(); } });
  const list = h('div', { class: 'scroll', style: 'display:flex;flex-direction:column;gap:2px' });
  const side = h('div', { class: 'side', 'data-drag': true, style: 'width:220px' }, search, list);
  const main = h('div', { class: 'main', style: 'padding:14px 24px 20px;gap:14px' });
  win.body.append(side, main);

  // Row builders
  const row = (t, d, ctl) => h('div', { class: 'srow' }, h('div', { style: 'flex:1;min-width:0' }, h('div', { class: 'b' }, t), d ? h('div', { class: 'mut sm' }, d) : null), ctl);
  const group = (...rows) => h('div', { class: 'card', style: 'padding:2px 16px' }, rows);
  const tog = (t, d, key, def) => row(t, d, toggle(pref(key, def), t, (v) => setPref(key, v)));
  const real = (t, d, key, after) => row(t, d, toggle(state[key], t, (v) => { state[key] = v; applyLook(); after && after(); }));
  const val = (t, v) => row(t, '', h('span', { class: 'mut' }, v));
  const pick = (t, d, key, opts) => { const s = h('select', { class: 'field', 'aria-label': t, onchange: () => setPref(key, s.value) }, opts.map((o) => h('option', { selected: pref(key, opts[0]) === o }, o))); return row(t, d, s); };
  const slide = (t, key, min, max) => row(t, '', h('input', { type: 'range', min, max, value: state[key], 'aria-label': t, style: 'max-width:220px', oninput: (e) => { state[key] = +e.target.value; applyLook(); } }));
  const seg = (opts, cur, choose) => h('div', { style: 'display:flex;gap:6px;flex-wrap:wrap' }, opts.map(([v, l]) => h('button', { class: 'pill' + (v === cur ? ' pri' : ''), 'aria-pressed': String(v === cur), onclick: () => choose(v) }, l)));
  const set = (k, v) => { state[k] = v; applyLook(); draw(); };
  const note = (t) => h('div', { class: 'mut sm' }, t);
  const dev = (i, n, s) => h('div', { class: 'srow' }, svg(i), h('span', { style: 'flex:1' }, n), h('span', { class: 'mut' }, s));

  const panes = {
    'Wi-Fi': () => [group(real('Wi-Fi', state.wifi ? 'Connected to Home' : 'Off', 'wifi', draw)),
      state.wifi ? group(dev('wifi', 'Home', 'Connected'), dev('lock', 'Office', 'Secured'), dev('wifi', 'Cafe Guest', 'Open')) : null, note('Network names are examples.')],
    'Bluetooth': () => [group(real('Bluetooth', state.bt ? 'On' : 'Off', 'bt', draw)),
      state.bt ? group(dev('bt', 'Keyboard', 'Connected'), dev('vol', 'Headphones', 'Not connected')) : null, note('Devices are examples.')],
    'Network': () => [group(dev('wifi', 'Wi-Fi', state.wifi ? 'Connected' : 'Off'), dev('web', 'Ethernet', 'Not connected')), group(tog('VPN', '', 'vpn', false), tog('Firewall', 'Blocks unwanted incoming connections.', 'firewall', true))],
    'Battery': () => [group(val('Charge', '86%'), val('Battery health', 'Normal')), group(pick('Low Power Mode', 'Also puts idle app layers to sleep sooner.', 'lowpower', ['Never', 'Only on Battery', 'Always']), tog('Show percentage in menu bar', '', 'battpct', false)), note('Battery figures are examples.')],
    'General': () => [
      h('div', { class: 'card', style: 'display:flex;flex-direction:column;align-items:center;gap:6px;padding:22px' }, svg('logo', 'biglogo'), h('div', { class: 'b', style: 'font-size:20px' }, 'WacOS'), h('div', { class: 'mut' }, 'Web preview of the design')),
      group(val('Software Update', 'WacOS is up to date'), val('Storage', '92 GB of 240 GB used'), pick('Language', '', 'lang', ['English']), tog('Set date and time automatically', '', 'autotime', true)),
      note('This page shows how the desktop is meant to look and behave. Apps here are simple stand-ins, and no real Windows, Android or Mac software runs in it. Storage is an example figure.')],
    'Accessibility': () => [group(real('Reduce motion', 'Turns off window and panel animations.', 'nomotion'), real('Reduce transparency', 'Uses solid panels in place of glass.', 'noglass'), tog('Increase contrast', '', 'contrast', false), pick('Pointer size', '', 'pointer', ['Normal', 'Large']))],
    'Appearance': () => [group(
      row('Appearance', 'Auto follows your device.', seg([['light', 'Light'], ['dark', 'Dark'], ['auto', 'Auto']], state.theme, (v) => set('theme', v))),
      row('Accent color', '', h('div', { style: 'display:flex;gap:10px' }, ACCENTS.map((c, i) => h('button', { 'aria-label': 'Accent ' + (i + 1), 'aria-pressed': String(i === state.accent), style: `width:24px;height:24px;border-radius:50%;border:0;background:${c[0]};${i === state.accent ? 'box-shadow:0 0 0 2px var(--solid),0 0 0 4px ' + c[0] : ''}`, onclick: () => set('accent', i) })))),
      real('Reduce transparency', 'Tones the glass down to solid panels.', 'noglass'),
      pick('Sidebar icon size', '', 'sidebaricons', ['Medium', 'Small', 'Large']), pick('Show scroll bars', '', 'scrollbars', ['Automatically', 'When scrolling', 'Always']))],
    'Control Center': () => [group(...['Wi-Fi', 'Bluetooth', 'Focus', 'Sound', 'Display'].map((m) => pick(m, '', 'cc-' + m, ['Show in Control Center', 'Also Show in Menu Bar']))), note('Open Control Center from the switches icon at the right of the menu bar.')],
    'Desktop & Dock': () => [group(
      row('Size', '', h('input', { type: 'range', min: 36, max: 68, value: state.dockSize, 'aria-label': 'Dock size', style: 'max-width:220px', oninput: (e) => { state.dockSize = +e.target.value; applyLook(); } })),
      real('Magnification', 'Icons grow when you point at them.', 'magnify'),
      pick('Minimize windows using', '', 'mineffect', ['Scale Effect']), tog('Show suggested and recent apps in Dock', '', 'recents', true)),
      group(tog('Show widgets on desktop', '', 'widgets', true), pick('Click wallpaper to reveal desktop', '', 'reveal', ['Only in Overview', 'Always']))],
    'Displays': () => [group(slide('Brightness', 'brightness', 30, 100), real('Night Shift', 'Warms the colors of the screen.', 'night'), pick('Resolution', '', 'res', ['Default', 'More Space', 'Larger Text']))],
    'Wallpaper': () => [h('div', { class: 'card' }, h('div', { style: 'display:flex;gap:14px;flex-wrap:wrap' }, ['Dusk dunes', 'Aurora', 'Lilac night'].map((n, i) =>
      h('button', { style: 'border:0;background:none;padding:0;text-align:center', 'aria-pressed': String(i === state.wallpaper), onclick: () => set('wallpaper', i) }, h('div', { class: 'wall w' + i, style: `position:relative;width:150px;height:94px;border-radius:14px;filter:none;${i === state.wallpaper ? 'box-shadow:0 0 0 3px var(--acc)' : ''}` }), h('div', { style: 'margin-top:6px' }, n)))))],
    'Notifications': () => [group(pick('Show previews', '', 'previews', ['Always', 'When Unlocked', 'Never']), tog('Allow notifications when the screen is locked', '', 'locknotes', true)), group(...['App Store', 'Calendar', 'Chat', 'System'].map((a) => tog(a, 'Banners, sounds', 'note-' + a, true)))],
    'Sound': () => [group(slide('Output volume', 'volume', 0, 100), tog('Mute', '', 'mute', false), pick('Alert sound', '', 'alert', ['Chime', 'Tap', 'Drop']), tog('Play sound on startup', '', 'startsound', true)), note('The preview does not play sound.')],
    'Focus': () => [group(real('Do Not Disturb', 'Hides notification banners while it is on. They still collect in Notification Center.', 'focus')), group(val('Sleep', 'Off'), val('Work', 'Off'))],
    'Lock Screen': () => [group(pick('Require password after sleep', '', 'lockafter', ['Immediately', 'After 5 minutes', 'After 1 hour']), tog('Show large clock', '', 'bigclock', true)), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => Shell.lock() }, svg('lock'), 'Lock Screen Now')],
    'Privacy & Security': () => [group(tog('Location Services', '', 'location', false), pick('Allow applications from', '', 'gatekeeper', ['App Store and Known Developers', 'App Store'])), group(tog('Keep Windows and Android apps in a sandbox', 'They can only reach the folders you share with them.', 'sandbox', true))],
    'Users & Groups': () => [group(h('div', { class: 'srow' }, h('span', { class: 'ic c9 s' }, svg('user')), h('div', { style: 'flex:1' }, h('div', { class: 'b' }, '[Your name]'), h('div', { class: 'mut sm' }, 'Admin'))), tog('Guest User', 'Lets someone use this computer without an account.', 'guest', false))],
    'App Compatibility': () => [
      h('p', { class: 'mut', style: 'font-size:14px' }, 'Each layer starts when you open an app that needs it and goes to sleep when you close the last one.'),
      group(...[['lin', 'linux', 'c3', 'Linux apps', 'Built in, always available.'], ['win', 'win', 'c1', 'Windows apps and games', 'Opens .exe files. Kernel anti-cheat games are not supported.'], ['and', 'android', 'c2', 'Android apps', 'Opens .apk files in their own windows.'], ['mac', 'mac', 'c5', 'Mac apps', 'Opens .dmg files. Simpler apps work today.']].map(([p, i, c, t, d]) =>
        h('div', { class: 'srow' }, ic(i, c), h('div', { style: 'flex:1;min-width:0' }, h('div', { class: 'b' }, t, p === 'mac' ? [' ', h('span', { class: 'tag t-warn' }, 'Experimental')] : null), h('div', { class: 'mut sm' }, d)), h('span', { class: 'mut' }, layerStatus(p)),
          p === 'lin' ? null : toggle(state.layers[p], t, (v) => { state.layers[p] = v; if (!v) { running[p] = false; WM.list().filter((w) => APPS[w.app].platform === p).forEach(WM.close); } save(); emit('layers'); })))),
      group(pick('Put idle layers to sleep after', 'In this preview it is always 8 seconds.', 'idle', ['10 minutes', '5 minutes', '30 minutes']), tog('Show a platform label on app windows', '', 'labels', true))],
  };
  function drawSide() {
    list.replaceChildren(...SETTINGS_GROUPS.map((g) => {
      const items = g.filter(([n]) => n.toLowerCase().includes(query));
      return items.length ? h('div', { style: 'display:flex;flex-direction:column;gap:2px;margin-bottom:8px' }, items.map(([n, i, c]) =>
        h('button', { class: 'row' + (n === pane ? ' on' : ''), style: 'padding:4px 8px', onclick: () => { pane = n; draw(); } }, h('span', { class: 'ic ' + c, style: 'width:22px;height:22px;border-radius:6px;box-shadow:none' }, svg(i)), n))) : null;
    }));
  }
  function draw() {
    drawSide();
    main.replaceChildren(h('h1', { 'data-drag': true, style: 'font-size:22px;padding:6px 0' }, pane), ...panes[pane]().filter(Boolean));
    main.scrollTop = 0;
  }
  on('layers', draw); win.cleanup.push(() => off('layers', draw));
  win.onargs = (a) => { if (a && a.pane) { pane = a.pane; draw(); } };
  draw();
} });
