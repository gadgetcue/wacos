// Liquid Glass with edge bending, after MacDock's GlassLens: the backdrop is blurred, then bent
// near the edges as if by a lens (index 1.5) with a slight colour split, and a little grain is added.
// It runs as an SVG filter used as the backdrop filter, which only Chromium browsers accept;
// elsewhere the glass keeps its plain blur.
const Glass = (() => {
  const can = /Chrome\/|Chromium\//.test(navigator.userAgent) && !/Firefox\//.test(navigator.userAgent);
  const NS = 'http://www.w3.org/2000/svg';
  const holder = document.createElementNS(NS, 'svg');
  holder.setAttribute('width', '0'); holder.setAttribute('height', '0'); holder.setAttribute('aria-hidden', 'true'); holder.id = 'lensdefs';
  holder.style.cssText = 'position:absolute;width:0;height:0;pointer-events:none';
  const defs = document.createElementNS(NS, 'defs'); holder.append(defs);
  const made = new Map(), pending = new Set();
  let timer = 0;

  // The lens map: red holds the sideways shift and green the vertical shift, 128 meaning none.
  // Inside a band along the edge each point looks further into the glass; the pull grows toward the rim
  // the way light bends through a rounded edge of glass with refractive index 1.5.
  function lensMap(w, h, r, band) {
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const ctx = c.getContext('2d'), img = ctx.createImageData(w, h), d = img.data, hx = w / 2, hy = h / 2, n = 1.5;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const px = x + 0.5 - hx, py = y + 0.5 - hy, qx = Math.abs(px) - (hx - r), qy = Math.abs(py) - (hy - r);
      let dist, nx = 0, ny = 0; // dist: how far inside the edge; (nx, ny): the direction pointing out
      if (qx > 0 && qy > 0) { const l = Math.hypot(qx, qy) || 1; dist = r - l; nx = qx / l * Math.sign(px); ny = qy / l * Math.sign(py); }
      else if (qx > qy) { dist = r - qx; nx = Math.sign(px); } else { dist = r - qy; ny = Math.sign(py); }
      let m = 0;
      if (dist >= 0 && dist < band) {
        const t = 1 - dist / band, slope = t / Math.sqrt(Math.max(1e-3, 1 - t * t * 0.96)); // slope of a rounded bezel
        const inAng = Math.atan(slope), outAng = Math.asin(Math.min(1, Math.sin(inAng) / n));
        m = Math.min(1, Math.tan(inAng - outAng) * 1.25);
      }
      const i = (y * w + x) * 4;
      d[i] = 128 - nx * m * 127; d[i + 1] = 128 - ny * m * 127; d[i + 2] = 128; d[i + 3] = 255;
    }
    ctx.putImageData(img, 0, 0); return c.toDataURL('image/png');
  }
  const el = (tag, attrs) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); return e; };
  function filterFor(w, h, r, grain) {
    const id = `lens-${w}-${h}-${r}-${grain ? 1 : 0}`;
    if (made.has(id)) return id;
    if (made.size > 70) { const live = new Set([...document.querySelectorAll('[data-lens]')].map((e) => e.dataset.lens)); for (const [k, f] of made) if (!live.has(k)) { f.remove(); made.delete(k); } }
    const band = Math.max(6, Math.min(18, Math.round(Math.min(w, h) * 0.3))), scale = band * 2.2;
    const f = el('filter', { id, x: 0, y: 0, width: w, height: h, filterUnits: 'userSpaceOnUse', primitiveUnits: 'userSpaceOnUse', 'color-interpolation-filters': 'sRGB' });
    const img = el('feImage', { x: 0, y: 0, width: w, height: h, preserveAspectRatio: 'none', result: 'map' });
    img.setAttribute('href', lensMap(w, h, r, band));
    f.append(img);
    // The three colours bend by slightly different amounts, which leaves a faint fringe at the rim.
    [['r', 1.06, '1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0'], ['g', 1, '0 0 0 0 0 0 1 0 0 0 0 0 0 0 0 0 0 0 1 0'], ['b', 0.94, '0 0 0 0 0 0 0 0 0 0 0 0 1 0 0 0 0 0 1 0']].forEach(([k, s, m]) => {
      f.append(el('feDisplacementMap', { in: 'SourceGraphic', in2: 'map', scale: (scale * s).toFixed(1), xChannelSelector: 'R', yChannelSelector: 'G', result: 'd' + k }), el('feColorMatrix', { in: 'd' + k, type: 'matrix', values: m, result: 'c' + k }));
    });
    f.append(el('feBlend', { in: 'cr', in2: 'cg', mode: 'screen', result: 'rg' }), el('feBlend', { in: 'rg', in2: 'cb', mode: 'screen', result: 'bent' }));
    if (grain) f.append(el('feTurbulence', { type: 'fractalNoise', baseFrequency: 0.9, numOctaves: 2, seed: 7, result: 'noise' }), el('feColorMatrix', { in: 'noise', type: 'matrix', values: '0 0 0 0 .5 0 0 0 0 .5 0 0 0 0 .5 0 0 0 .5 0', result: 'grey' }),
      el('feComposite', { in: 'bent', in2: 'grey', operator: 'arithmetic', k1: 0, k2: 1, k3: 0.07, k4: -0.035 }));
    defs.append(f); made.set(id, f); return id;
  }
  function fit(e) {
    if (!e.isConnected) return;
    const on = can && state.lens && !state.noglass, w = Math.round(e.offsetWidth), h = Math.round(e.offsetHeight);
    if (!on || w < 20 || h < 20 || w * h > 420000 || e.closest('.gclone')) { if (e.dataset.lens) { delete e.dataset.lens; e.style.backdropFilter = ''; e.style.webkitBackdropFilter = ''; } return; }
    const r = Math.min(Math.round(parseFloat(getComputedStyle(e).borderTopLeftRadius) || 0), Math.floor(Math.min(w, h) / 2));
    const id = filterFor(w, h, r, state.grain);
    if (e.dataset.lens === id) return;
    e.dataset.lens = id;
    e.style.backdropFilter = e.style.webkitBackdropFilter = `blur(var(--lensblur)) saturate(1.35) url(#${id})`;
  }
  const ro = new ResizeObserver((list) => { list.forEach((x) => pending.add(x.target)); clearTimeout(timer); timer = setTimeout(flush, 70); });
  function flush() { const todo = [...pending]; pending.clear(); todo.forEach(fit); }
  const watch = (e) => { if (!e.dataset.lensw) { e.dataset.lensw = '1'; ro.observe(e); } };
  function scan(root) { if (root.nodeType !== 1) return; if (root.classList.contains('glass')) watch(root); root.querySelectorAll('.glass').forEach(watch); }
  function start() {
    $('#os').append(holder);
    if (!can) return;
    new MutationObserver((ms) => ms.forEach((m) => m.addedNodes.forEach(scan))).observe($('#os'), { childList: true, subtree: true });
    scan($('#os'));
    on('look', () => document.querySelectorAll('.glass').forEach(fit));
  }
  start();
  return { supported: can };
})();
