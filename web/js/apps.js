// Every app in the preview. render(win, args) fills win.body.
// Built-in apps are "system" (Linux-native). Store apps carry a platform tag.
const APPS = {};
function app(id, def) { APPS[id] = Object.assign({ id, platform: 'lin', system: true, mem: 50 }, def); }
const isInstalled = (id) => APPS[id].system || state.installed.includes(id);
const allApps = () => Object.values(APPS).filter((a) => isInstalled(a.id) && !a.hidden);

function install(id) {
  if (!state.installed.includes(id)) { state.installed.push(id); save(); }
  emit('apps');
  notify('store', 'c1', 'App Store', APPS[id].name + ' is ready', 'The ' + PLATFORM[APPS[id].platform] + ' app finished installing.');
}
// Asked when a Windows or Android installer file is opened.
function askInstall(id, file) {
  const a = APPS[id];
  if (isInstalled(id)) return WM.open(id);
  dialog({ icon: a.icon, color: a.color, title: 'Install "' + a.name + '"?',
    text: file + ' is a ' + PLATFORM[a.platform] + ' app. WacOS will install it with the ' + PLATFORM[a.platform] + ' layer and add it to your apps like any other.',
    buttons: [{ label: 'Cancel' }, { label: 'Install', primary: true, run: () => { install(id); } }] });
}

// ---------- Files ----------
const FS = { name: 'Home', kids: [
  { name: 'Desktop', kids: [] },
  { name: 'Documents', kids: [
    { name: 'Projects', kids: [{ name: 'WacOS plan.txt', text: 'WacOS plan\n\n1. A light Mac-style desktop.\n2. App layers for Windows, Android and Mac apps.\n3. Layers sleep when you are not using them.' }] },
    { name: 'Photos 2026', kids: [{ name: 'Dunes.jpg', img: 0 }, { name: 'Aurora.jpg', img: 1 }, { name: 'Dusk.jpg', img: 2 }] },
    { name: 'Notes.txt', text: 'Double-click files to open them.\nInstallers live in Downloads.' },
    { name: 'Holiday.jpg', img: 3 }] },
  { name: 'Downloads', kids: [
    { name: 'setup.exe', install: 'photoeditor' }, { name: 'chat.apk', install: 'chat' }, { name: 'Sketch Pad.dmg', dmg: 'sketch' }] },
] };
function fileLook(f) {
  if (f.kids) return ['files', 'c1'];
  if (f.install) return f.name.endsWith('.apk') ? ['android', 'c2'] : ['win', 'c1'];
  if (f.dmg) return ['disk', 'c5'];
  if (f.img != null) return ['image', 'c7'];
  return ['doc', 'c9'];
}
function openFile(f) {
  if (f.install) return askInstall(f.install, f.name);
  if (f.dmg) return WM.open('dmg', { id: f.dmg, file: f.name });
  if (f.img != null) return WM.open('photos', { show: f.img });
  WM.open('text', { name: f.name, text: f.text || '' });
}
app('files', { name: 'Files', icon: 'files', color: 'c1', w: 820, h: 500, chrome: 'none', render(win, args) {
  let path = args.path || ['Documents'], past = [];
  const side = h('div', { class: 'side', 'data-drag': true }), main = h('div', { class: 'main' });
  win.body.append(side, main);
  const folder = () => path.reduce((d, n) => (d.kids || []).find((k) => k.name === n) || d, FS);
  const go = (p) => { past.push(path); path = p; draw(); };
  const opener = (fn) => matchMedia('(pointer:coarse)').matches ? { onclick: fn } : { ondblclick: fn, onkeydown: (e) => { if (e.key === 'Enter') fn(); } };
  function draw() {
    const places = [['home', 'Home', []], ['display', 'Desktop', ['Desktop']], ['doc', 'Documents', ['Documents']], ['down', 'Downloads', ['Downloads']], ['grid', 'Apps', ['@apps']]];
    side.replaceChildren(h('div', { class: 'lab' }, 'Favorites'), ...places.map(([i, n, p]) =>
      h('button', { class: 'row' + (path.join('/') === p.join('/') ? ' on' : ''), onclick: () => go(p) }, svg(i), n)));
    const isApps = path[0] === '@apps', dir = folder();
    const title = isApps ? 'Apps' : path.length ? path[path.length - 1] : 'Home';
    const items = isApps
      ? allApps().map((a) => h('button', Object.assign({ class: 'item' }, opener(() => WM.open(a.id))), ic(a.icon, a.color, 'l'), a.name, tagFor(a.system ? null : a.platform)))
      : dir.kids.map((f) => { const [i, c] = fileLook(f);
          return h('button', Object.assign({ class: 'item' }, opener(() => f.kids ? go(path.concat(f.name)) : openFile(f))), ic(i, c, 'l'), f.name); });
    main.replaceChildren(
      h('div', { class: 'tbar', 'data-drag': true },
        h('button', { class: 'pill', 'aria-label': 'Back', disabled: !past.length, onclick: () => { path = past.pop(); draw(); } }, svg('back')),
        h('span', { class: 'b', style: 'font-size:15px' }, title), h('span', { class: 'sp' })),
      items.length ? h('div', { class: 'grid' }, items) : h('div', { class: 'mut', style: 'margin:auto' }, 'This folder is empty'),
      h('span', { class: 'sp' }),
      h('div', { class: 'mut sm', style: 'padding:8px;text-align:center;border-top:1px solid var(--line)' }, items.length + (items.length === 1 ? ' item' : ' items') + (matchMedia('(pointer:coarse)').matches ? '' : '. Double-click to open.')));
  }
  on('apps', draw); win.cleanup.push(() => off('apps', draw));
  win.onargs = (a) => { if (a && a.path) go(a.path); };
  draw();
} });

