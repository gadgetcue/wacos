// WacOS window rules.
// 1. Mac (and some Windows) apps ask for windows without a frame, so they had no title bar and no window buttons.
//    Every ordinary app window gets the frame. Windows that draw their own title bar (the WacOS apps, GTK apps)
//    are not affected: the compositor ignores the request for them. Full-screen windows are left alone.
// 2. Apps that place their own windows (Mac apps count from the bottom left of the screen) could open partly
//    off screen or under the menu bar. A new window is moved, and shrunk if need be, to sit inside the free area.
function settle(w) {
	// The desktop's own surfaces (menu bar, Dock, island, wallpaper) count as "normal" windows here, but nobody can
	// move or minimise them. Moving one pushed the menu bar down and the Dock up (the update 6 layout fault).
	if (w && !w.moveable && !w.minimizable) return;
	if (!w || !w.normalWindow || w.fullScreen || w.specialWindow || w.popupWindow || w.transient && !w.resizeable && w.noBorder && w.width < 40) return;
	try { if (w.noBorder && !w.fullScreen) w.noBorder = false; } catch (e) {}
	const area = workspace.clientArea(KWin.MaximizeArea, w);
	const g = w.frameGeometry;
	// a window covering the whole screen is a game or a film: leave it
	if (g.width >= area.width && g.height >= area.height + 20) return;
	let x = g.x, y = g.y, width = Math.min(g.width, area.width), height = Math.min(g.height, area.height);
	if (x + width > area.x + area.width) x = area.x + area.width - width;
	if (y + height > area.y + area.height) y = area.y + area.height - height;
	if (x < area.x) x = area.x;
	if (y < area.y) y = area.y;
	if (x !== g.x || y !== g.y || width !== g.width || height !== g.height) w.frameGeometry = { x: x, y: y, width: width, height: height };
}
function watch(w) {
	settle(w);
	// Mac apps often move their window once more right after showing it.
	let tries = 0;
	const again = function () { if (tries++ < 3) settle(w); };
	try { w.frameGeometryChanged.connect(function () { if (tries < 3 && !w.move && !w.resize) again(); }); } catch (e) {}
}
workspace.windowAdded.connect(watch);
const all = workspace.stackingOrder;
for (let i = 0; i < all.length; i++) settle(all[i]);
