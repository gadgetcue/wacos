"use strict";
// Windows grow out of what opened them and shrink back into it.
// The opener tells the compositor where it is with /usr/bin/wacos-origin, which stores
//   Origin = "<mode>|<match>|<x>,<y>,<w>,<h>|<time in ms>"
//   mode "active": the rectangle is measured inside the window that is in front (Files hands over a file icon)
//   mode "screen": the rectangle is in screen coordinates (the Dock hands over an app icon)
//   match: part of the new window's class, or empty for "the next window to open"
// An origin is used once, for a window that opens soon after it was given.
var origin = null;
var from = {};      // window -> the rectangle it grew out of, for the way back

function readOrigin() {
	var raw = String(effect.readConfig("Origin", ""));
	var p = raw.split("|");
	if (p.length !== 4) { origin = null; return; }
	var r = p[2].split(",").map(Number);
	if (r.length !== 4 || r.some(isNaN)) { origin = null; return; }
	var rect = { x: r[0], y: r[1], width: Math.max(8, r[2]), height: Math.max(8, r[3]) };
	if (p[0] === "active" && effects.activeWindow) { rect.x += effects.activeWindow.x; rect.y += effects.activeWindow.y; }
	origin = { match: p[1].toLowerCase(), rect: rect, stamp: Date.now() };
}

function run(w, rect, opening) {
	var g = w.geometry;
	var sx = rect.width / g.width, sy = rect.height / g.height;
	var s = Math.max(0.06, Math.min(sx, sy));                 // never from nothing
	var dx = rect.x + rect.width / 2 - (g.x + g.width / 2);
	var dy = rect.y + rect.height / 2 - (g.y + g.height / 2);
	var ms = animationTime(effect.readConfig("Duration", 260)) * (opening ? 1 : 0.8);
	var small = { value1: s, value2: s }, full = { value1: 1, value2: 1 };
	var away = { value1: dx, value2: dy }, home = { value1: 0, value2: 0 };
	animate({
		window: w, duration: ms, curve: QEasingCurve.OutCubic,
		animations: [
			{ type: Effect.Scale, from: opening ? small : full, to: opening ? full : small },
			{ type: Effect.Translation, from: opening ? away : home, to: opening ? home : away },
			{ type: Effect.Opacity, from: opening ? 0.35 : 1, to: opening ? 1 : 0 }
		]
	});
}

effect.configChanged.connect(readOrigin);

effects.windowAdded.connect(function (w) {
	if (!origin || !w.normalWindow || !w.visible) return;
	var age = Date.now() - origin.stamp;
	var cls = String(w.windowClass).toLowerCase();
	if (origin.match ? (age > 20000 || cls.indexOf(origin.match) < 0) : age > 1500) return;
	if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
	w.setData(Effect.WindowAddedGrabRole, effect);
	from[w] = origin.rect;
	run(w, origin.rect, true);
	origin = null;
});

effects.windowClosed.connect(function (w) {
	var rect = from[w];
	if (!rect) return;
	delete from[w];
	if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
	w.setData(Effect.WindowClosedGrabRole, effect);
	run(w, rect, false);
});
