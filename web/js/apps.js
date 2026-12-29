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
const trash = []; // [{ f, from }] : files moved to Trash, with the folder they came from
function trashFile(f, dir) { const i = dir.kids.indexOf(f); if (i < 0) return; dir.kids.splice(i, 1); trash.push({ f, from: dir }); emit('trash'); }
function fileLook(f) {
  if (f.kids) return ['files', 'c1'];
  if (f.install) return f.name.endsWith('.apk') ? ['android', 'c2'] : ['win', 'c1'];
  if (f.dmg) return ['disk', 'c5'];
  if (f.img != null || f.kind === 'png') return ['image', 'c7'];
  if (f.kind === 'video') return ['record', 'c4'];
  return ['doc', 'c9'];
}
function openFile(f) {
  if (f.install) return askInstall(f.install, f.name);
  if (f.dmg) return WM.open('dmg', { id: f.dmg, file: f.name });
  if (f.img != null) return WM.open('photos', { show: f.img });
  if (f.url) return WM.open('viewer', { f });
  WM.open('text', { name: f.name, text: f.text || '' });
}
app('files', { name: 'Files', icon: 'files', color: 'c1', w: 820, h: 500, chrome: 'none', render(win, args) {
  let path = args.path || ['Documents'], past = [];
  const side = h('div', { class: 'side', 'data-drag': true }), main = h('div', { class: 'main' });
  win.body.append(side, main);
  const folder = () => path[0] && path[0][0] === '@' ? FS : path.reduce((d, n) => (d.kids || []).find((k) => k.name === n) || d, FS);
  const go = (p) => { past.push(path); path = p; draw(); };
  const opener = (fn) => matchMedia('(pointer:coarse)').matches ? { onclick: fn } : { ondblclick: fn, onkeydown: (e) => { if (e.key === 'Enter') fn(); } };
  function draw() {
    const places = [['home', 'Home', []], ['display', 'Desktop', ['Desktop']], ['doc', 'Documents', ['Documents']], ['down', 'Downloads', ['Downloads']], ['grid', 'Apps', ['@apps']], ['trash', 'Trash', ['@trash']]];
    put(side, h('div', { class: 'lab' }, 'Favorites'), ...places.map(([i, n, p]) =>
      h('button', { class: 'row' + (path.join('/') === p.join('/') ? ' on' : ''), onclick: () => go(p) }, svg(i), n)));
    const isApps = path[0] === '@apps', isTrash = path[0] === '@trash', dir = folder();
    const title = isApps ? 'Apps' : isTrash ? 'Trash' : path.length ? path[path.length - 1] : 'Home';
    const toTrash = (f) => trashFile(f, dir);
    const putBack = (t) => { trash.splice(trash.indexOf(t), 1); t.from.kids.push(t.f); emit('trash'); };
    const ctx = (items) => ({ oncontextmenu: (e) => { e.preventDefault(); Shell.menuAt(e.clientX, e.clientY, items); } });
    const items = isApps
      ? allApps().map((a) => h('button', Object.assign({ class: 'item' }, opener(() => WM.open(a.id))), ic(a.icon, a.color, 'l'), a.name, tagFor(a.system ? null : a.platform)))
      : isTrash ? trash.map((t) => { const [i, c] = fileLook(t.f); return h('button', Object.assign({ class: 'item' }, opener(() => putBack(t)), ctx([['Put Back', () => putBack(t)]])), ic(i, c, 'l'), t.f.name); })
      : dir.kids.map((f) => { const [i, c] = fileLook(f); const open = () => f.kids ? go(path.concat(f.name)) : openFile(f);
          return h('button', Object.assign({ class: 'item', draggable: 'true', ondragstart: (e) => { window.dragFile = { f, dir }; e.dataTransfer.setData('text/plain', f.name); }, ondragend: () => { setTimeout(() => { window.dragFile = null; }, 0); } }, opener(open), ctx([['Open', open], '-', ['Move to Trash', () => toTrash(f)]])), ic(i, c, 'l'), f.name); });
    put(main, 
      h('div', { class: 'tbar', 'data-drag': true },
        h('button', { class: 'pill', 'aria-label': 'Back', disabled: !past.length, onclick: () => { path = past.pop(); draw(); } }, svg('back')),
        h('span', { class: 'b', style: 'font-size:15px' }, title), h('span', { class: 'sp' }),
        isTrash && trash.length ? h('button', { class: 'pill', onclick: () => dialog({ icon: 'trash', color: 'c6', title: 'Empty the Trash?', text: 'The ' + trash.length + (trash.length === 1 ? ' item' : ' items') + ' in it will be removed for good.', buttons: [{ label: 'Cancel' }, { label: 'Empty Trash', primary: true, run: () => { trash.length = 0; emit('trash'); } }] }) }, 'Empty Trash') : null),
      items.length ? h('div', { class: 'grid' }, items) : h('div', { class: 'mut', style: 'margin:auto' }, isTrash ? 'Trash is empty' : 'This folder is empty'),
      h('span', { class: 'sp' }),
      h('div', { class: 'mut sm', style: 'padding:8px;text-align:center;border-top:1px solid var(--line)' }, items.length + (items.length === 1 ? ' item' : ' items') + (matchMedia('(pointer:coarse)').matches ? '' : isTrash ? '. Double-click to put back.' : '. Double-click to open. Right-click or drag to the Trash to delete.')));
  }
  ['apps', 'trash', 'files'].forEach((e) => { on(e, draw); win.cleanup.push(() => off(e, draw)); });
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
  const ta = h('textarea', { 'aria-label': 'Note', class: 'sel-t', style: 'flex:1;border:0;outline:none;resize:none;padding:16px;background:none;font-size:14px;line-height:1.5', oninput: () => { state.notes = ta.value; save(); emit('notetext'); } }, state.notes);
  win.body.append(ta);
} });

