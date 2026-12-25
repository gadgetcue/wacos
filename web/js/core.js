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
const ic = (name, color, size) => h('span', { class: 'ic ' + color + ' ' + (size || '') }, svg(name));
const tagFor = (p) => p ? h('span', { class: 'tag t-' + p }, PLATFORM[p]) : null;
const PLATFORM = { win: 'Windows', and: 'Android', mac: 'Mac', lin: 'Linux' };

const KEY = 'wacos-preview-v1';
const defaults = {
  theme: 'light', accent: 0, noglass: false, nomotion: false, wallpaper: 0,
  dockSize: 52, magnify: true, installed: [], notes: 'Welcome to WacOS.\n\nThis note is saved in your browser.',
  layers: { win: true, and: true, mac: false }, focus: false, wifi: true, bt: true,
  brightness: 100, volume: 45, night: false, prefs: {},
};
let state = Object.assign({}, defaults);
try {
  const saved = JSON.parse(localStorage.getItem(KEY) || '{}');
  state = Object.assign(state, saved, { layers: Object.assign({}, defaults.layers, saved.layers), prefs: Object.assign({}, saved.prefs) });
} catch (e) { /* storage unavailable: run with defaults */ }
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

// Tiny event bus so panels can redraw when something changes.
const listeners = {};
function on(evt, fn) { (listeners[evt] = listeners[evt] || []).push(fn); }
function emit(evt) { (listeners[evt] || []).slice().forEach((fn) => fn()); }
function off(evt, fn) { listeners[evt] = (listeners[evt] || []).filter((f) => f !== fn); }

const ACCENTS = [['#0060df', '#6cb0ff'], ['#7a3fe0', '#b79cff'], ['#c2255c', '#ff8fb3'], ['#c2410c', '#ffa36b'], ['#1a7f3c', '#6fdc95'], ['#52596b', '#b6bccb']];
const darkQuery = window.matchMedia('(prefers-color-scheme: dark)');
function isDark() { return state.theme === 'dark' || (state.theme === 'auto' && darkQuery.matches); }
function applyLook() {
  const os = $('#os'), dark = isDark();
  os.classList.toggle('dark', dark);
  os.classList.toggle('noglass', state.noglass);
  os.classList.toggle('nomotion', state.nomotion);
  os.style.setProperty('--acc', ACCENTS[state.accent][dark ? 1 : 0]);
  os.style.setProperty('--dock', state.dockSize + 'px');
  $('#wall').className = 'wall w' + state.wallpaper;
  $('#dock').classList.toggle('mag', state.magnify);
  $('#dim').style.opacity = (100 - state.brightness) / 100 * 0.6;
  $('#night').hidden = !state.night;
  save(); emit('look');
}
darkQuery.addEventListener('change', applyLook);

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
  notify('pulse', 'c2', 'System', 'Starting the ' + PLATFORM[p] + ' layer', 'It starts only when an app needs it.');
  setTimeout(() => { running[p] = true; emit('layers'); then(); }, 700);
}
function layerIdleCheck(p) {
  if (!p || p === 'lin' || !running[p]) return;
  if (WM.list().some((w) => APPS[w.app].platform === p)) return;
  clearTimeout(sleepTimers[p]);
  sleepTimers[p] = setTimeout(() => {
    if (WM.list().some((w) => APPS[w.app].platform === p)) return;
    running[p] = false; emit('layers');
    notify('pulse', 'c2', 'System', PLATFORM[p] + ' layer went to sleep', 'Its memory was freed. In this preview that takes 8 seconds.');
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
function notify(icon, color, app, title, text) {
  notifications.unshift({ icon, color, app, title, text, at: new Date() });
  emit('notes');
  if (state.focus) return;
  const t = h('div', { class: 'toast glass' }, ic(icon, color, 's'),
    h('div', {}, h('div', { class: 'b' }, title), h('div', { class: 'mut' }, text)));
  $('#toasts').append(t);
  setTimeout(() => { t.style.opacity = 0; setTimeout(() => t.remove(), 250); }, 4200);
}

// A small in-page dialog. buttons: [{label, primary, run}]
function dialog(opts) {
  const close = () => scrim.remove();
  const sheet = h('div', { class: 'sheet glass', role: 'dialog', 'aria-modal': 'true', 'aria-label': opts.title },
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
function toggle(checked, label, onchange) {
  const b = h('button', { class: 'sw', role: 'switch', 'aria-checked': String(!!checked), 'aria-label': label, onclick: () => {
    const v = b.getAttribute('aria-checked') !== 'true';
    b.setAttribute('aria-checked', String(v)); onchange(v);
  } });
  return b;
}