// Mac-style install: a disk image window where you drag the app to Applications.
app('dmg', { name: 'Disk Image', icon: 'disk', color: 'c5', platform: 'mac', w: 480, h: 330, hidden: true, multi: true, mem: 10, render(win, args) {
  const a = APPS[args.id]; win.setTitle(args.file);
  const done = () => { if (!isInstalled(a.id)) install(a.id); WM.close(win); WM.open(a.id); };
  const src = h('div', { draggable: 'true', style: 'display:flex;flex-direction:column;align-items:center;gap:8px;cursor:grab', ondragstart: (e) => e.dataTransfer.setData('text/plain', a.id) }, ic(a.icon, a.color, 'l'), a.name);
  const dst = h('div', { class: 'drop', ondragover: (e) => { e.preventDefault(); dst.classList.add('over'); }, ondragleave: () => dst.classList.remove('over'), ondrop: (e) => { e.preventDefault(); done(); } }, ic('files', 'c1', 'l'), 'Applications');
  win.body.append(h('div', { style: 'flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;padding:16px' },
    h('div', { style: 'display:flex;align-items:center;gap:36px' }, src, svg('fwd'), dst),
    h('p', { class: 'mut', style: 'text-align:center' }, 'Drag ' + a.name + ' onto Applications to install it, the same way as on a Mac.'),
    h('button', { class: 'pill pri', onclick: done }, 'Install for Me')));
} });

app('text', { name: 'Text Editor', icon: 'doc', color: 'c7', w: 520, h: 380, multi: true, render(win, args) {
  win.setTitle(args.name || 'Untitled.txt');
  win.body.append(h('textarea', { 'aria-label': 'Document text', class: 'sel-t', style: 'flex:1;border:0;outline:none;resize:none;padding:16px;background:none;font-size:14px;line-height:1.5' }, args.text || ''));
} });

app('notes', { name: 'Notes', icon: 'notes', color: 'c8', w: 460, h: 400, render(win) {
  const ta = h('textarea', { 'aria-label': 'Note', class: 'sel-t', style: 'flex:1;border:0;outline:none;resize:none;padding:16px;background:none;font-size:14px;line-height:1.5', oninput: () => { state.notes = ta.value; save(); } }, state.notes);
  win.body.append(ta);
} });