// ---------- Reminders (layout follows MacDock's Reminders) ----------
app('reminders', { name: 'Reminders', icon: 'check', color: 'c3', w: 640, h: 440, mem: 30, chrome: 'none', render(win) {
  let view = 'All', q = '';
  const today = new Date().toDateString();
  const side = h('div', { class: 'side', 'data-drag': true, style: 'width:210px;gap:6px' }), main = h('div', { class: 'main', style: 'padding:14px 18px 12px;gap:4px' });
  win.body.append(side, main);
  const SMART = [['Today', 'cal', '#0a84ff', (r) => !r.done && r.day === today], ['Scheduled', 'cal', '#ff453a', (r) => !r.done && r.day], ['All', 'files', '#8e8e93', (r) => !r.done], ['Flagged', 'flag', '#ff9f0a', (r) => !r.done && r.flag]];
  const filter = () => { const s = SMART.find((x) => x[0] === view); return view === 'Completed' ? (r) => r.done : s ? s[3] : (r) => !r.done && (r.list || 'Reminders') === view; };
  const changed = () => { save(); emit('reminders'); };
  function draw() {
    const search = h('input', { class: 'field', placeholder: 'Search', 'aria-label': 'Search reminders', value: q, style: 'width:100%', oninput: () => { q = search.value.toLowerCase(); drawMain(); } });
    const card = (name, icon, col, n) => h('button', { class: 'rcard' + (view === name ? ' on' : ''), 'aria-pressed': String(view === name), onclick: () => { view = name; draw(); } }, h('div', { style: 'display:flex;align-items:center' }, h('span', { class: 'rdot', style: 'background:' + col }, svg(icon)), h('span', { class: 'sp' }), h('span', { class: 'b', style: 'font-size:15px' }, n)), h('span', { class: 'mut sm b' }, name));
    put(side, search, h('div', { style: 'display:grid;grid-template-columns:1fr 1fr;gap:6px' }, SMART.map(([n, i, c, f]) => card(n, i, c, state.reminders.filter(f).length)), card('Completed', 'check', '#636366', state.reminders.filter((r) => r.done).length)),
      h('div', { class: 'lab' }, 'My Lists'), h('div', { class: 'scroll' }, state.lists.map((l) => h('button', { class: 'row' + (view === l ? ' on' : ''), onclick: () => { view = l; draw(); } }, h('span', { class: 'rdot', style: 'background:#0a84ff;width:18px;height:18px' }, svg('notes')), l, h('span', { class: 'sp' }), h('span', { style: 'opacity:.7' }, state.reminders.filter((r) => !r.done && (r.list || 'Reminders') === l).length)))),
      h('button', { class: 'row mut', onclick: () => { let n = 'New List', i = 2; while (state.lists.includes(n)) n = 'New List ' + i++; state.lists.push(n); view = n; changed(); } }, svg('plus'), 'Add List'));
    drawMain();
  }
  function drawMain() {
    const f = filter(), rows = state.reminders.filter((r) => f(r) && r.t.toLowerCase().includes(q));
    const input = h('input', { class: 'field', style: 'flex:1;height:32px', placeholder: 'New Reminder, e.g. "Call Sam tomorrow 5pm"', 'aria-label': 'New reminder' });
    const add = (e) => { e.preventDefault(); const t = input.value.trim(); if (!t) return; state.reminders.push({ t, done: false, flag: view === 'Flagged', day: view === 'Today' || view === 'Scheduled' ? today : null, list: state.lists.includes(view) ? view : 'Reminders' }); changed(); const next = main.querySelector('form input'); next && next.focus(); };
    put(main, h('div', { 'data-drag': true, style: 'display:flex;align-items:baseline;padding:2px 0 8px' }, h('h1', { style: 'font-size:24px' }, view), h('span', { class: 'sp' }), h('span', { style: 'font-size:24px;font-weight:600' }, rows.length)),
      ...rows.map((r) => h('div', { style: 'display:flex;align-items:center;gap:10px;padding:7px 0;border-bottom:1px solid var(--line)' },
        h('button', { 'aria-label': (r.done ? 'Mark not done: ' : 'Mark done: ') + r.t, 'aria-pressed': String(r.done), style: `width:20px;height:20px;border-radius:50%;flex:none;border:1.5px solid ${r.done ? 'var(--acc)' : 'var(--tx2)'};background:${r.done ? 'var(--acc)' : 'none'};color:#fff;display:grid;place-items:center;padding:0`, onclick: () => { r.done = !r.done; changed(); } }, r.done ? svg('check') : null),
        h('span', { class: 'sel-t', style: 'flex:1;' + (r.done ? 'opacity:.55' : '') }, r.t),
        h('button', { class: 'pill round', 'aria-label': (r.flag ? 'Remove flag: ' : 'Flag: ') + r.t, 'aria-pressed': String(!!r.flag), style: 'background:none;' + (r.flag ? 'color:#ff9f0a' : 'opacity:.5'), onclick: () => { r.flag = !r.flag; changed(); } }, svg('flag')),
        h('button', { class: 'pill round', 'aria-label': 'Delete: ' + r.t, style: 'background:none;opacity:.6', onclick: () => { state.reminders.splice(state.reminders.indexOf(r), 1); changed(); } }, svg('x')))),
      rows.length ? null : h('div', { class: 'mut', style: 'margin:auto' }, 'No Reminders'), h('span', { class: 'sp' }),
      view === 'Completed' ? null : h('form', { style: 'display:flex;gap:8px;padding-top:8px', onsubmit: add }, input));
    main.querySelectorAll('.pill .g, button[aria-pressed] > .g').forEach((g) => { g.style.width = g.style.height = '13px'; });
  }
  on('reminders', draw); win.cleanup.push(() => off('reminders', draw)); draw();
} });

