// System Settings. The sidebar is grouped under section headers like MacDock Settings.
// Rows that change the preview are real; the rest are saved choices only.
const SETTINGS_GROUPS = [
  ['WacOS', [['General', 'gear', 'c9'], ['Appearance', 'contrast', 'c6']]],
  ['Desktop & Dock', [['Dock', 'display', 'c1'], ['Windows', 'windows_', 'c1'], ['Stage Manager', 'stage', 'c6'], ['Launchpad', 'apps4', 'c5'], ['Widgets', 'grid', 'c2']]],
  ['Wallpaper & Lock Screen', [['Wallpaper', 'image', 'c7'], ['Lock Screen', 'lock', 'c6'], ['StandBy', 'standby', 'c8']]],
  ['Menu Bar & Island', [['Menu Bar', 'mac', 'c9'], ['Control Center', 'cc', 'c9'], ['Dynamic Island', 'minus', 'c6'], ['Now Playing', 'music', 'c4'], ['Notifications', 'bell', 'c4'], ['Focus', 'moon', 'c5']]],
  ['Apps', [['App Compatibility', 'layers', 'c3']]],
  ['System', [['Phone', 'phone', 'c2'], ['Keyboard & Dictation', 'mic', 'c5'], ['Screenshots', 'camera', 'c9'], ['Wi-Fi', 'wifi', 'c1'], ['Bluetooth', 'bt', 'c1'], ['Network', 'web', 'c1'], ['Battery', 'batt', 'c2'], ['Displays', 'sun', 'c1'], ['Sound', 'vol', 'c4'], ['Accessibility', 'user', 'c1'], ['Privacy & Security', 'shield', 'c1'], ['Users & Groups', 'user', 'c9']]],
];
const SETTINGS_ALL = SETTINGS_GROUPS.flatMap((g) => g[1]);
const pref = (k, d) => (k in state.prefs ? state.prefs[k] : d);
const setPref = (k, v) => { state.prefs[k] = v; save(); };