// ---------- Photos ----------
const PICS = ['Dunes', 'Aurora', 'Dusk', 'Holiday', 'Meadow', 'Prism'];
app('photos', { name: 'Photos', icon: 'photos', color: 'c2', w: 640, h: 460, render(win, args) {
  const main = h('div', { class: 'main' }); win.body.append(main);
  const grid = () => main.replaceChildren(h('div', { class: 'grid', style: 'grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:12px' },
    PICS.map((n, i) => h('button', { class: 'item', onclick: () => show(i) }, h('div', { class: 'pic p' + i, style: 'width:100%;aspect-ratio:4/3;border-radius:14px' }), n))));
  const show = (i) => main.replaceChildren(
    h('div', { class: 'tbar' }, h('button', { class: 'pill', onclick: grid }, svg('back'), 'All Photos'), h('span', { class: 'b' }, PICS[i])),
    h('div', { class: 'pic p' + i, style: 'flex:1;margin:0 14px 14px;border-radius:16px;min-height:120px' }));
  win.onargs = (a) => { if (a && a.show != null) show(a.show); };
  args.show != null ? show(args.show) : grid();
} });

// ---------- Browser (offline) ----------
app('browser', { name: 'Browser', icon: 'web', color: 'c7', w: 760, h: 500, mem: 180, render(win) {
  const main = h('div', { class: 'main' }); win.body.append(main);
  const pages = {
    start: () => [h('h1', { style: 'font-size:26px' }, 'Start page'), h('p', { class: 'mut', style: 'font-size:14px' }, 'This preview is not connected to the internet, so real websites do not load. These built-in pages do.'),
      h('div', { style: 'display:flex;gap:12px;flex-wrap:wrap' }, h('button', { class: 'pill pri', onclick: () => load('about') }, 'About WacOS'), h('button', { class: 'pill', onclick: () => load('runs') }, 'What runs on WacOS'))],
    about: () => [h('h1', { style: 'font-size:26px' }, 'About WacOS'), h('p', { style: 'font-size:14px' }, 'WacOS is a concept for a light, Mac-style desktop that can open apps made for Windows, Android, Mac and Linux. Each kind of app has its own layer that starts only when needed.')],
    runs: () => [h('h1', { style: 'font-size:26px' }, 'What runs on WacOS'), h('p', { style: 'font-size:14px' }, 'Linux apps run directly. Windows apps and most games run through the Windows layer, except games with kernel anti-cheat. Android apps open in their own windows. Mac support is experimental: simpler apps work, and apps that need Apple graphics do not yet.')],
  };
  const addr = h('input', { class: 'field', style: 'flex:1', 'aria-label': 'Address', onkeydown: (e) => { if (e.key === 'Enter') load(addr.value.trim()); } });
  const view = h('div', { class: 'sel-t', style: 'padding:26px;display:flex;flex-direction:column;gap:14px;max-width:640px' });
  function load(p) {
    const key = p.replace(/^wacos:\/\//, '') || 'start';
    addr.value = pages[key] ? 'wacos://' + key : p;
    view.replaceChildren(...(pages[key] ? pages[key]() : [h('h1', { style: 'font-size:22px' }, 'This page cannot be opened'), h('p', { class: 'mut', style: 'font-size:14px' }, 'The preview has no internet connection.'), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => load('start') }, 'Go to Start Page')]));
  }
  main.append(h('div', { class: 'tbar' }, h('button', { class: 'pill', 'aria-label': 'Start page', onclick: () => load('start') }, svg('home')), addr), view);
  load('start');
} });