// ---------- Photos ----------
const PICS = ['Dunes', 'Aurora', 'Dusk', 'Holiday', 'Meadow', 'Prism'];
app('photos', { name: 'Photos', icon: 'photos', color: 'c2', w: 640, h: 460, render(win, args) {
  const main = h('div', { class: 'main' }); win.body.append(main);
  const grid = () => put(main, h('div', { class: 'grid', style: 'grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:12px' },
    PICS.map((n, i) => h('button', { class: 'item', onclick: () => show(i) }, h('div', { class: 'pic p' + i, style: 'width:100%;aspect-ratio:4/3;border-radius:14px' }), n))));
  const show = (i) => put(main, 
    h('div', { class: 'tbar' }, h('button', { class: 'pill', onclick: grid }, svg('back'), 'All Photos'), h('span', { class: 'b' }, PICS[i])),
    h('div', { class: 'pic p' + i, style: 'flex:1;margin:0 14px 14px;border-radius:16px;min-height:120px' }));
  win.onargs = (a) => { if (a && a.show != null) show(a.show); };
  args.show != null ? show(args.show) : grid();
} });

// ---------- Preview: opens screenshots and screen recordings ----------
app('viewer', { name: 'Preview', icon: 'image', color: 'c7', w: 760, h: 520, hidden: true, multi: true, render(win, args) {
  const f = args.f, main = h('div', { class: 'main', style: 'padding:0' }); win.body.append(main); win.setTitle(f.name);
  const kb = f.size > 1e6 ? (f.size / 1e6).toFixed(1) + ' MB' : Math.max(1, Math.round(f.size / 1000)) + ' KB';
  put(main, h('div', { class: 'tbar' }, h('span', { class: 'b', style: 'overflow:hidden;text-overflow:ellipsis;white-space:nowrap' }, f.name), h('span', { class: 'mut' }, kb), h('span', { class: 'sp' }), h('a', { class: 'pill pri', href: f.url, download: f.name, style: 'text-decoration:none' }, svg('down'), 'Download')),
    h('div', { style: 'flex:1;min-height:0;display:grid;place-items:center;padding:0 14px 14px' }, f.kind === 'video' ? h('video', { src: f.url, controls: true, style: 'max-width:100%;max-height:100%;border-radius:10px;background:#000' }) : h('img', { src: f.url, alt: f.name, style: 'max-width:100%;max-height:100%;border-radius:10px;box-shadow:0 0 0 1px var(--line)' })));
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
    const key = p.replace(/^wacos:\/\//, '') || 'start', known = Object.prototype.hasOwnProperty.call(pages, key);
    addr.value = known ? 'wacos://' + key : p;
    put(view, ...(known ? pages[key]() : [h('h1', { style: 'font-size:22px' }, 'This page cannot be opened'), h('p', { class: 'mut', style: 'font-size:14px' }, 'The preview has no internet connection.'), h('button', { class: 'pill', style: 'align-self:flex-start', onclick: () => load('start') }, 'Go to Start Page')]));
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
    put(main, h('div', { class: 'tbar' },
      h('span', { class: 'b', style: 'font-size:16px' }, new Date(y, m).toLocaleString('en', { month: 'long', year: 'numeric' })), h('span', { class: 'sp' }),
      h('button', { class: 'pill', 'aria-label': 'Previous month', onclick: () => { if (--m < 0) { m = 11; y--; } draw(); } }, svg('back')),
      h('button', { class: 'pill', 'aria-label': 'Next month', onclick: () => { if (++m > 11) { m = 0; y++; } draw(); } }, svg('fwd'))), h('div', { class: 'cal' }, cells));
  }
  draw();
} });

