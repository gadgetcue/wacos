// Core helpers, saved settings and the simulated "app layers".
const $ = (s, r) => (r || document).querySelector(s);

// h('div', {class:'x', onclick:fn}, child, 'text') builds a DOM node.
function h(tag, props, ...kids) {
  const el = document.createElement(tag);
  for (const k in props || {}) {
    const v = props[k];
    if (v == null || v === false) continue;
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'style') el.style.cssText = v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const kid of kids.flat(Infinity)) {
    if (kid == null || kid === false) continue;
    el.append(kid.nodeType ? kid : String(kid));
  }
  return el;
}
// put(el, ...kids) replaces an element's children; nested arrays are flattened and empty values skipped.
function put(el, ...kids) { el.replaceChildren(...kids.flat(Infinity).filter((k) => k != null && k !== false)); }
const ic = (name, color, size) => { const a = artIcon(name, color); return a ? h('span', { class: 'ic art ' + (size || ''), style: 'background:' + a[0] }, a[1]) : h('span', { class: 'ic ' + color + ' ' + (size || '') }, svg(name)); };
const tagFor = (p) => p ? h('span', { class: 'tag t-' + p }, PLATFORM[p]) : null;
const PLATFORM = { win: 'Windows', and: 'Android', mac: 'Mac', lin: 'Linux' };

const KEY = 'wacos-preview-v2';
const defaults = {
  theme: 'dark', accent: 0, glass: 'clear', noglass: false, nomotion: false, wallpaper: 0,
  dockSize: 38, magnify: true, magAmount: 1.6, dockShow: true, dockHide: false, dockLock: false, lpBtn: true, minInDock: true,
  island: true, stats: true, widgetsOn: true, stage: false, ccSize: {},
  tint: 0, lens: true, rim: true, grain: true, winglass: true,
  folders: { util: { name: 'Utilities', apps: ['terminal', 'calc', 'monitor'] } },
  phone: { paired: false, on: true, apps: { Messages: true, Calls: true, Mail: true, Chat: true } },
  installed: [], notes: 'Welcome to WacOS.\n\nThis note is saved in your browser.',
  layers: { win: true, and: true, mac: false }, focus: false, wifi: true, bt: true, saver: false, share: false, rec: false, mute: false,
  brightness: 100, volume: 45, night: false, prefs: {},
  pinned: ['files', 'notes', 'browser', 'calendar', 'photos', 'reminders', 'store', 'folder:util', 'settings'],
  widgets: [{ k: 'calendar', s: 'm' }, { k: 'clock', s: 's' }, { k: 'weather', s: 's' }, { k: 'timer', s: 's' }, { k: 'memory', s: 's' }, { k: 'music', s: 'm' }],
  cc: ['wifi', 'media', 'bt', 'share', 'focus', 'night', 'mirror', 'record', 'dark', 'note', 'settings', 'saver', 'timer', 'stage', 'shot', 'display', 'sound'],
  v: 3,
  reminders: [{ t: 'Drag a Dock icon to reorder it', done: false, list: 'Reminders' }, { t: 'Click the island at the top of the screen', done: false, flag: true, list: 'Reminders' }],
  lists: ['Reminders'],
};
let state = JSON.parse(JSON.stringify(defaults));
try {
  const saved = JSON.parse(localStorage.getItem(KEY) || '{}');
  state = Object.assign(state, saved, { layers: Object.assign({}, defaults.layers, saved.layers), prefs: Object.assign({}, saved.prefs), phone: Object.assign({}, defaults.phone, saved.phone) });
  // Settings saved by an earlier version of the preview: add the newer controls and the Utilities folder once.
  if (saved.pinned && saved.v !== 3) {
    state.v = 3; state.rec = false;
    const at = state.cc.indexOf('display');
    ['stage', 'shot'].forEach((id) => { if (!state.cc.includes(id)) state.cc.splice(at < 0 ? state.cc.length : at, 0, id); });
    if (!saved.folders) {
      const i = state.pinned.indexOf('terminal'), j = state.pinned.indexOf('calc');
      if (i >= 0 && j >= 0) { state.pinned[Math.min(i, j)] = 'folder:util'; state.pinned.splice(Math.max(i, j), 1); } else state.folders = {};
    }
  }
  if (saved.tint == null && saved.glass === 'tinted') state.tint = 70;
  state.rec = false;
} catch (e) { /* storage unavailable: run with defaults */ }
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

// Tiny event bus so panels can redraw when something changes.
const listeners = {};
function on(evt, fn) { (listeners[evt] = listeners[evt] || []).push(fn); }
function emit(evt) { (listeners[evt] || []).slice().forEach((fn) => fn()); }
function off(evt, fn) { listeners[evt] = (listeners[evt] || []).filter((f) => f !== fn); }
// A scope collects subscriptions so a panel can drop them all when it closes.
function scope() { const subs = []; return { on(evt, fn) { on(evt, fn); subs.push([evt, fn]); }, end() { subs.splice(0).forEach(([e, f]) => off(e, f)); } }; }