// ---------- Calendar ----------
app('calendar', { name: 'Calendar', icon: 'cal', color: 'c4', w: 380, h: 400, render(win) {
  const main = h('div', { class: 'main' }); win.body.append(main);
  const now = new Date(); let y = now.getFullYear(), m = now.getMonth();
  function draw() {
    const first = new Date(y, m, 1).getDay(), days = new Date(y, m + 1, 0).getDate();
    const cells = ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((d) => h('span', { class: 'mut sm b' }, d));
    for (let i = 0; i < first; i++) cells.push(h('span'));
    for (let d = 1; d <= days; d++) cells.push(h('span', { class: d === now.getDate() && m === now.getMonth() && y === now.getFullYear() ? 'today' : '' }, d));
    main.replaceChildren(h('div', { class: 'tbar' },
      h('span', { class: 'b', style: 'font-size:16px' }, new Date(y, m).toLocaleString('en', { month: 'long', year: 'numeric' })), h('span', { class: 'sp' }),
      h('button', { class: 'pill', 'aria-label': 'Previous month', onclick: () => { if (--m < 0) { m = 11; y--; } draw(); } }, svg('back')),
      h('button', { class: 'pill', 'aria-label': 'Next month', onclick: () => { if (++m > 11) { m = 0; y++; } draw(); } }, svg('fwd'))), h('div', { class: 'cal' }, cells));
  }
  draw();
} });

// ---------- Calculator ----------
app('calc', { name: 'Calculator', icon: 'calc', color: 'c6', w: 300, h: 420, mem: 20, render(win) {
  let cur = '0', prev = null, op = null, fresh = true;
  const out = h('div', { 'aria-live': 'polite', style: 'font-size:36px;font-weight:500;text-align:right;padding:8px 18px 0;overflow:hidden' }, '0');
  const calc = (a, b, o) => o === '+' ? a + b : o === '−' ? a - b : o === '×' ? a * b : b === 0 ? NaN : a / b;
  const show = () => { out.textContent = cur === 'NaN' ? 'Cannot divide by zero' : cur; out.style.fontSize = cur === 'NaN' ? '16px' : '36px'; };
  function press(k) {
    if (/[0-9.]/.test(k)) { if (fresh) { cur = k === '.' ? '0.' : k; fresh = false; } else if (k !== '.' || !cur.includes('.')) cur = cur.length < 12 ? cur + k : cur; }
    else if (k === 'C') { cur = '0'; prev = op = null; fresh = true; }
    else if (k === '±') cur = String(-parseFloat(cur) || 0);
    else if (k === '%') cur = String(parseFloat(cur) / 100);
    else {
      if (op && !fresh) cur = String(+calc(prev, parseFloat(cur), op).toPrecision(10));
      prev = parseFloat(cur); op = k === '=' ? null : k; fresh = true;
    }
    show();
  }
  win.body.append(h('div', { class: 'main' }, out, h('div', { class: 'calc' },
    ['C', '±', '%', '÷', '7', '8', '9', '×', '4', '5', '6', '−', '1', '2', '3', '+', '0', '.', '='].map((k) =>
      h('button', { class: /[÷×−+=]/.test(k) ? 'op' : '', style: k === '0' ? 'grid-column:span 2' : '', onclick: () => press(k) }, k)))));
} });

// ---------- Terminal ----------
app('terminal', { name: 'Terminal', icon: 'term', color: 'c6', w: 560, h: 340, mem: 30, render(win) {
  const out = h('div', {}), input = h('input', { 'aria-label': 'Command', autocomplete: 'off', spellcheck: 'false' });
  const term = h('div', { class: 'term', onclick: () => input.focus() }, out, h('div', {}, 'user@wacos ~ % ', input));
  const print = (t) => out.append(h('div', {}, t));
  const cmds = {
    help: () => 'Commands: help, layers, apps, open <app>, free, date, echo <text>, dark, light, clear',
    layers: () => ['lin', 'win', 'and', 'mac'].map((p) => PLATFORM[p].toLowerCase().padEnd(9) + layerStatus(p).toLowerCase()).join('\n'),
    apps: () => allApps().map((a) => a.id).join('  '),
    free: () => 'used ' + fmtMem(memoryUsed()) + ' of 8 GB (simulated)',
    date: () => new Date().toString(),
    dark: () => { state.theme = 'dark'; applyLook(); return 'Dark mode on'; },
    light: () => { state.theme = 'light'; applyLook(); return 'Light mode on'; },
  };
  input.addEventListener('keydown', (e) => {
    if (e.key !== 'Enter') return;
    const line = input.value.trim(); input.value = '';
    print('user@wacos ~ % ' + line);
    const [c, ...rest] = line.split(/\s+/);
    if (!c) { /* empty line */ }
    else if (c === 'clear') out.replaceChildren();
    else if (c === 'echo') print(rest.join(' '));
    else if (c === 'open') { const a = allApps().find((x) => x.id === rest[0]); a ? WM.open(a.id) : print('No app called "' + (rest[0] || '') + '". Type apps to list them.'); }
    else if (cmds[c]) print(cmds[c]());
    else print('Command not found: ' + c + '. Type help.');
    term.scrollTop = term.scrollHeight;
  });
  print('WacOS preview shell. Type help.');
  win.body.append(term); setTimeout(() => input.focus(), 50);
} });

