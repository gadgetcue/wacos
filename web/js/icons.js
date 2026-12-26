// Outline icons on a 24px grid, 1.7px round strokes. Each value is one SVG path.
const ICONS = {
 "apps4": "M5 4h4.5a1 1 0 0 1 1 1v4.5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM14.5 4H19a1 1 0 0 1 1 1v4.5a1 1 0 0 1-1 1h-4.5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM5 13.5h4.5a1 1 0 0 1 1 1V19a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-4.5a1 1 0 0 1 1-1zM14.5 13.5H19a1 1 0 0 1 1 1V19a1 1 0 0 1-1 1h-4.5a1 1 0 0 1-1-1v-4.5a1 1 0 0 1 1-1z",
 "play": "M7 4.5v15l12-7.5z",
 "pause": "M7 5h3.5v14H7zM13.5 5H17v14h-3.5z",
 "next": "M4 6v12l8-6zM12 6v12l8-6z",
 "prev": "M20 6v12l-8-6zM12 6v12l-8-6z",
 "timer": "M12 6a7.5 7.5 0 1 0 0 15 7.5 7.5 0 0 0 0-15zM12 9.5v4l2.5 1.5M9.5 3h5",
 "share": "M3 6h11v8H3zM1.5 17h14M17 9h4.5v10H17zM19 16.5h.01",
 "mirror": "M3 5h13v9H3zM8 10h13v9H8z",
 "record": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z",
 "contrast": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 7v10a5 5 0 0 0 0-10z",
 "gear": "M12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7zM12 2.5v2.5M12 19v2.5M2.5 12H5M19 12h2.5M5.300 5.300l1.800 1.800M16.900 16.900l1.800 1.800M5.300 18.700l1.800-1.800M16.900 7.100l1.800-1.800M12 5a7 7 0 1 0 0 14 7 7 0 0 0 0-14z",
 "clip": "M8 5h8v3H8zM8 6.5H6v14h12v-14h-2M9.5 12h5M9.5 15.5h5",
 "spark": "M12 3l1.800 5.200L19 10l-5.200 1.800L12 17l-1.800-5.200L5 10l5.200-1.800zM18.5 16l.7 1.800 1.800.7-1.800.7-.7 1.800-.7-1.800-1.800-.7 1.800-.7z",
 "dots": "M5.5 12h.01M12 12h.01M18.5 12h.01",
 "minus": "M5 12h14",
 "sunny": "M12 7.5a4.5 4.5 0 1 0 0 9 4.5 4.5 0 0 0 0-9zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.400 1.400M17.600 17.600L19 19M5 19l1.400-1.400M17.600 6.400L19 5",
 "flag": "M6 21V4M6 5h11l-2 4 2 4H6",
 "mute": "M4 10v4h3l5 4V6l-5 4zM16 9.5l5 5M21 9.5l-5 5",
 "launch": "M12 3l2.5 6.5L21 12l-6.5 2.5L12 21l-2.5-6.5L3 12l6.5-2.5z",
 "layers": "M12 3l9 5-9 5-9-5zM3 12.5l9 5 9-5M3 17l9 5 9-5",
 "note": "M5 4h14v16H5zM8.5 9h7M8.5 12.5h7M8.5 16h4",
 "files": "M3 7.5A1.5 1.5 0 0 1 4.5 6h4l2 2h9A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5z",
 "web": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9c-2.5-2.5-3.5-5.5-3.5-9s1-6.5 3.5-9z",
 "mail": "M3.5 6.5h17v11h-17zM3.5 7l8.5 6.5L20.5 7",
 "store": "M5 8h14l-1 12H6zM9 8V7a3 3 0 0 1 6 0v1",
 "settings": "M4 7h10M18 7h2M4 12h3M11 12h9M4 17h9M17 17h3M16 5v4M9 10v4M15 15v4",
 "term": "M4 5h16v14H4zM7.5 9.5l3 2.5-3 2.5M12.5 15h4",
 "music": "M9 18V6l10-2v12M9 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0zM19 16a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0z",
 "photos": "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4",
 "notes": "M6 4h12v16H6zM9 9h6M9 12.5h6M9 16h3",
 "cal": "M4 6h16v14H4zM4 10h16M8 4v4M16 4v4",
 "games": "M7 9h10a4 4 0 0 1 4 4v1.5a2.5 2.5 0 0 1-4.6 1.4L15.5 15h-7l-.9.9A2.5 2.5 0 0 1 3 14.5V13a4 4 0 0 1 4-4zM8 11.5v3M6.5 13h3",
 "pulse": "M3 12h4l2.5-6 4 12 2.5-6H21",
 "win": "M4 5h16v14H4zM12 5v14M4 12h16",
 "android": "M8 3h8a1.5 1.5 0 0 1 1.5 1.5v15A1.5 1.5 0 0 1 16 21H8a1.5 1.5 0 0 1-1.5-1.5v-15A1.5 1.5 0 0 1 8 3zM11 18h2",
 "mac": "M5 6h14v10H5zM3 19h18",
 "linux": "M12 3l8 4.5v9L12 21l-8-4.5v-9zM12 12l8-4.5M12 12v9M12 12L4 7.5",
 "trash": "M5 7h14M9 7V5h6v2M7 7l1 13h8l1-13M10 11v5M14 11v5",
 "search": "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16 16l4.5 4.5",
 "wifi": "M3 9.5a13 13 0 0 1 18 0M6 13a8.5 8.5 0 0 1 12 0M9 16.5a4.2 4.2 0 0 1 6 0M12 19.5h.01",
 "batt": "M3 8.5h15v7H3zM20.5 10.5v3M5.5 11h8v2h-8z",
 "cc": "M4 8a3 3 0 0 1 3-3h10a3 3 0 0 1 0 6H7a3 3 0 0 1-3-3zM4 16a3 3 0 0 1 3-3h10a3 3 0 0 1 0 6H7a3 3 0 0 1-3-3zM16.5 8h.01M7.5 16h.01",
 "logo": "M4 7l4 10 4-8 4 8 4-10",
 "home": "M4 11l8-7 8 7M6 10v9h12v-9M10 19v-5h4v5",
 "down": "M12 4v11M7.5 11l4.5 4.5 4.5-4.5M5 20h14",
 "doc": "M7 3h7l4 4v14H7zM14 3v4h4",
 "grid": "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z",
 "back": "M14.5 5l-7 7 7 7",
 "fwd": "M9.5 5l7 7-7 7",
 "bt": "M7 7l10 10-5 5V2l5 5L7 17",
 "moon": "M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z",
 "sun": "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5",
 "vol": "M4 10v4h3l5 4V6l-5 4zM16 9a4 4 0 0 1 0 6M18.5 6.5a8 8 0 0 1 0 11",
 "user": "M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM4.5 20a7.5 7.5 0 0 1 15 0",
 "lock": "M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3",
 "check": "M5 12.5l4.5 4.5L19 7.5",
 "power": "M12 3v8M7 6.5a7 7 0 1 0 10 0",
 "chip": "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4",
 "disk": "M4 6h16v12H4zM4 14h16M17 16.5h.01",
 "shield": "M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z",
 "bell": "M6 17V11a6 6 0 0 1 12 0v6l1.5 2h-15zM10 21h4",
 "display": "M3 5h18v12H3zM9 21h6M12 17v4",
 "warn": "M12 4l9 16H3zM12 10v4.5M12 17.5h.01",
 "calc": "M6 3h12v18H6zM9 7h6M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01",
 "plus": "M12 5v14M5 12h14",
 "x": "M6 6l12 12M18 6L6 18",
 "pen": "M4 20l1-4L16 5l3 3L8 19zM14 7l3 3",
 "code": "M8 7l-5 5 5 5M16 7l5 5-5 5M13.5 5l-3 14",
 "windows_": "M4 6h7v7H4zM13 6h7v7h-7zM4 15h7v3H4zM13 15h7v3h-7z",
 "send": "M4 12l16-8-6 16-3-7z",
 "image": "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4",
 "mic": "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4M9 21h6",
 "phone": "M8 2.5h8a1.500 1.500 0 0 1 1.500 1.500v16a1.500 1.500 0 0 1-1.500 1.500H8A1.500 1.500 0 0 1 6.500 20V4A1.500 1.500 0 0 1 8 2.500zM10.500 5h3",
 "camera": "M4 7.500h3.500L9 5h6l1.500 2.500H20v11.500H4zM12 10a3.500 3.500 0 1 0 0 7 3.500 3.500 0 0 0 0-7z",
 "stage": "M9 5h12v14H9zM3 7.500h3v3H3zM3 13.500h3v3H3z",
 "standby": "M3 5h18v12H3zM8 20.500h8M8.500 9v4M8.500 11h2.500M11 9v4M14 9.500h2.500L14 12.500h2.500",
 "resize": "M14 20h6v-6M20 20l-8-8",
 "stop": "M7 7h10v10H7z",
 "crop": "M7 3v14h14M3 7h14v14",
 "chat": "M4 5h16v11H10l-4 3.500V16H4z",
 "info": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 11v6M12 7.5h.01"
};

