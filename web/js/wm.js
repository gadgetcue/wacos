// Window manager: open, focus, drag, resize, minimize, zoom, overview.
const WM = (() => {
  const wins = [];
  let z = 10, seq = 0, overview = false;
  const TOP = 30;
  const area = () => $('#windows');
  const list = () => wins.slice();
  const front = () => wins.filter((w) => !w.minimized).sort((a, b) => b.z - a.z)[0];

  function focus(w) {
    if (!w) { emit('focus'); return; }
    if (w.minimized) { w.minimized = false; w.el.classList.remove('min'); w.el.style.transform = ''; }
    w.z = ++z; w.el.style.zIndex = w.z;
    wins.forEach((o) => o.el.classList.toggle('front', o === w));
    emit('focus'); emit('wins');
  }
  function close(w) {
    const i = wins.indexOf(w); if (i < 0) return;
    wins.splice(i, 1);
    (w.cleanup || []).forEach((fn) => fn());
    w.el.classList.add('enter');
    setTimeout(() => w.el.remove(), 180);
    layerIdleCheck(APPS[w.app].platform);
    focus(front()); emit('wins');
  }
  function minimize(w) {
    // Genie-style: the window is pulled down into its Dock icon (a squeeze, without the curved warp).
    const icon = document.querySelector('#dock [data-app="' + w.app + '"]') || document.querySelector('#dock [data-id="trash"]'), r = w.el.getBoundingClientRect();
    const d = icon ? icon.getBoundingClientRect() : { left: innerWidth / 2, width: 0, top: innerHeight };
    w.el.style.transform = `translate(${d.left + d.width / 2 - (r.left + r.width / 2)}px,${d.top - r.bottom}px) scale(.05,.08)`;
    w.minimized = true; w.el.classList.add('min'); focus(front()); emit('wins');
  }
  function zoom(w) {
    const s = w.el.style;
    if (w.restore) { Object.assign(s, w.restore); w.restore = null; w.el.classList.remove('max'); }
    else {
      w.restore = { left: s.left, top: s.top, width: s.width, height: s.height };
      Object.assign(s, { left: '0px', top: TOP + 'px', width: innerWidth + 'px', height: (innerHeight - TOP) + 'px' });
      w.el.classList.add('max');
    }
    emit('wins');
  }

  // open(appId, args): single-window apps are focused if already open.
  function open(appId, args) {
    const app = APPS[appId]; if (!app) return;
    if (app.platform && app.platform !== 'lin' && !state.layers[app.platform]) {
      dialog({ icon: app.icon, color: app.color, title: 'Turn on the ' + PLATFORM[app.platform] + ' layer?',
        text: app.name + ' is a ' + PLATFORM[app.platform] + ' app. Its layer is off' + (app.platform === 'mac' ? ' because Mac support is experimental.' : '.'),
        buttons: [{ label: 'Cancel' }, { label: 'Turn On and Open', primary: true, run: () => { state.layers[app.platform] = true; save(); emit('layers'); open(appId, args); } }] });
      return;
    }
    const existing = wins.find((w) => w.app === appId);
    if (existing && !app.multi) { focus(existing); existing.onargs && existing.onargs(args); return; }
    wakeLayer(app.platform, () => create(appId, app, args));
  }
  function create(appId, app, args) {
    const small = innerWidth < 700;
    const wd = Math.min(app.w || 720, innerWidth - 16), ht = Math.min(app.h || 480, innerHeight - TOP - 90);
    const n = wins.length;
    // Open clear of the widget column when there is room for both.
    const minL = state.widgetsOn && innerWidth > 1100 ? 340 : 8;
    const left = small ? 8 : Math.max(8, Math.min(innerWidth - wd - 8, minL + Math.max(0, (innerWidth - minL - wd) / 2 - 70) + (n % 6) * 28));
    const top = small ? TOP + 6 : Math.max(TOP + 6, (innerHeight - ht) / 2 - 50 + (n % 6) * 24);
    const w = { id: ++seq, app: appId, cleanup: [], minimized: false };
    const body = h('div', { class: 'wbody' });
    const lights = h('div', { class: 'tl' },
      h('button', { 'aria-label': 'Close window', onclick: () => close(w) }),
      h('button', { 'aria-label': 'Minimize window', onclick: () => minimize(w) }),
      h('button', { 'aria-label': 'Zoom window', onclick: () => zoom(w) }));
    w.titleEl = h('span', { class: 'b' }, app.name);
    const bar = app.chrome === 'none' ? null : h('div', { class: 'wbar', 'data-drag': true }, w.titleEl, h('span', { class: 'sp' }), tagFor(app.system ? null : app.platform));
    w.el = h('section', { class: 'win enter', 'aria-label': app.name, style: `left:${left}px;top:${top}px;width:${wd}px;height:${ht}px` },
      lights, bar, body, h('div', { class: 'rs' }));
    w.body = body;
    w.setTitle = (t) => { w.titleEl.textContent = t; };
    w.el.addEventListener('pointerdown', (e) => {
      if (overview) return;
      if (front() !== w) focus(w);
      if (e.target.classList.contains('rs')) return drag(e, w, 'size');
      if (e.target.closest('[data-drag]') && !e.target.closest('button,input,textarea,select,a,.tl')) drag(e, w, 'move');
    });
    w.el.addEventListener('click', () => { if (overview) { toggleOverview(); focus(w); } }, true);
    wins.push(w); area().append(w.el);
    app.render(w, args || {});
    requestAnimationFrame(() => w.el.classList.remove('enter'));
    focus(w);
  }
  function drag(e, w, mode) {
    if (w.restore) return;
    e.preventDefault();
    const r = w.el.getBoundingClientRect(), sx = e.clientX, sy = e.clientY, s = w.el.style;
    w.el.style.transition = 'none';
    const move = (ev) => {
      const dx = ev.clientX - sx, dy = ev.clientY - sy;
      if (mode === 'move') {
        s.left = Math.max(-r.width + 80, Math.min(innerWidth - 80, r.left + dx)) + 'px';
        s.top = Math.max(TOP, Math.min(innerHeight - 60, r.top + dy)) + 'px';
      } else {
        s.width = Math.max(280, r.width + dx) + 'px';
        s.height = Math.max(180, r.height + dy) + 'px';
      }
    };
    const up = () => { w.el.style.transition = ''; removeEventListener('pointermove', move); removeEventListener('pointerup', up); removeEventListener('pointercancel', up); };
    addEventListener('pointermove', move); addEventListener('pointerup', up); addEventListener('pointercancel', up);
  }

  // Overview: lay every window out in a grid; click one to bring it forward.
  function toggleOverview() {
    overview = !overview;
    const shown = wins;
    if (overview && !shown.length) { overview = false; notify('grid', 'c9', 'Mission Control', 'No windows are open', 'Open an app from the Dock first.'); return; }
    $('#os').classList.toggle('overview', overview);
    put($('#ovlabs'));
    const cols = Math.ceil(Math.sqrt(shown.length)), rows = Math.ceil(shown.length / cols);
    const cw = innerWidth / cols, ch = (innerHeight - TOP - 110) / rows;
    shown.forEach((w, i) => {
      w.el.classList.toggle('ov', overview);
      if (!overview) { w.el.style.transform = w.minimized ? 'translateY(60vh) scale(.05,.08)' : ''; w.el.classList.toggle('min', w.minimized); return; }
      w.el.classList.remove('min');
      const r = { w: w.el.offsetWidth, h: w.el.offsetHeight, l: w.el.offsetLeft, t: w.el.offsetTop };
      const sc = Math.min(1, (cw - 40) / r.w, (ch - 40) / r.h);
      const cx = (i % cols + 0.5) * cw, cy = TOP + 20 + (Math.floor(i / cols) + 0.5) * ch;
      w.el.style.transform = `translate(${cx - (r.l + r.w / 2)}px,${cy - (r.t + r.h / 2)}px) scale(${sc})`;
      const a = APPS[w.app];
      $('#ovlabs').append(h('div', { class: 'ovlab', style: `left:${cx}px;top:${cy + r.h * sc / 2 + 8}px` }, ic(a.icon, a.color), a.name));
    });
  }
  addEventListener('resize', () => wins.forEach((w) => { if (w.restore) { w.el.style.width = innerWidth + 'px'; w.el.style.height = (innerHeight - TOP) + 'px'; } }));
  return { open, close, focus, minimize, zoom, list, front, toggleOverview, isOverview: () => overview };
})();
