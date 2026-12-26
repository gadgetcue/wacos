// Screenshots and screen recording, dictation, phone notifications and StandBy.
const Extras = (() => {
  const os = $('#os');
  const stamp = () => { const d = new Date(), p = (n) => String(n).padStart(2, '0'); return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} at ${p(d.getHours())}.${p(d.getMinutes())}.${p(d.getSeconds())}`; };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));

  // ----- capture -----
  // The page is drawn into a picture by copying its markup and styles into an SVG image.
  // Web fonts do not load inside that image, so text uses the device's own font.
  function sheetText() {
    let out = '';
    for (const sh of document.styleSheets) { try { for (const r of sh.cssRules) out += r.cssText + '\n'; } catch (e) { /* a sheet from another site */ } }
    return out.replace(/&/g, '&amp;').replace(/</g, '&lt;');
  }
  function snap(scale, css) {
    const W = innerWidth, H = innerHeight, clone = os.cloneNode(true);
    const live = os.querySelectorAll('input,textarea,select,canvas,video'), copy = clone.querySelectorAll('input,textarea,select,canvas,video');
    live.forEach((e, i) => { const c = copy[i]; if (!c) return;
      if (e.tagName === 'CANVAS' || e.tagName === 'VIDEO') { const im = document.createElement('img'); im.className = e.className; im.style.cssText = e.style.cssText; im.width = e.clientWidth; im.height = e.clientHeight; if (e.tagName === 'CANVAS') { try { im.src = e.toDataURL(); } catch (x) { /* leave it empty */ } } c.replaceWith(im); }
      else if (e.tagName === 'TEXTAREA') c.textContent = e.value;
      else if (e.tagName === 'SELECT') [...c.options].forEach((o, j) => (j === e.selectedIndex ? o.setAttribute('selected', '') : o.removeAttribute('selected')));
      else if (e.type === 'password') c.setAttribute('value', '•'.repeat(e.value.length));
      else c.setAttribute('value', e.value); });
    clone.querySelectorAll('.shotui,.genie').forEach((e) => e.remove());
    clone.querySelectorAll('img').forEach((im) => { if (/^blob:/.test(im.getAttribute('src') || '')) im.removeAttribute('src'); });
    clone.style.cssText += ';position:absolute;inset:0;width:' + W + 'px;height:' + H + 'px';
    const body = getComputedStyle(document.body);
    const doc = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><foreignObject width="100%" height="100%"><div xmlns="http://www.w3.org/1999/xhtml" style="position:relative;width:${W}px;height:${H}px;overflow:hidden;font:${body.fontSize}/${body.lineHeight} system-ui,sans-serif;background:#0a0c11"><style>${css || sheetText()}*{animation:none!important;transition:none!important;caret-color:transparent}</style>${new XMLSerializer().serializeToString(clone)}</div></foreignObject></svg>`;
    return new Promise((ok, fail) => {
      const im = new Image();
      im.onload = () => { const c = document.createElement('canvas'); c.width = Math.round(W * scale); c.height = Math.round(H * scale); c.getContext('2d').drawImage(im, 0, 0, c.width, c.height); ok(c); };
      im.onerror = () => fail(new Error('The screen could not be drawn.'));
      im.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(doc);
    });
  }
  function crop(c, r, scale) {
    const o = document.createElement('canvas'); o.width = Math.max(1, Math.round(r.width * scale)); o.height = Math.max(1, Math.round(r.height * scale));
    o.getContext('2d').drawImage(c, Math.round(r.left * scale), Math.round(r.top * scale), o.width, o.height, 0, 0, o.width, o.height); return o;
  }
  // Captures are kept in the Desktop folder of Files, and a copy is offered to the device as a download.
  function keep(blob, name, kind) {
    const url = URL.createObjectURL(blob), f = { name, url, kind, size: blob.size };
    const dir = FS.kids.find((k) => k.name === pref('shotdir', 'Desktop')) || FS.kids[0];
    dir.kids.push(f); emit('files');
    if (pref('shotdl', true)) { const a = h('a', { href: url, download: name, style: 'display:none' }); document.body.append(a); a.click(); a.remove(); }
    if (pref('shotthumb', true)) {
      document.querySelectorAll('.shotthumb').forEach((e) => e.remove());
      const t = h('button', { class: 'shotthumb shotui', 'aria-label': 'Open ' + name, onclick: () => { t.remove(); openFile(f); } }, kind === 'png' ? h('img', { src: url, alt: '' }) : h('span', { style: 'display:grid;place-items:center;height:100%;color:#fff' }, svg('play', 'f')));
      os.append(t); setTimeout(() => { t.style.opacity = 0; setTimeout(() => t.remove(), 300); }, 5000);
    }
    notify(kind === 'png' ? 'camera' : 'record', 'c9', kind === 'png' ? 'Screenshot' : 'Screen Recording', 'Saved to ' + dir.name, name);
    return f;
  }
  async function shot(mode) {
    Shell.closePop(); closeBar();
    const scale = Math.min(2, window.devicePixelRatio || 1);
    let rect = null;
    if (mode === 'window') { const w = WM.front(); if (!w) return notify('camera', 'c9', 'Screenshot', 'No window to capture', 'Open an app first, or capture the entire screen.'); rect = w.el.getBoundingClientRect(); }
    if (mode === 'area') { rect = await pickArea(); if (!rect) return; }
    await wait(60);
    try {
      let c = await snap(scale);
      if (rect) c = crop(c, rect, scale);
      const flash = h('div', { class: 'flash shotui' }); os.append(flash); setTimeout(() => flash.remove(), 260);
      c.toBlob((b) => { if (b) keep(b, 'Screenshot ' + stamp() + '.png', 'png'); else notify('camera', 'c4', 'Screenshot', 'The screenshot could not be saved', 'This browser blocked the picture.'); }, 'image/png');
    } catch (e) { notify('camera', 'c4', 'Screenshot', 'The screenshot could not be taken', e.message); }
  }
  function pickArea() {
    return new Promise((done) => {
      const box = h('div', { class: 'selbox' }), veil = h('div', { class: 'selveil shotui', role: 'application', 'aria-label': 'Drag to choose the part of the screen to capture. Press Escape to cancel.' }, box,
        h('div', { class: 'selhint' }, 'Drag to select an area. Esc cancels.'));
      let sx = 0, sy = 0, r = null;
      const end = (v) => { removeEventListener('keydown', key, true); veil.remove(); done(v); };
      const key = (e) => { if (e.key === 'Escape') { e.stopPropagation(); end(null); } };
      veil.addEventListener('pointerdown', (e) => { sx = e.clientX; sy = e.clientY; veil.setPointerCapture(e.pointerId); r = { left: sx, top: sy, width: 0, height: 0 }; });
      veil.addEventListener('pointermove', (e) => { if (!r) return; r = { left: Math.min(sx, e.clientX), top: Math.min(sy, e.clientY), width: Math.abs(e.clientX - sx), height: Math.abs(e.clientY - sy) }; box.style.cssText = `left:${r.left}px;top:${r.top}px;width:${r.width}px;height:${r.height}px;display:block`; });
      veil.addEventListener('pointerup', () => end(r && r.width > 8 && r.height > 8 ? r : null));
      addEventListener('keydown', key, true); os.append(veil);
    });
  }
  // Recording: the screen is redrawn into a canvas a few times a second and the canvas is recorded as a video.
  let rec = null;
  async function record() {
    Shell.closePop(); closeBar();
    if (rec) { rec.stop(); return; }
    if (!window.MediaRecorder || !HTMLCanvasElement.prototype.captureStream) return notify('record', 'c4', 'Screen Recording', 'Recording is not available', 'This browser cannot record a video of the page.');
    const scale = Math.min(1, 1280 / innerWidth), canvas = document.createElement('canvas');
    canvas.width = Math.round(innerWidth * scale); canvas.height = Math.round(innerHeight * scale);
    const ctx = canvas.getContext('2d'); ctx.fillStyle = '#000'; ctx.fillRect(0, 0, canvas.width, canvas.height);
    const type = ['video/webm;codecs=vp9', 'video/webm;codecs=vp8', 'video/webm', 'video/mp4'].find((t) => MediaRecorder.isTypeSupported(t));
    if (!type) return notify('record', 'c4', 'Screen Recording', 'Recording is not available', 'This browser has no video format to record in.');
    let mr; const chunks = [], css = sheetText();
    try { mr = new MediaRecorder(canvas.captureStream(12), { mimeType: type }); } catch (e) { return notify('record', 'c4', 'Screen Recording', 'Recording could not start', e.message); }
    let live = true;
    rec = { stop: () => { live = false; if (mr.state !== 'inactive') mr.stop(); } };
    mr.ondataavailable = (e) => { if (e.data.size) chunks.push(e.data); };
    mr.onstop = () => { rec = null; Shell.setRec(false); const b = new Blob(chunks, { type: type.split(';')[0] }); if (b.size) keep(b, 'Screen Recording ' + stamp() + (type.includes('mp4') ? '.mp4' : '.webm'), 'video'); else notify('record', 'c4', 'Screen Recording', 'Nothing was recorded', 'The recording was empty.'); };
    mr.start(500); Shell.setRec(true);
    const t0 = Date.now(), limit = 120000;
    while (live) {
      try { const c = await snap(scale, css); ctx.drawImage(c, 0, 0, canvas.width, canvas.height); } catch (e) { /* skip this frame */ }
      if (Date.now() - t0 > limit) { notify('record', 'c9', 'Screen Recording', 'Recording stopped at two minutes', 'The preview keeps recordings short.'); rec && rec.stop(); }
      await wait(90);
    }
  }
  let bar = null;
  function closeBar() { if (bar) { bar.remove(); bar = null; } }
  function shotBar() {
    Shell.closePop(); if (bar) return closeBar();
    const b = (label, icon, run) => h('button', { 'aria-label': label, title: label, onclick: run }, svg(icon), h('span', {}, label));
    bar = h('div', { class: 'shotbar glass panel shotui', role: 'toolbar', 'aria-label': 'Screenshot and recording' },
      h('button', { class: 'pill round', 'aria-label': 'Close', onclick: closeBar }, svg('x')), h('i'),
      b('Entire Screen', 'display', () => shot('screen')), b('Window', 'windows_', () => shot('window')), b('Selection', 'crop', () => shot('area')), h('i'),
      b(rec ? 'Stop Recording' : 'Record Screen', rec ? 'stop' : 'record', () => record()), h('i'),
      h('button', { class: 'pill', onclick: () => { closeBar(); WM.open('settings', { pane: 'Screenshots' }); } }, 'Options'));
    os.append(bar);
  }

  // ----- dictation -----
  let hear = null, field = null;
  document.addEventListener('focusin', (e) => { const t = e.target; if ((t.tagName === 'TEXTAREA' || (t.tagName === 'INPUT' && /^(text|search|)$/.test(t.getAttribute('type') || ''))) && !t.closest('.shotui')) field = t; });
  const dictating = () => !!hear;
  function stopDictation() { if (!hear) return; const x = hear; hear = null; try { x.r.stop(); } catch (e) { /* already stopped */ } x.el.remove(); emit('look'); }
  function dictate() {
    Shell.closePop();
    if (hear) return stopDictation();
    if (!pref('dictation', true)) return notify('mic', 'c5', 'Dictation', 'Dictation is turned off', 'Turn it on in System Settings, under Keyboard & Dictation.');
    const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SR) return notify('mic', 'c5', 'Dictation', 'Dictation is not available here', 'This browser has no speech recognition. Chrome, Edge and Safari have it.');
    if (!field || !document.contains(field)) return notify('mic', 'c5', 'Dictation', 'Click in a text field first', 'Then press F5. Notes, Reminders and Search all work.');
    const target = field, r = new SR(), box = target.getBoundingClientRect();
    r.lang = pref('dictlang', 'English (US)') === 'English (India)' ? 'en-IN' : pref('dictlang', 'English (US)') === 'English (UK)' ? 'en-GB' : pref('dictlang', 'English (US)') === 'Hindi' ? 'hi-IN' : 'en-US';
    r.continuous = true; r.interimResults = true;
    const base = target.value, a = target.selectionStart == null ? base.length : target.selectionStart, z = target.selectionEnd == null ? a : target.selectionEnd;
    let said = '';
    const status = h('span', {}, 'Listening…');
    const el = h('div', { class: 'dict glass panel shotui', role: 'status', style: `left:${Math.max(8, Math.min(innerWidth - 230, box.left))}px;top:${Math.min(innerHeight - 60, box.bottom + 8)}px` },
      h('span', { class: 'mic' }, svg('mic')), h('span', { class: 'lv' }, [0, 1, 2, 3, 4].map((i) => h('i', { style: 'animation-delay:' + (i * -0.17) + 's' }))), status,
      h('button', { class: 'pill', style: 'height:24px', onclick: stopDictation }, 'Done'));
    const put2 = (text) => { const lead = a > 0 && !/\s$/.test(base.slice(0, a)) && text && !/^\s/.test(text) ? ' ' : ''; target.value = base.slice(0, a) + lead + text + base.slice(z); const end = a + lead.length + text.length; try { target.setSelectionRange(end, end); } catch (e) { /* not a text field */ } target.dispatchEvent(new Event('input', { bubbles: true })); };
    r.onresult = (e) => { let now = ''; for (let i = e.resultIndex; i < e.results.length; i++) { const t = e.results[i][0].transcript; if (e.results[i].isFinal) said += t; else now += t; } put2(said + now); };
    r.onerror = (e) => { const why = { 'not-allowed': 'Microphone access was blocked. Allow the microphone for this page and try again.', 'service-not-allowed': 'Microphone access was blocked. Allow the microphone for this page and try again.', 'no-speech': 'Nothing was heard.', 'audio-capture': 'No microphone was found.', network: 'Speech recognition needs an internet connection.' }[e.error] || 'Speech recognition stopped (' + e.error + ').';
      stopDictation(); notify('mic', 'c5', 'Dictation', 'Dictation stopped', why); };
    r.onend = () => { if (hear && hear.r === r) { stopDictation(); target.dispatchEvent(new Event('change', { bubbles: true })); } };
    hear = { r, el }; os.append(el);
    try { r.start(); target.focus(); emit('look'); } catch (e) { stopDictation(); notify('mic', 'c5', 'Dictation', 'Dictation could not start', e.message); }
  }

  // ----- phone notifications -----
  // No phone is really connected: pairing is acted out and the messages are samples.
  const SAMPLES = [['Messages', 'chat', 'c2', 'Sample contact', 'Are we still on for lunch today?', true], ['Calls', 'phone', 'c2', 'Missed call', 'Sample contact called you.', false], ['Mail', 'mail', 'c1', 'Sample sender', 'Your order is on its way.', false], ['Chat', 'chat', 'c3', 'Sample group', 'Sam: Sent a photo', true]];
  let phoneTimer = null, sent = 0;
  function phoneSample(i) {
    const p = state.phone; if (!p.paired || !p.on) return false;
    const pool = SAMPLES.filter((s) => p.apps[s[0]] !== false); if (!pool.length) return false;
    const s = i == null ? pool[sent++ % pool.length] : SAMPLES[i];
    notify(s[1], s[2], 'Phone · ' + s[0], s[3], s[4], { phone: true, reply: s[5] ? (text) => notify(s[1], s[2], 'Phone · ' + s[0], 'Reply sent from your phone', '“' + text + '”', { phone: true }) : null });
    return true;
  }
  function phoneLoop() {
    clearInterval(phoneTimer); if (!state.phone.paired) return;
    let n = 0; phoneTimer = setInterval(() => { if (n++ >= 3 || !state.phone.paired) return clearInterval(phoneTimer); if ($('#login').hidden && !standing) phoneSample(); }, 75000);
  }
  function pair(done) {
    const code = String(Math.floor(100000 + Math.random() * 900000));
    dialog({ icon: 'phone', color: 'c2', title: 'Pair your phone', text: 'On a real WacOS computer you would open WacOS Link on your phone and type this code. No phone is connected in this preview, so pressing Pair just shows how it works.',
      body: h('div', { style: 'font-size:34px;font-weight:600;letter-spacing:.18em;margin-top:14px;font-variant-numeric:tabular-nums' }, code.slice(0, 3) + ' ' + code.slice(3)),
      buttons: [{ label: 'Cancel' }, { label: 'Pair', primary: true, run: () => { state.phone.paired = true; state.phone.on = true; save(); emit('look'); done && done(); setTimeout(() => phoneSample(), 2500); phoneLoop(); } }] });
  }
  function unpair() { state.phone.paired = false; save(); clearInterval(phoneTimer); emit('look'); }
  phoneLoop();

  // ----- StandBy -----
  let standing = null, lastMove = Date.now();
  ['pointermove', 'pointerdown', 'keydown', 'wheel'].forEach((e) => addEventListener(e, () => { lastMove = Date.now(); }, { passive: true, capture: true }));
  function standBy() {
    if (standing) return; Shell.closePop(); closeBar();
    const sc = scope(); let page = Math.min(2, pref('sbpage', 0));
    const stage = h('div', { class: 'sbpage' }), dots = h('div', { class: 'sbdots', role: 'group', 'aria-label': 'StandBy pages' }), live = h('div', { class: 'sblive' });
    const el = h('div', { class: 'standby', role: 'dialog', 'aria-label': 'StandBy. Click or press Escape to return to the desktop.' }, stage, live, dots, h('div', { class: 'sbhint' }, 'Click to return · Arrow keys change the view'));
    const exit = () => { if (!standing) return; standing = null; sc.end(); removeEventListener('keydown', key, true); el.classList.add('out'); setTimeout(() => el.remove(), 260); lastMove = Date.now(); };
    const go = (p) => { page = (p + 3) % 3; setPref('sbpage', page); draw(); };
    const key = (e) => { e.stopPropagation(); e.preventDefault(); if (e.key === 'ArrowRight') go(page + 1); else if (e.key === 'ArrowLeft') go(page - 1); else exit(); };
    let sx = null;
    el.addEventListener('pointerdown', (e) => { sx = e.clientX; });
    el.addEventListener('pointerup', (e) => { if (e.target.closest('.sbdots')) return; const dx = e.clientX - (sx == null ? e.clientX : sx); if (Math.abs(dx) > 50) go(page + (dx < 0 ? 1 : -1)); else exit(); });
    const hm = (d) => d.toLocaleTimeString('en', { hour: 'numeric', minute: '2-digit' }).replace(/\s?[AP]M/, '');
    function draw() {
      sc.end();
      const d = new Date(), night = pref('sbnight', true) && (state.night || d.getHours() >= 22 || d.getHours() < 6);
      el.classList.toggle('red', night);
      put(dots, ...['Clock and calendar', 'Photo', 'Large clock'].map((n, i) => h('button', { 'aria-label': n, 'aria-pressed': String(i === page), onclick: () => go(i) })));
      if (page === 0) {
        put(stage, h('div', { class: 'sbhalf' }, h('div', { class: 'sbface' }, Shell.clockFace(sc))),
          h('div', { class: 'sbhalf' }, h('div', { class: 'sbcal' }, h('div', { class: 'sbmonth' }, d.toLocaleDateString('en', { month: 'long' }).toUpperCase()), Shell.monthGrid(d))));
      } else if (page === 1) {
        const t = h('div', { class: 'sbtime' }), dt = h('div', { class: 'sbdate' });
        const u = () => { const n = new Date(); t.textContent = hm(n); dt.textContent = n.toLocaleDateString('en', { weekday: 'long', day: 'numeric', month: 'long' }); }; sc.on('tick', u); u();
        put(stage, h('div', { class: 'sbphoto wall w' + state.wallpaper }), h('div', { class: 'sbover' }, t, dt));
      } else {
        const t = h('div', { class: 'sbbig' }), dt = h('div', { class: 'sbdate' });
        const u = () => { const n = new Date(); t.textContent = hm(n); dt.textContent = n.toLocaleDateString('en', { weekday: 'short', day: 'numeric', month: 'short' }).toUpperCase(); }; sc.on('tick', u); u();
        put(stage, h('div', { class: 'sbcol' }, dt, t));
      }
      const strip = () => put(live, Timer.on ? h('span', {}, svg('timer'), fmtClock(Timer.left)) : null, Media.on ? h('span', {}, svg('music'), Media.cur[0] + ' · ' + Media.cur[1]) : null);
      sc.on('timer', strip); sc.on('media', strip); strip();
    }
    standing = el; os.append(el); addEventListener('keydown', key, true); draw();
  }
  on('tick', () => {
    const m = { 'Never': 0, '1 minute': 1, '5 minutes': 5, '15 minutes': 15 }[pref('sbidle', '5 minutes')];
    if (m && !standing && !rec && Date.now() - lastMove > m * 60000 && $('#login').hidden && $('#boot').hidden) standBy();
  });

  // ----- keys -----
  addEventListener('keydown', (e) => {
    if (standing) return;
    const cmd = e.ctrlKey || e.metaKey;
    if (cmd && e.shiftKey && e.code === 'Digit3') { e.preventDefault(); shot('screen'); }
    else if (cmd && e.shiftKey && e.code === 'Digit4') { e.preventDefault(); shot('area'); }
    else if (cmd && e.shiftKey && e.code === 'Digit5') { e.preventDefault(); shotBar(); }
    else if (e.key === 'F5') { e.preventDefault(); dictate(); }
    else if (e.key === 'F6') { e.preventDefault(); standBy(); }
    else if (e.key === 'Escape' && bar) closeBar();
  });
  return { shot, shotBar, record, recording: () => !!rec, dictate, dictating, pair, unpair, phoneSample, standBy, SAMPLES };
})();