// ---------- System Monitor ----------
app('monitor', { name: 'System Monitor', icon: 'pulse', color: 'c2', w: 640, h: 460, mem: 35, render(win) {
  const main = h('div', { class: 'main', style: 'padding:14px 18px;gap:12px' }); win.body.append(main);
  function draw() {
    const used = memoryUsed(), rows = [['Desktop and Dock', null, 96], ['Window manager', null, 48]];
    for (const p in running) if (state.layers[p]) rows.push([PLATFORM[p] + ' layer', p, running[p] ? LAYER_MEM[p] : 0]);
    WM.list().forEach((w) => rows.push([APPS[w.app].name, APPS[w.app].system ? null : APPS[w.app].platform, APPS[w.app].mem]));
    rows.sort((a, b) => b[2] - a[2]);
    main.replaceChildren(
      h('div', { style: 'display:flex;gap:12px' },
        h('div', { class: 'card', style: 'flex:1' }, h('div', { class: 'mut sm b' }, 'MEMORY USED'), h('div', { style: 'font-size:26px;font-weight:600' }, fmtMem(used)), h('div', { class: 'mut sm', style: 'margin-bottom:8px' }, 'of 8 GB'), h('div', { class: 'bar' }, h('i', { style: 'width:' + (used / 80) + '%' }))),
        h('div', { class: 'card', style: 'flex:1' }, h('div', { class: 'mut sm b' }, 'OPEN WINDOWS'), h('div', { style: 'font-size:26px;font-weight:600' }, WM.list().length), h('div', { class: 'mut sm' }, 'Sleeping layers: ' + (['win', 'and', 'mac'].filter((p) => state.layers[p] && !running[p]).map((p) => PLATFORM[p]).join(', ') || 'none')))),
      h('table', { class: 't' }, h('thead', {}, h('tr', {}, h('th', { scope: 'col' }, 'Name'), h('th', { scope: 'col' }, 'Kind'), h('th', { scope: 'col' }, 'Memory'))),
        h('tbody', {}, rows.map(([n, p, m]) => h('tr', {}, h('th', { scope: 'row', style: 'font-weight:500' }, n), h('td', {}, p ? tagFor(p) : 'System'), h('td', {}, m ? m + ' MB' : 'Asleep'))))),
      h('div', { class: 'mut sm' }, 'Figures are simulated for this preview.'));
  }
  ['wins', 'layers'].forEach((e) => { on(e, draw); win.cleanup.push(() => off(e, draw)); });
  draw();
} });