// ---------- Calculator ----------
app('calc', { name: 'Calculator', icon: 'calc', color: 'c6', w: 290, h: 470, mem: 20, render(win) {
  let expr = '', shown = '0', mode = 'Basic', fresh = true;
  const out = h('div', { 'aria-live': 'polite', style: 'font-size:40px;font-weight:300;text-align:right;padding:0 18px;overflow:hidden;white-space:nowrap;min-height:54px' }, '0');
  const small = h('div', { class: 'mut sm sel-t', style: 'text-align:right;padding:0 18px;min-height:34px;white-space:pre-line' });
  const evaluate = (e) => { const js = e.replace(/×/g, '*').replace(/÷/g, '/').replace(/−/g, '-').replace(/(^|[^\d.])0+(?=\d)/g, '$1'); if (!/^[\d.+\-*/() ]+$/.test(js)) return NaN; try { const v = Function('"use strict";return (' + js + ')')(); return typeof v === 'number' ? +v.toPrecision(10) : NaN; } catch (err) { return NaN; } };
  const show = () => {
    const v = parseFloat(shown);
    out.textContent = shown === 'NaN' || shown === 'Infinity' ? 'Not a number' : shown; out.style.fontSize = out.textContent.length > 11 ? '22px' : '40px';
    small.textContent = mode === 'Prog.' && Number.isFinite(v) ? 'HEX ' + Math.trunc(v).toString(16).toUpperCase() + '\nBIN ' + Math.trunc(v).toString(2) : mode === 'Convert' && Number.isFinite(v) ? v + ' km = ' + +(v * 0.621371).toFixed(3) + ' mi\n' + v + ' °C = ' + +(v * 9 / 5 + 32).toFixed(1) + ' °F' : fresh ? '' : expr;
  };
  function press(k) {
    if (k === 'C') { expr = ''; shown = '0'; fresh = true; }
    else if (k === '=') { if (expr) { shown = String(evaluate(expr)); expr = ''; fresh = true; } }
    else if (k === '%') { const v = evaluate(expr || shown); shown = String(+(v / 100).toPrecision(10)); expr = ''; fresh = true; }
    else if (/^(sin|cos|tan|√|x²|π)$/.test(k)) { const v = evaluate(expr || shown), r = k === 'π' ? Math.PI : k === '√' ? Math.sqrt(v) : k === 'x²' ? v * v : Math[k](v * Math.PI / 180); shown = String(+r.toPrecision(10)); expr = ''; fresh = true; }
    else {
      const isOp = /[÷×−+]/.test(k);
      if (fresh) { expr = isOp && shown !== '0' && shown !== 'NaN' ? shown : ''; fresh = false; }
      if (isOp && /[÷×−+]$/.test(expr)) expr = expr.slice(0, -1);
      if (expr.length < 28) expr += k;
      shown = expr || '0';
    }
    show();
  }
  const keys = h('div', { class: 'calc' });
  const tabs = h('div', { class: 'seg', role: 'group', 'aria-label': 'Calculator mode' });
  function draw() {
    put(tabs, ...['Basic', 'Science', 'Prog.', 'Convert'].map((m) => h('button', { 'aria-pressed': String(m === mode), onclick: () => { mode = m; draw(); show(); } }, m)));
    const list = (mode === 'Science' ? ['sin', 'cos', 'tan', '√', 'x²', 'π', '(', ')'] : []).concat(['C', '(', ')', '÷', '7', '8', '9', '×', '4', '5', '6', '−', '1', '2', '3', '+', '0', '.', '%', '=']);
    put(keys, ...list.map((k) => h('button', { class: /^[÷×−+=]$/.test(k) ? 'op' : /^[\d.]$/.test(k) ? '' : 'fn', style: k.length > 1 ? 'font-size:14px' : '', onclick: () => press(k) }, k)));
  }
  draw();
  win.body.append(h('div', { class: 'main', style: 'gap:2px;padding-top:6px' }, tabs, h('span', { class: 'sp' }), small, out, keys));
  win.el.addEventListener('keydown', (e) => { const m = { '*': '×', '/': '÷', '-': '−', Enter: '=', Escape: 'C' }[e.key] || e.key; if (/^[\d.+()%=C×÷−]$/.test(m)) { e.preventDefault(); press(m); } });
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
    else if (c === 'clear') put(out);
    else if (c === 'echo') print(rest.join(' '));
    else if (c === 'open') { const a = allApps().find((x) => x.id === rest[0]); a ? WM.open(a.id) : print('No app called "' + (rest[0] || '') + '". Type apps to list them.'); }
    else if (Object.prototype.hasOwnProperty.call(cmds, c)) print(cmds[c]());
    else print('Command not found: ' + c + '. Type help.');
    term.scrollTop = term.scrollHeight;
  });
  print('WacOS preview shell. Type help.');
  win.body.append(term); setTimeout(() => input.focus(), 50);
} });