// cls "f" draws the icon filled (media buttons).
function svg(name, cls) {
  const s = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  s.setAttribute("viewBox", "0 0 24 24");
  s.setAttribute("class", "g" + (cls ? " " + cls : ""));
  s.setAttribute("aria-hidden", "true");
  const p = document.createElementNS("http://www.w3.org/2000/svg", "path");
  p.setAttribute("d", ICONS[name] || ICONS.info);
  s.appendChild(p);
  return s;
}

// App icons in the macOS 27 style: a rounded tile with a few filled, layered shapes.
// All artwork here is original. Key: icon name, or "name:colour" when two apps share a glyph.
// Value: [tile background, artwork on a 32 px grid (markup, or a function that returns it)].
const SK = 'fill="none" stroke-linecap="round" stroke-linejoin="round"';
const PAPER = 'linear-gradient(180deg,#ffffff,#e9eaf0)', INK = 'linear-gradient(180deg,#4a4d59,#141519)';
const ART = {
  files: ['linear-gradient(180deg,#72ccff,#1877f2)', '<path d="M5 10.500A2.500 2.500 0 0 1 7.500 8h5.200l2.300 2.500h9.500A2.500 2.500 0 0 1 27 13v1.500H5z" fill="#fff" opacity=".62"/><path d="M5 13.500h22v9A2.500 2.500 0 0 1 24.500 25h-17A2.500 2.500 0 0 1 5 22.500z" fill="#fff"/>'],
  notes: [PAPER, '<path d="M0 0h32v10H0z" fill="#ffcc2f"/><path d="M0 10h32v.8H0z" fill="#d9a400" opacity=".5"/><path d="M7 16.500h18M7 21h18M7 25.500h11" stroke="#b4b8c4" stroke-width="1.700" ' + SK + '/>'],
  check: [PAPER, [[9.500, '#0a84ff'], [16, '#ff453a'], [22.500, '#ff9f0a']].map(([y, c]) => `<circle cx="9" cy="${y}" r="2.700" fill="${c}"/><path d="M15 ${y}h10" stroke="#b4b8c4" stroke-width="1.700" ${SK}/>`).join('')],
  cal: [PAPER, () => `<path d="M0 0h32v9.500H0z" fill="#ff3b30"/><text x="16" y="25.300" text-anchor="middle" font-size="14.500" font-weight="600" fill="#1c1c20" font-family="Inter,system-ui,sans-serif">${new Date().getDate()}</text>`],
  'photos:c2': ['linear-gradient(180deg,#9bdcff,#4a97ff)', '<circle cx="22.500" cy="9.500" r="3.600" fill="#ffe27a"/><path d="M-1 27l10-12 6 7 5-5 13 13v4H-1z" fill="#58cf86"/><path d="M-1 33v-8l8.500-6 9 8 6-4.500L33 29v4z" fill="#1f9d55"/>'],
  'photos:c1': ['linear-gradient(180deg,#8f8cff,#3a36d8)', [[10, 20], [16, 11], [22, 17]].map(([y, x]) => `<path d="M6 ${y}h20" stroke="#fff" stroke-width="2" opacity=".5" ${SK}/><circle cx="${x}" cy="${y}" r="2.800" fill="#fff"/>`).join('')],
  image: ['linear-gradient(180deg,#58dbd8,#0c8f9c)', '<rect x="5.500" y="7.500" width="21" height="17" rx="3" fill="#fff"/><circle cx="11.500" cy="13" r="2" fill="#ffc83d"/><path d="M8 22l5.500-6 3.500 3.500 2.500-2.500L24 22z" fill="#16a3a8"/>'],
  web: ['linear-gradient(180deg,#63d4ff,#0a78ee)', '<circle cx="16" cy="16" r="9.500" fill="#fff" opacity=".22"/><g stroke="#fff" stroke-width="1.900" ' + SK + '><circle cx="16" cy="16" r="9.500"/><ellipse cx="16" cy="16" rx="4.200" ry="9.500"/><path d="M6.500 16h19M8.200 11h15.600M8.200 21h15.600"/></g>'],
  calc: [INK, '<rect x="7" y="6.500" width="18" height="6" rx="2.200" fill="#fff" opacity=".92"/>' + [17.500, 23.500].map((y) => [9.500, 16, 22.500].map((x, i) => `<circle cx="${x}" cy="${y}" r="2.300" fill="${i === 2 ? '#ff9f0a' : '#fff'}" opacity="${i === 2 ? 1 : 0.72}"/>`).join('')).join('')],
  term: [INK, '<path d="M8 11l5 5-5 5" stroke="#fff" stroke-width="2.500" ' + SK + '/><path d="M16.500 21.500H24" stroke="#30d158" stroke-width="2.500" ' + SK + '/>'],
  pulse: [INK, '<path d="M4 17h6l2.500-7 4 13 3-9 1.500 3H28" stroke="#30d158" stroke-width="2.300" ' + SK + '/>'],
  store: ['linear-gradient(180deg,#41c6ff,#0a68f5)', '<path d="M12 12.500V11a4 4 0 0 1 8 0v1.500" stroke="#fff" stroke-width="2" opacity=".7" ' + SK + '/><path d="M8 12h16l-1.200 12.200a2.200 2.200 0 0 1-2.200 2H11.400a2.200 2.200 0 0 1-2.200-2z" fill="#fff"/>'],
  'gear:c9': ['linear-gradient(180deg,#c0c4d0,#666b7a)', '<circle cx="16" cy="16" r="9" fill="none" stroke="#fff" stroke-width="3.600" stroke-dasharray="3.534 3.534"/><circle cx="16" cy="16" r="6.800" fill="none" stroke="#fff" stroke-width="3"/><circle cx="16" cy="16" r="2.300" fill="#fff" opacity=".85"/>'],
  'doc:c7': [PAPER, '<path d="M7 9.500h12M7 14.500h8M7 19.500h5" stroke="#b4b8c4" stroke-width="1.700" ' + SK + '/><path d="M25.500 11.500l-9.500 9.500-4 1.200 1.200-4 9.500-9.500a2 2 0 0 1 2.800 2.800z" fill="#12a39a"/>'],
  'doc:c3': ['linear-gradient(180deg,#6bb2ff,#1c5fd8)', '<path d="M9 6h9l5 5v13a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z" fill="#fff"/><path d="M18 6l5 5h-5z" fill="#1c5fd8" opacity=".35"/><path d="M10.500 15.500h9M10.500 19h9M10.500 22.500h5.500" stroke="#3d7de6" stroke-width="1.500" ' + SK + '/>'],
  'mail:c2': ['linear-gradient(180deg,#74e894,#10a341)', '<path d="M16 7c6 0 10.500 3.800 10.500 8.500S22 24 16 24c-1.200 0-2.300-.150-3.400-.400L8 26l1.200-4.100C7 20.400 5.500 18.100 5.500 15.500 5.500 10.800 10 7 16 7z" fill="#fff"/>'],
  'pen:c5': ['linear-gradient(180deg,#cbb0ff,#6638de)', '<path d="M6 21c4-10 7 6 10-3s5-8 10-6" stroke="#fff" stroke-width="3.200" ' + SK + '/>'],
  'code:c3': ['linear-gradient(180deg,#ffbd66,#ee6d00)', '<path d="M12 10l-6 6 6 6M20 10l6 6-6 6" stroke="#fff" stroke-width="2.500" ' + SK + '/><path d="M17.800 8l-3.600 16" stroke="#fff" stroke-width="2.500" opacity=".65" ' + SK + '/>'],
  games: ['linear-gradient(180deg,#ff6a5c,#b3141f)', '<circle cx="16" cy="16" r="7.500" stroke="#fff" stroke-width="2.200" ' + SK + '/><path d="M16 4.500v6M16 21.500v6M4.500 16h6M21.500 16h6" stroke="#fff" stroke-width="2.200" ' + SK + '/><circle cx="16" cy="16" r="1.800" fill="#fff"/>'],
  disk: ['linear-gradient(180deg,#eef0f5,#b4b9c7)', '<rect x="5.500" y="11" width="21" height="11" rx="3" fill="#fff"/><path d="M9 18.500h9" stroke="#8b90a0" stroke-width="1.800" ' + SK + '/><circle cx="22.500" cy="18.500" r="1.300" fill="#30d158"/>'],
  'apps4:c6': [INK, ['#ff5f57', '#ffbd2e', '#28c840', '#0a84ff', '#bf5af2', '#ff9f0a', '#5ac8fa', '#ff375f', '#8e8e93'].map((c, i) => `<rect x="${6.500 + (i % 3) * 6.800}" y="${6.500 + Math.floor(i / 3) * 6.800}" width="5.400" height="5.400" rx="1.600" fill="${c}"/>`).join('')],
  'down:c9': ['linear-gradient(180deg,#72ccff,#1877f2)', '<circle cx="16" cy="16" r="10" fill="#fff" opacity=".22"/><path d="M16 9.500v11M11 16l5 5 5-5" stroke="#fff" stroke-width="2.600" ' + SK + '/>'],
  trash: ['linear-gradient(180deg,#f3f4f8,#c3c7d3)', '<path d="M9.500 11.500h13l-1.100 13a2 2 0 0 1-2 1.800h-6.800a2 2 0 0 1-2-1.800z" fill="#8a8f9d"/><path d="M8 9.500h16" stroke="#6c7180" stroke-width="2.200" ' + SK + '/><path d="M13 9V7.500h6V9" stroke="#6c7180" stroke-width="1.800" ' + SK + '/><path d="M14 15v7M18 15v7" stroke="#fff" stroke-width="1.400" opacity=".7" ' + SK + '/>'],
};
function artIcon(name, color) {
  const a = ART[name + ':' + color] || ART[name]; if (!a) return null;
  const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  s.setAttribute('viewBox', '0 0 32 32'); s.setAttribute('aria-hidden', 'true');
  s.innerHTML = typeof a[1] === 'function' ? a[1]() : a[1];
  return [a[0], s];
}