// System accent colours.
const ACCENTS = ['#0a84ff', '#bf5af2', '#ff375f', '#ff453a', '#ff9f0a', '#34c759', '#8e8e93'];
const darkQuery = window.matchMedia('(prefers-color-scheme: dark)');
function isDark() { return state.theme === 'dark' || (state.theme === 'auto' && darkQuery.matches); }
function applyLook() {
  const os = $('#os'), dark = isDark();
  os.classList.toggle('dark', dark);
  // Clear to Tinted: the glass and panels take more of their own colour as the amount goes up.
  const t = Math.max(0, Math.min(100, state.tint)) / 100, rgb = dark ? ['32,32,36', '36,38,48'] : ['246,246,249', '246,246,249'];
  ['--glass', '--panel'].forEach((v, i) => (state.noglass ? os.style.removeProperty(v) : os.style.setProperty(v, `rgba(${rgb[i]},${(0.5 + i * 0.07 + t * 0.36).toFixed(2)})`)));
  os.style.setProperty('--lensblur', (9 + t * 16).toFixed(0) + 'px');
  os.classList.toggle('norim', !state.rim);
  os.classList.toggle('solidwin', !state.winglass);
  os.classList.toggle('noglass', state.noglass);
  os.classList.toggle('nomotion', state.nomotion);
  os.style.setProperty('--acc', ACCENTS[state.accent] || ACCENTS[0]);
  os.style.setProperty('--dock', state.dockSize + 'px');
  $('#wall').className = 'wall w' + state.wallpaper;
  $('#dock').hidden = !state.dockShow;
  $('#dim').style.opacity = (100 - state.brightness) / 100 * 0.6;
  $('#night').hidden = !state.night;
  save(); emit('look');
}
darkQuery.addEventListener('change', applyLook);

// One clock for everything that ticks: menu bar, widgets, timer, player.
const fmtClock = (s) => String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(Math.floor(s % 60)).padStart(2, '0');
const Timer = { total: 300, left: 300, on: false,
  start() { if (!this.left) this.left = this.total; this.on = true; emit('timer'); },
  stop() { this.on = false; emit('timer'); },
  reset() { this.on = false; this.left = this.total; emit('timer'); },
  set(sec) { this.total = this.left = sec; emit('timer'); } };
// The player is a stand-in: no sound plays. Track names are made up.
const Media = { tracks: [['Dune Drive', 'Sample Artist', 246], ['Night Layers', 'Sample Artist', 198], ['Glass Hour', 'Another Artist', 221]], i: 0, pos: 3, on: true,
  get cur() { return this.tracks[this.i]; },
  toggle() { this.on = !this.on; emit('media'); },
  skip(d) { this.i = (this.i + d + this.tracks.length) % this.tracks.length; this.pos = 0; emit('media'); } };
const Stats = { cpu: 24, net: 2 };
let ticks = 0;
setInterval(() => {
  ticks++;
  if (Timer.on) { Timer.left--; if (Timer.left <= 0) { Timer.left = 0; Timer.on = false; notify('timer', 'c3', 'Timer', 'Timer finished', 'Your ' + fmtClock(Timer.total) + ' timer is done.'); } emit('timer'); }
  if (Media.on) { Media.pos++; if (Media.pos >= Media.cur[2]) Media.skip(1); else emit('media'); }
  if (ticks % 2 === 0) { Stats.cpu = Math.max(4, Math.min(92, Math.round(Stats.cpu + (Math.random() - 0.5) * 14 + (WM.list().length * 3 + 14 - Stats.cpu) * 0.2))); Stats.net = Math.round(Math.random() * Math.random() * 14); }
  emit('tick');
}, 1000);

// App layers: Linux is always on. The others start on demand and sleep when idle.
const LAYER_MEM = { win: 310, and: 380, mac: 260 };
const running = { win: false, and: false, mac: false };
const sleepTimers = {};
function layerStatus(p) {
  if (p === 'lin') return 'Always on';
  if (!state.layers[p]) return 'Off';
  return running[p] ? 'Running' : 'Asleep';
}
function wakeLayer(p, then) {
  clearTimeout(sleepTimers[p]);
  if (!p || p === 'lin' || running[p]) return then();
  notify('layers', 'c2', 'System', 'Starting the ' + PLATFORM[p] + ' layer', 'It starts only when an app needs it.');
  setTimeout(() => { running[p] = true; emit('layers'); then(); }, 700);
}
function layerIdleCheck(p) {
  if (!p || p === 'lin' || !running[p]) return;
  if (WM.list().some((w) => APPS[w.app].platform === p)) return;
  clearTimeout(sleepTimers[p]);
  sleepTimers[p] = setTimeout(() => {
    if (WM.list().some((w) => APPS[w.app].platform === p)) return;
    running[p] = false; emit('layers');
    notify('layers', 'c2', 'System', PLATFORM[p] + ' layer went to sleep', 'Its memory was freed. In this preview that takes 8 seconds.');
  }, 8000);
}
// Simulated memory, in MB. These numbers are illustrative.
function memoryUsed() {
  let mb = 620;
  WM.list().forEach((w) => { mb += APPS[w.app].mem || 40; });
  for (const p in running) if (running[p]) mb += LAYER_MEM[p];
  return mb;
}
const fmtMem = (mb) => mb >= 1000 ? (mb / 1000).toFixed(1) + ' GB' : mb + ' MB';