// ---------- App Store ----------
app('store', { name: 'App Store', icon: 'store', color: 'c1', w: 820, h: 540, chrome: 'none', mem: 90, render(win) {
  let filter = 'all';
  const side = h('div', { class: 'side', 'data-drag': true }), main = h('div', { class: 'main', style: 'padding:12px 20px 20px;gap:14px' });
  win.body.append(side, main);
  function draw() {
    const cats = [['all', 'store', 'Discover'], ['win', 'win', 'Windows'], ['and', 'android', 'Android'], ['mac', 'mac', 'Mac'], ['lin', 'linux', 'Linux']];
    side.replaceChildren(...cats.map(([v, i, n]) => h('button', { class: 'row' + (v === filter ? ' on' : ''), onclick: () => { filter = v; draw(); } }, svg(i), n)));
    const list = Object.values(APPS).filter((a) => !a.system && !a.hidden && (filter === 'all' || a.platform === filter));
    main.replaceChildren(
      h('div', { 'data-drag': true, style: 'border-radius:22px;padding:22px 24px;color:#fff;background:linear-gradient(120deg,#12306b,#0060df)' }, h('div', { class: 'sm b' }, 'ONE STORE'), h('h1', { style: 'font-size:24px;margin:4px 0' }, 'Apps and games from four platforms'), h('p', {}, 'Every app shows which platform it comes from. WacOS picks the right layer for you.')),
      h('div', { style: 'display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:12px' }, list.map((a) => {
        const have = isInstalled(a.id);
        const btn = h('button', { class: 'pill' + (have ? '' : ' pri'), onclick: () => {
          if (isInstalled(a.id)) return WM.open(a.id);
          if (a.blocked) return dialog({ icon: 'warn', color: 'c4', title: a.name + ' cannot run on WacOS', text: 'This game uses kernel-level anti-cheat, which only works on Windows itself. The store flags games like this so you know before installing.' });
          btn.disabled = true; btn.textContent = 'Installing';
          setTimeout(() => install(a.id), 900);
        } }, have ? 'Open' : 'Get');
        return h('div', { class: 'card', style: 'display:flex;gap:12px;align-items:center' }, ic(a.icon, a.color), h('div', { style: 'flex:1;min-width:0' }, h('div', { class: 'b' }, a.name), h('div', { class: 'mut sm' }, a.about),
          h('div', { style: 'margin-top:6px;display:flex;gap:6px;flex-wrap:wrap' }, tagFor(a.platform), a.blocked ? h('span', { class: 'tag t-warn' }, 'Anti-cheat not supported') : null, a.platform === 'mac' ? h('span', { class: 'tag t-warn' }, 'Experimental') : null)), btn);
      })),
      h('div', { class: 'mut sm' }, 'App names here are placeholders.'));
  }
  on('apps', draw); win.cleanup.push(() => off('apps', draw));
  draw();
} });