// ---------- System Monitor ----------
app('monitor', { name: 'Activity Monitor', icon: 'pulse', color: 'c6', w: 680, h: 460, mem: 35, render(win) {
  let tab = 'Memory';
  const main = h('div', { class: 'main', style: 'padding:10px 16px 12px;gap:10px' }), body = h('div', { style: 'display:flex;flex-direction:column;gap:10px' }); win.body.append(main);
  const tabs = h('div', { class: 'seg', style: 'padding:0', role: 'group', 'aria-label': 'Resource' });
  const drawTabs = () => put(tabs, ...['CPU', 'Memory', 'Network'].map((t) => h('button', { 'aria-pressed': String(t === tab), onclick: () => { tab = t; drawTabs(); draw(); } }, t)));
  main.append(tabs, body);
  function draw() {
    const used = memoryUsed(), rows = [['Desktop and Dock', null, 96], ['Window manager', null, 48]];
    for (const p in running) if (state.layers[p]) rows.push([PLATFORM[p] + ' layer', p, running[p] ? LAYER_MEM[p] : 0]);
    WM.list().forEach((w) => rows.push([APPS[w.app].name, APPS[w.app].system ? null : APPS[w.app].platform, APPS[w.app].mem]));
    const total = rows.reduce((a, r) => a + r[2], 0) || 1;
    rows.forEach((r) => { r[3] = (Stats.cpu * r[2] / total).toFixed(1); });
    rows.sort((a, b) => b[2] - a[2]);
    const card = (t, v, sub, pct) => h('div', { class: 'card', style: 'flex:1' }, h('div', { class: 'mut xs b' }, t), h('div', { style: 'font-size:24px;font-weight:600' }, v), h('div', { class: 'mut sm', style: 'margin-bottom:8px' }, sub), pct == null ? null : h('div', { class: 'bar' }, h('i', { style: 'width:' + pct + '%' })));
    const top = { CPU: [card('PROCESSOR', Stats.cpu + '%', 'in use', Stats.cpu), card('IDLE', (100 - Stats.cpu) + '%', WM.list().length + ' open windows')],
      Memory: [card('MEMORY USED', fmtMem(used), 'of 8 GB', used / 80), card('APP LAYERS', ['win', 'and', 'mac'].filter((p) => running[p]).length + ' awake', 'Asleep: ' + (['win', 'and', 'mac'].filter((p) => state.layers[p] && !running[p]).map((p) => PLATFORM[p]).join(', ') || 'none'))],
      Network: [card('DATA RECEIVED', Stats.net + ' KB/s', 'right now', Math.min(100, Stats.net * 7)), card('WI-FI', state.wifi ? 'On' : 'Off', state.wifi ? pref('net', 'Home') : 'Not connected')] }[tab];
    put(body, h('div', { style: 'display:flex;gap:10px' }, top),
      h('table', { class: 't' }, h('thead', {}, h('tr', {}, h('th', { scope: 'col' }, 'Process Name'), h('th', { scope: 'col' }, 'Kind'), h('th', { scope: 'col' }, '% CPU'), h('th', { scope: 'col' }, 'Memory'))),
        h('tbody', {}, rows.map(([n, p, m, c]) => h('tr', {}, h('th', { scope: 'row', style: 'font-weight:500' }, n), h('td', {}, p ? tagFor(p) : 'System'), h('td', {}, m ? c : '0.0'), h('td', {}, m ? m + ' MB' : 'Asleep'))))),
      h('div', { class: 'mut sm' }, 'Figures are simulated for this preview.'));
  }
  let n = 0; const slow = () => { if (++n % 2 === 0) draw(); };
  ['wins', 'layers'].forEach((e) => { on(e, draw); win.cleanup.push(() => off(e, draw)); });
  on('tick', slow); win.cleanup.push(() => off('tick', slow));
  drawTabs(); draw();
} });

// ---------- App Store ----------
app('store', { name: 'App Store', icon: 'store', color: 'c1', w: 820, h: 540, chrome: 'none', mem: 90, render(win) {
  let filter = 'all';
  const side = h('div', { class: 'side', 'data-drag': true }), main = h('div', { class: 'main', style: 'padding:12px 20px 20px;gap:14px' });
  win.body.append(side, main);
  function draw() {
    const cats = [['all', 'store', 'Discover'], ['win', 'win', 'Windows'], ['and', 'android', 'Android'], ['mac', 'mac', 'Mac'], ['lin', 'linux', 'Linux']];
    put(side, ...cats.map(([v, i, n]) => h('button', { class: 'row' + (v === filter ? ' on' : ''), onclick: () => { filter = v; draw(); } }, svg(i), n)));
    const list = Object.values(APPS).filter((a) => !a.system && !a.hidden && (filter === 'all' || a.platform === filter));
    put(main, 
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