const notifications = [];
// Banners drop from the island at the top centre, like MacDock's.
// opts.phone marks a notification passed on from the paired phone; opts.reply(text) adds a reply field.
function notify(icon, color, app, title, text, opts) {
  opts = opts || {};
  notifications.unshift({ icon, color, app, title, text, at: new Date(), phone: !!opts.phone });
  emit('notes');
  if (state.focus) return;
  document.querySelectorAll('.banner').forEach((b) => b.remove());
  const badge = h('span', { style: 'position:relative;display:flex;flex:none' }, ic(icon, color), opts.phone ? h('span', { class: 'pbadge', title: 'From your phone' }, svg('phone')) : null);
  const words = h('div', { style: 'min-width:0;flex:1' }, h('div', { class: 'xs', style: 'opacity:.6;letter-spacing:.04em' }, app.toUpperCase()), h('div', { class: 'b' }, title), h('div', { style: 'opacity:.8' }, text));
  let t, timer;
  const gone = () => { t.style.opacity = 0; setTimeout(() => t.remove(), 250); };
  if (opts.reply) {
    const inp = h('input', { class: 'field', placeholder: 'Reply', 'aria-label': 'Reply to ' + title, style: 'flex:1;height:30px;border-radius:999px;background:#2a2a2e;padding:0 12px', onfocus: () => clearTimeout(timer) });
    t = h('div', { class: 'banner reply', role: 'status' }, h('button', { class: 'bmain', 'aria-label': 'Dismiss notification', onclick: () => t.remove() }, badge, words),
      h('form', { onsubmit: (e) => { e.preventDefault(); if (!inp.value.trim()) return; const said = inp.value.trim(); t.remove(); opts.reply(said); } }, inp, h('button', { class: 'pill pri', style: 'height:30px' }, 'Send')));
  } else t = h('button', { class: 'banner', 'aria-label': 'Dismiss notification', onclick: () => t.remove() }, badge, words);
  $('#toasts').append(t);
  timer = setTimeout(gone, opts.reply ? 9000 : 4200);
}

// A small in-page dialog. buttons: [{label, primary, run}]
function dialog(opts) {
  const close = () => scrim.remove();
  const sheet = h('div', { class: 'sheet glass panel', role: 'dialog', 'aria-modal': 'true', 'aria-label': opts.title },
    h('div', { style: 'display:flex;justify-content:center' }, ic(opts.icon || 'info', opts.color || 'c1', 'l')),
    h('h1', { style: 'font-size:19px;margin-top:14px' }, opts.title),
    h('p', { class: 'mut', style: 'font-size:14px;margin-top:8px' }, opts.text),
    opts.body || null,
    h('div', { style: 'display:flex;gap:12px;margin-top:22px' }, (opts.buttons || [{ label: 'OK', primary: true }]).map((b) =>
      h('button', { class: 'pill big' + (b.primary ? ' pri' : ''), style: 'flex:1', onclick: () => { close(); b.run && b.run(); } }, b.label))));
  const scrim = h('div', { class: 'scrim light', onkeydown: (e) => { if (e.key === 'Escape') close(); } }, sheet);
  $('#layer').append(scrim);
  const btn = sheet.querySelector('.pri') || sheet.querySelector('button');
  btn && btn.focus();
  return close;
}
// A slider whose filled part follows its value.
function range(min, max, value, label, oninput, style) {
  const r = h('input', { type: 'range', min, max, value, 'aria-label': label, style: style || '' });
  const fill = () => r.style.setProperty('--v', ((r.value - min) / (max - min) * 100) + '%');
  r.addEventListener('input', () => { fill(); oninput(+r.value); }); fill();
  return r;
}
function toggle(checked, label, onchange) {
  const b = h('button', { class: 'sw', role: 'switch', 'aria-checked': String(!!checked), 'aria-label': label, onclick: () => {
    const v = b.getAttribute('aria-checked') !== 'true';
    b.setAttribute('aria-checked', String(v)); onchange(v);
  } });
  return b;
}