// ---------- Store apps (simple stand-ins for apps from each platform) ----------
app('photoeditor', { name: 'Photo Editor', icon: 'photos', color: 'c1', platform: 'win', system: false, about: 'Edit and retouch pictures', w: 720, h: 440, mem: 260, render(win) {
  const pic = h('div', { class: 'pic', style: 'flex:1;margin:14px;border-radius:14px;min-width:0' });
  const v = { brightness: 100, contrast: 100, saturate: 100 };
  const apply = () => { pic.style.filter = `brightness(${v.brightness}%) contrast(${v.contrast}%) saturate(${v.saturate}%)`; };
  const ctl = (k, label) => h('label', { style: 'display:flex;flex-direction:column;gap:6px' }, label, h('input', { type: 'range', min: 40, max: 160, value: 100, oninput: (e) => { v[k] = e.target.value; apply(); } }));
  win.body.append(pic, h('div', { style: 'width:180px;flex:none;padding:14px;display:flex;flex-direction:column;gap:14px' }, h('div', { class: 'b' }, 'Adjust'), ctl('brightness', 'Brightness'), ctl('contrast', 'Contrast'), ctl('saturate', 'Color')));
} });
app('chat', { name: 'Chat', icon: 'mail', color: 'c2', platform: 'and', system: false, about: 'Messages and calls', w: 320, h: 520, mem: 120, render(win) {
  const replies = ['This is an Android app in its own window.', 'It sits next to your other apps and shows in the Dock.', 'Close me and the Android layer goes back to sleep.'];
  let n = 0;
  const log = h('div', { style: 'flex:1;overflow:auto;padding:14px;display:flex;flex-direction:column;gap:8px' }, h('div', { class: 'bub' }, 'Hi! Send a message to try it.'));
  const input = h('input', { class: 'field', style: 'flex:1;height:38px', placeholder: 'Message', 'aria-label': 'Message' });
  const send = (e) => { e.preventDefault(); const t = input.value.trim(); if (!t) return; input.value = '';
    log.append(h('div', { class: 'bub me' }, t)); log.scrollTop = log.scrollHeight;
    setTimeout(() => { log.append(h('div', { class: 'bub' }, replies[n++ % replies.length])); log.scrollTop = log.scrollHeight; }, 600); };
  win.body.append(h('div', { class: 'main' }, log, h('form', { style: 'display:flex;gap:8px;padding:10px', onsubmit: send }, input, h('button', { class: 'pill pri', style: 'height:38px', 'aria-label': 'Send' }, svg('send')))));
} });
app('sketch', { name: 'Sketch Pad', icon: 'pen', color: 'c5', platform: 'mac', system: false, about: 'Drawing and notes', w: 600, h: 420, mem: 140, render(win) {
  let color = '#5b33c9', last = null;
  const cv = h('canvas', { style: 'flex:1;min-height:0;width:100%;background:#fff;touch-action:none;cursor:crosshair', 'aria-label': 'Drawing area' });
  const ctx = cv.getContext('2d');
  const pos = (e) => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left) * cv.width / r.width, (e.clientY - r.top) * cv.height / r.height]; };
  cv.addEventListener('pointerdown', (e) => { cv.setPointerCapture(e.pointerId); last = pos(e); });
  cv.addEventListener('pointermove', (e) => { if (!last) return; const p = pos(e); ctx.strokeStyle = color; ctx.lineWidth = 4; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(...last); ctx.lineTo(...p); ctx.stroke(); last = p; });
  ['pointerup', 'pointercancel'].forEach((n) => cv.addEventListener(n, () => { last = null; }));
  const bar = h('div', { class: 'tbar' }, ['#5b33c9', '#d9480f', '#128a45', '#1c1c1f'].map((c) => h('button', { 'aria-label': 'Pen color ' + c, style: `width:26px;height:26px;border-radius:50%;border:0;background:${c}`, onclick: () => { color = c; } })), h('span', { class: 'sp' }), h('button', { class: 'pill', onclick: () => ctx.clearRect(0, 0, cv.width, cv.height) }, 'Clear'));
  win.body.append(h('div', { class: 'main' }, bar, cv));
  requestAnimationFrame(() => { cv.width = cv.clientWidth || 600; cv.height = cv.clientHeight || 300; });
} });
app('code', { name: 'Code Studio', icon: 'code', color: 'c3', platform: 'lin', system: false, about: 'Write and edit code', w: 600, h: 400, mem: 150, render(win) {
  win.body.append(h('textarea', { 'aria-label': 'Code', spellcheck: 'false', class: 'sel-t', style: 'flex:1;border:0;outline:none;resize:none;padding:16px;background:#15171c;color:#e6e8ee;font:13px/1.6 ui-monospace,Menlo,Consolas,monospace' }, '// Linux apps run directly, with no layer to start.\nfunction greet(name) {\n  return "Hello, " + name;\n}\n'));
} });
app('writer', { name: 'Office Writer', icon: 'doc', color: 'c3', platform: 'win', system: false, about: 'Documents and letters', w: 600, h: 440, mem: 210, render(win) {
  win.body.append(h('div', { class: 'main', style: 'background:var(--card);padding:18px;align-items:center' }, h('textarea', { 'aria-label': 'Document', class: 'sel-t', style: 'flex:1;width:min(100%,520px);border:0;outline:none;resize:none;padding:28px;border-radius:6px;background:#fff;color:#1c1c1f;font-size:14px;line-height:1.6;box-shadow:0 2px 10px rgba(0,0,0,.12)' }, 'Dear reader,\n\nThis is a Windows app running through the Windows layer.')));
} });
app('shooter', { name: 'Arena Shooter', icon: 'games', color: 'c6', platform: 'win', system: false, blocked: true, about: 'Online multiplayer', render() {} });