app('settings', { name: 'System Settings', icon: 'gear', color: 'c9', w: 860, h: 580, chrome: 'none', render(win, args) {
  let pane = args.pane || 'Appearance', query = '', past = [], ahead = [];
  const search = h('input', { class: 'field', placeholder: 'Search', 'aria-label': 'Search settings', style: 'width:100%;margin-bottom:6px;flex:none', oninput: () => { query = search.value.toLowerCase(); drawSide(); } });
  const list = h('div', { class: 'scroll', style: 'display:flex;flex-direction:column' });
  const prof = h('button', { class: 'row prof', style: 'gap:10px;flex:none', onclick: () => goto('Users & Groups') }, h('span', { class: 'ava', style: 'width:32px;height:32px;border-radius:50%;background:linear-gradient(180deg,#ffb457,#e06a00);display:grid;place-items:center;color:#fff;flex:none' }, svg('user')), h('div', {}, h('div', { class: 'b' }, '[Your name]'), h('div', { class: 'xs', style: 'opacity:.7' }, 'WacOS account')));
  const side = h('div', { class: 'side', 'data-drag': true, style: 'width:224px' }, search, prof, list);
  const main = h('div', { class: 'main', style: 'padding:10px 22px 20px;gap:6px' });
  win.body.append(side, main);
  const goto = (p) => { if (p === pane) return; past.push(pane); ahead = []; pane = p; draw(); };

  // Row builders
  const row = (t, d, ctl) => h('div', { class: 'srow' }, h('div', { style: 'flex:1;min-width:0' }, h('div', {}, t), d ? h('div', { class: 'mut sm' }, d) : null), ctl);
  const group = (...rows) => h('div', { class: 'grp' }, rows);
  const sec = (t) => h('div', { class: 'sec' }, t);
  const tog = (t, d, key, def) => row(t, d, toggle(pref(key, def), t, (v) => setPref(key, v)));
  const real = (t, d, key, after) => row(t, d, toggle(state[key], t, (v) => { state[key] = v; applyLook(); after && after(); }));
  const val = (t, v) => row(t, '', h('span', { class: 'mut' }, v));
  const pick = (t, d, key, opts) => { const s = h('select', { class: 'field', 'aria-label': t, onchange: () => setPref(key, s.value) }, opts.map((o) => h('option', { selected: pref(key, opts[0]) === o }, o))); return row(t, d, s); };
  const slide = (t, key, min, max) => row(t, '', range(min, max, state[key], t, (v) => { state[key] = v; applyLook(); }, 'max-width:220px'));
  const seg = (opts, cur, choose) => h('div', { style: 'display:flex;gap:6px;flex-wrap:wrap' }, opts.map(([v, l]) => h('button', { class: 'pill' + (v === cur ? ' pri' : ''), 'aria-pressed': String(v === cur), onclick: () => choose(v) }, l)));
  const set = (k, v) => { state[k] = v; applyLook(); draw(); };
  const note = (t) => h('div', { class: 'mut sm', style: 'padding:2px 2px 0' }, t);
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
    'Appearance': () => [sec('Appearance'), group(
      row('Theme', 'Auto follows your device.', seg([['light', 'Light'], ['dark', 'Dark'], ['auto', 'Auto']], state.theme, (v) => set('theme', v))),
      row('Accent color', '', h('div', { style: 'display:flex;gap:9px' }, ACCENTS.map((c, i) => h('button', { 'aria-label': 'Accent ' + (i + 1), 'aria-pressed': String(i === state.accent), style: `width:20px;height:20px;border-radius:50%;border:0;background:${c};${i === state.accent ? 'box-shadow:0 0 0 2px var(--solid),0 0 0 4px ' + c : ''}`, onclick: () => set('accent', i) }))))),
      sec('Liquid Glass'), group(
      row('Clear to Tinted', 'Clear lets more of the wallpaper through. Tinted is easier to read.', h('div', { style: 'display:flex;align-items:center;gap:8px' }, h('span', { class: 'mut sm' }, 'Clear'), range(0, 100, state.tint, 'Clear to Tinted', (v) => { state.tint = v; applyLook(); }, 'width:170px'), h('span', { class: 'mut sm' }, 'Tinted'))),
      real('Edge bending', Glass.supported ? 'Bends what is behind the glass near its edges, like a lens.' : 'Needs Chrome or Edge. This browser shows the glass without bending.', 'lens'),
      real('Glass rim', 'A bright line along the top and bottom edges.', 'rim'),
      row('Remove grain', 'Takes away the fine grain in the glass.', toggle(!state.grain, 'Remove grain', (v) => { state.grain = !v; applyLook(); })),
      real('Glass in app windows', 'Lets the wallpaper show softly through windows.', 'winglass'),
      real('Reduce transparency', 'Turns the glass into solid panels.', 'noglass')),
      sec('Windows'), group(pick('Sidebar icon size', '', 'sidebaricons', ['Medium', 'Small', 'Large']), pick('Show scroll bars', '', 'scrollbars', ['Automatically', 'When scrolling', 'Always']))],
    'Control Center': () => [sec('Controls'), group(...Shell.CC_ALL.map(([id, n]) => row(n, '', toggle(state.cc.includes(id), n, (v) => { state.cc = v ? state.cc.concat(id) : state.cc.filter((x) => x !== id); save(); })))), note('Open Control Center from the switches icon in the menu bar. Edit Controls there lets you drag tiles into a new order.')],
    'Dock': () => { const mini = h('div', { style: 'display:flex;gap:5px;align-items:flex-end;padding:5px 7px;border-radius:12px;background:rgba(40,48,62,.5);box-shadow:inset 0 1px 0 rgba(255,255,255,.4)' }, ['c1', 'c2', 'c8', 'c5', 'c7', 'c9'].map((c) => h('span', { class: 'ic ' + c, style: 'width:calc(var(--pv)*var(--s,1));height:calc(var(--pv)*var(--s,1));box-shadow:none' })));
      const prev = h('div', { style: `--pv:${state.dockSize * 0.6}px;height:118px;border-radius:12px;background:linear-gradient(180deg,#3d4d7a,#232a45);display:flex;align-items:flex-end;justify-content:center;padding-bottom:14px`, onpointermove: (e) => { if (!state.magnify) return; mini.childNodes.forEach((b) => { const r = b.getBoundingClientRect(), d = Math.abs(e.clientX - (r.left + r.width / 2)); b.style.setProperty('--s', (1 + (state.magAmount - 1) * Math.max(0, 1 - d / 70)).toFixed(2)); }); }, onpointerleave: () => mini.childNodes.forEach((b) => b.style.setProperty('--s', 1)) }, mini);
      return [sec('Size and magnification'), prev, group(
        row('Size', '', range(28, 64, state.dockSize, 'Dock size', (v) => { state.dockSize = v; prev.style.setProperty('--pv', v * 0.6 + 'px'); $('#os').style.setProperty('--dock', v + 'px'); save(); }, 'max-width:220px')),
        real('Magnification', '', 'magnify'),
        row('Magnification amount', '', range(100, 220, state.magAmount * 100, 'Magnification amount', (v) => { state.magAmount = v / 100; save(); }, 'max-width:220px'))), note('The preview follows your pointer.'),
        sec('Visibility'), group(real('Show Dock', '', 'dockShow'), real('Auto-hide Dock', '', 'dockHide')), note('Auto-hide slides the Dock away while an app is in front. Move the pointer to the bottom edge to bring it back.'),
        sec('Buttons and folders'), group(real('Show Applications button in Dock', '', 'lpBtn'), pick('Open the Downloads folder as', '', 'stack', ['Fan', 'Grid', 'List']), real('Show minimized windows in Dock', '', 'minInDock'), real('Lock Dock position', 'Stops icons from being dragged to a new place.', 'dockLock')), note('To make a folder, drag one Dock icon onto another, or right-click an icon. Click a folder to open it.')]; },
    'Windows': () => [sec('Minimizing'), group(pick('Minimize windows using', 'Genie pours the window into its Dock icon. Scale shrinks it.', 'mineffect', ['Genie Effect', 'Scale Effect']), tog('Double-click a title bar to zoom', '', 'dblzoom', true)), sec('Mission Control'), group(val('Shortcut', 'F3'), tog('Group windows by app', '', 'groupwins', false))],
    'Stage Manager': () => [sec('Stage Manager'), group(real('Stage Manager', 'Keeps the window you are using in the middle and lines the others up on the left.', 'stage')), note('Click a window on the left to swap it onto the stage. Desktop widgets hide while windows are open. You can also turn it on from Control Center or the View menu.')],
    'StandBy': () => [sec('StandBy'), group(pick('Start when the computer is idle for', '', 'sbidle', ['5 minutes', '1 minute', '15 minutes', 'Never']), row('Show first', '', seg([[0, 'Clock and calendar'], [1, 'Photo'], [2, 'Large clock']], pref('sbpage', 0), (v) => { setPref('sbpage', v); draw(); })), tog('Night mode', 'Turns the display red late at night or when Night Light is on.', 'sbnight', true)), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => Extras.standBy() }, svg('standby'), 'Start StandBy Now'), note('StandBy fills the screen with a clock while you are away. Click anywhere to come back. Shortcut: F6.')],
    'Phone': () => { const p = state.phone;
      return [sec('Your phone'), group(row(p.paired ? 'Sample phone' : 'No phone paired', p.paired ? 'Paired. Its notifications appear here.' : 'Pair a phone to see its messages and calls on this computer.', p.paired ? h('button', { class: 'pill', onclick: () => { Extras.unpair(); draw(); } }, 'Unpair') : h('button', { class: 'pill pri', onclick: () => Extras.pair(draw) }, 'Pair a Phone'))),
        p.paired ? [group(row('Show phone notifications', '', toggle(p.on, 'Show phone notifications', (v) => { p.on = v; save(); emit('look'); })), row('Send a sample notification', 'Messages and Chat samples can be answered from the banner.', h('button', { class: 'pill', onclick: () => Extras.phoneSample() }, 'Send'))),
          sec('Apps on the phone'), group(...Object.keys(p.apps).map((a) => row(a, '', toggle(p.apps[a], a, (v) => { p.apps[a] = v; save(); }))))] : null,
        note('No phone is connected in this preview. Pairing is acted out and the notifications are samples.')]; },
    'Keyboard & Dictation': () => [sec('Dictation'), group(tog('Dictation', 'Speak to type in any text field.', 'dictation', true), pick('Language', '', 'dictlang', ['English (US)', 'English (UK)', 'English (India)', 'Hindi']), val('Shortcut', 'F5')), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => Extras.dictate() }, svg('mic'), 'Start Dictation'),
      note('Click in a text field, then press F5 or choose Edit, Start Dictation. It uses the browser\'s speech recognition, so it needs Chrome, Edge or Safari and permission to use the microphone.'), sec('Keyboard'), group(pick('Key repeat', '', 'keyrepeat', ['Fast', 'Normal', 'Slow']), tog('Use F1, F2 and so on as standard function keys', '', 'fnkeys', true))],
    'Screenshots': () => [sec('Saving'), group(pick('Save to', 'The folder in Files.', 'shotdir', ['Desktop', 'Documents', 'Downloads']), tog('Also download a copy to this device', '', 'shotdl', true), tog('Show a floating thumbnail', '', 'shotthumb', true)),
      sec('Shortcuts'), group(val('Entire screen', 'Ctrl Shift 3'), val('Selected area', 'Ctrl Shift 4'), val('Screenshot toolbar', 'Ctrl Shift 5')), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => Extras.shotBar() }, svg('camera'), 'Open Screenshot Toolbar'),
      note('Pictures are PNG files and recordings are WebM videos of the preview itself, at a few frames a second. Text in them uses your device\'s own font. Recordings stop after two minutes.')],
    'Launchpad': () => [sec('Applications panel'), group(row('Style', 'A floating panel with categories, or the full screen.', seg([['Panel', 'Panel'], ['Full screen', 'Full screen']], pref('lpstyle', 'Panel'), (v) => { setPref('lpstyle', v); draw(); })), val('Shortcut', 'F4')), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => Shell.launcher() }, 'Open Applications')],
    'Widgets': () => [sec('Desktop widgets'), group(real('Show widgets on the desktop', '', 'widgetsOn'), row('Widget gallery', 'Add, resize and remove widgets.', h('button', { class: 'pill', onclick: () => Shell.editWidgets() }, 'Edit Widgets'))), note('Drag a widget on the desktop to move it. Right-click it to change its size.')],
    'Menu Bar': () => [sec('Readouts'), group(real('Show network, CPU and RAM', 'These figures are simulated in the preview.', 'stats')), sec('Clock'), group(tog('Show the date', '', 'showdate', true), tog('Show the day of the week', '', 'showday', true))],
    'Dynamic Island': () => [sec('Island'), group(real('Show the island', 'The black pill in the middle of the menu bar.', 'island'), row('Show Now Playing in the island', '', toggle(pref('islMedia', true), 'Show Now Playing in the island', (v) => { setPref('islMedia', v); emit('media'); }))), note('Click the island to open it. It holds the player, a timer, the calendar, notifications, the clipboard and a small command helper.')],
    'Now Playing': () => [sec('Player'), group(val('Now playing', Media.cur[0]), row('Playback', '', h('button', { class: 'pill', onclick: () => { Media.toggle(); draw(); } }, Media.on ? 'Pause' : 'Play'))), note('The player is a stand-in. No sound plays and the track names are made up.')],
    'Displays': () => [group(slide('Brightness', 'brightness', 30, 100), real('Night Shift', 'Warms the colors of the screen.', 'night'), pick('Resolution', '', 'res', ['Default', 'More Space', 'Larger Text']))],
    'Wallpaper': () => [h('div', { class: 'card' }, h('div', { style: 'display:flex;gap:14px;flex-wrap:wrap' }, ['Desert', 'Aurora', 'Lilac night', 'Dusk'].map((n, i) =>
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
    put(list, ...SETTINGS_GROUPS.map(([title, g]) => {
      const items = g.filter(([n]) => n.toLowerCase().includes(query));
      return items.length ? h('div', { style: 'display:flex;flex-direction:column;gap:1px' }, h('div', { class: 'lab' }, title), items.map(([n, i, c]) =>
        h('button', { class: 'row' + (n === pane ? ' on' : ''), style: 'padding:4px 8px', onclick: () => goto(n) }, h('span', { class: 'ic ' + c, style: 'width:20px;height:20px;border-radius:6px;box-shadow:none' }, svg(i)), n))) : null;
    }));
  }
  function draw() {
    drawSide();
    const nav = (icon, label, stack, other) => h('button', { class: 'pill round', 'aria-label': label, disabled: !stack.length, onclick: () => { other.push(pane); pane = stack.pop(); draw(); } }, svg(icon));
    put(main, h('div', { 'data-drag': true, style: 'display:flex;align-items:center;gap:6px;padding:2px 0 4px' }, nav('back', 'Back', past, ahead), nav('fwd', 'Forward', ahead, past), h('h1', { style: 'font-size:17px;margin-left:6px' }, pane)), ...[].concat(panes[pane]()).flat().filter(Boolean));
    main.scrollTop = 0;
  }
  on('layers', draw); win.cleanup.push(() => off('layers', draw));
  const relook = () => { if (pane === 'Phone' || pane === 'Stage Manager') draw(); }; on('look', relook); win.cleanup.push(() => off('look', relook));
  win.onargs = (a) => { if (a && a.pane && panes[a.pane]) goto(a.pane); };
  draw();
} });
