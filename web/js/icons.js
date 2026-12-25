// Outline icons on a 24px grid, 1.7px round strokes. Each value is one SVG path.
const ICONS = {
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
 "info": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 11v6M12 7.5h.01"
};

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
