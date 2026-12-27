pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "lib/Widgets.js" as W

// The desktop widgets' layout, after MacDock's DesktopWidgets.cs: which widgets are on the desktop, their size
// and place on a grid, stacks, and the choices made from the gallery. Saved in ~/.config/wacos/desktop-widgets.json.
// A widget: { id, type, size (0 small, 1 medium, 2 large), x, y (from the work area's top-left), data,
// cards: [{ id, type, data }] and front for a stack, smart }.
Singleton {
	id: root

	// ---- look: one design for every widget, the same in the light and the dark theme (as in MacDock) ----
	readonly property color ink: "#ffffff"
	readonly property color dim: Qt.rgba(0.92, 0.92, 0.96, 0.62)
	readonly property color faint: Qt.rgba(1, 1, 1, 0.11)
	readonly property color hair: Qt.rgba(1, 1, 1, 0.18)
	readonly property int radius: 26
	readonly property int panelRadius: 32
	// Dark glass over the blurred wallpaper; the Clear - Tinted level in Settings scales it.
	// MacDock's tile is Control Center's tint (DeskStyle.cs): 30,30,34 at 96/255, scaled by the glass level.
	readonly property color tile: Qt.rgba(30 / 255, 30 / 255, 34 / 255, Theme.tileAlpha)
	readonly property color panel: Qt.rgba(0.07, 0.075, 0.09, 0.84 + 0.001 * Prefs.glassLevel)

	// ---- choices (Settings > Widgets writes the same keys) ----
	readonly property bool hidden: Prefs.opt("desktop-widgets-hidden", false) === true
	readonly property bool shown: Prefs.showWidgets && !hidden
	readonly property bool expandOn: Prefs.opt("desktop-widget-expand", true) !== false
	readonly property bool stacksOn: Prefs.opt("desktop-widget-stacks", true) !== false
	readonly property bool smartOn: Prefs.opt("desktop-widget-smartstack", true) !== false
	readonly property bool pressMotion: Theme.motion && Prefs.opt("widget-press-motion", true) !== false
	readonly property bool islandLook: Prefs.opt("desktop-widget-island-look", false) === true
	readonly property bool focusClear: Prefs.opt("widget-focus-clear", false) === true
	function setHidden(on) { Prefs.setOpt("desktop-widgets-hidden", on === true); if (!on) Prefs.showWidgets = true }

	// ---- what is open ----
	property bool galleryOpen: false     // the Edit Widgets gallery; the desktop is in edit mode while it is open
	property bool editMode: false
	onGalleryOpenChanged: { if (galleryOpen) { editMode = true; expanded = "" } }
	function openGallery() { setHidden(false); galleryOpen = true }
	function done() { galleryOpen = false; editMode = false }
	property string expanded: ""         // id of the widget whose large view is open
	property rect expandFrom: Qt.rect(0, 0, 0, 0)
	function expand(id, from) { if (!expandOn || editMode) return; expandFrom = from; expanded = id; used(face(byId(id)).type) }
	function collapse() { expanded = "" }
	// The right-click menu, drawn by Widgets.qml: { x, y, items: [{ text, action, check } | { separator: true }] }
	property var menu: null

	// ---- the work area the grid lives in (set by Widgets.qml) ----
	property real areaW: 1440
	property real areaH: 780

	// ---- the saved file ----
	property alias widgets: file_.widgets
	property alias uses: file_.uses
	property alias lists: file_.lists
	readonly property var ids: widgets.map(i => i.id)
	FileView {
		id: fv
		path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/wacos/desktop-widgets.json"
		blockLoading: true
		printErrors: false
		onAdapterUpdated: if (root.ready) writeAdapter()
		onLoaded: root.settle()
		onLoadFailed: root.settle()   // no file yet: the first run
		JsonAdapter {
			id: file_
			property var widgets: []
			property var uses: ({})      // "part of day|type" -> times opened, for Smart Stack; kept on this computer
			property var lists: ({})     // the saved lists of the Contacts, Maps, TV, Home and Books widgets
			property bool seeded: false
		}
	}
	// Nothing is written before the saved file has been read, so a slow start cannot replace it with the first-run set.
	property bool ready: false
	function settle() {
		if (ready) return
		ready = true
		// Leave out what an older or newer build saved that this one cannot draw.
		const ok = (widgets || []).filter(i => i && (i.cards ? i.cards.length > 0 : W.known(i.type)))
		if (ok.length !== (widgets || []).length) widgets = ok
		if (!file_.seeded) seed()
	}
	// The first run: the six widgets WacOS had before, down the left side, in two columns so they fit a short screen.
	function seed() {
		const l = []
		const put = (type, size, x, y) => l.push({ id: newId(), type: type, size: size, x: x, y: y, data: "" })
		put("calendar", 1, 16, 16); put("clock", 0, 16, 196); put("weather", 0, 196, 196)
		put("timer", 0, 16, 376); put("system", 0, 196, 376); put("music", 1, 376, 16)
		widgets = l; file_.seeded = true
	}

	function newId() { return Math.random().toString(16).slice(2, 10) }
	function byId(id) { for (const i of widgets) if (i.id === id) return i; return null }
	// What is on show: the widget itself, or the stack's front card.
	function face(i) {
		if (!i) return { type: "", data: "" }
		if (!i.cards || i.cards.length === 0) return i
		return i.cards[Math.max(0, Math.min(i.cards.length - 1, i.front || 0))]
	}
	function change(id, patch) { widgets = widgets.map(i => i.id === id ? Object.assign({}, i, patch) : i) }
	// A widget's own text or settings; inside a stack it belongs to the card.
	function setData(id, cardId, data) {
		widgets = widgets.map(i => {
			if (i.id !== id) return i
			if (!i.cards) return Object.assign({}, i, { data: data })
			return Object.assign({}, i, { cards: i.cards.map(c => c.id === cardId ? Object.assign({}, c, { data: data }) : c) })
		})
	}

	// ---- the grid ----
	function free(me, x, y, size) {
		const s = size === undefined ? me.size : size
		const aw = W.w(s), ah = W.h(s)
		for (const o of widgets) {
			if (me && o.id === me.id) continue
			const ow = W.w(o.size), oh = W.h(o.size)
			if (x < o.x + ow + W.gap - 1 && x + aw + W.gap - 1 > o.x && y < o.y + oh + W.gap - 1 && y + ah + W.gap - 1 > o.y) return false
		}
		return true
	}
	// The nearest free grid slot inside the work area. The grid starts at the nearer side edge.
	function snap(me, x, y, size) {
		const s = size === undefined ? me.size : size
		const zw = W.w(s), zh = W.h(s)
		const maxX = Math.max(W.gap, Math.floor(areaW) - W.gap - zw), maxY = Math.max(W.gap, Math.floor(areaH) - W.gap - zh)
		const fromRight = x + zw / 2 > (maxX + zw + W.gap) / 2
		let gx = fromRight ? maxX - Math.round((maxX - x) / W.step) * W.step : W.gap + Math.round((x - W.gap) / W.step) * W.step
		let gy = W.gap + Math.round((y - W.gap) / W.step) * W.step
		gx = Math.max(W.gap, Math.min(maxX, gx)); gy = Math.max(W.gap, Math.min(maxY, gy))
		for (let ring = 0; ring < 14; ring++) {
			let best = null, near = Infinity
			for (let dx = -ring; dx <= ring; dx++) for (let dy = -ring; dy <= ring; dy++) {
				if (Math.max(Math.abs(dx), Math.abs(dy)) !== ring) continue
				const cx = gx + dx * W.step, cy = gy + dy * W.step
				if (cx < W.gap || cy < W.gap || cx > maxX || cy > maxY || !free(me, cx, cy, s)) continue
				const d = (cx - x) * (cx - x) + (cy - y) * (cy - y)
				if (d < near) { near = d; best = Qt.point(cx, cy) }
			}
			if (best) return best
		}
		return Qt.point(gx, gy)
	}
	// The first free slot, scanning columns from the right edge.
	function firstFree(size) {
		const zw = W.w(size), zh = W.h(size)
		const xs = []
		for (let x = Math.floor(areaW) - W.gap - zw; x >= W.gap; x -= W.step) xs.push(x)
		if (xs.length === 0 || xs[xs.length - 1] > W.gap) xs.push(W.gap) // the column against the left edge too
		for (const x of xs)
			for (let y = W.gap; y + zh <= areaH - W.gap; y += W.step)
				if (free(null, x, y, size)) return Qt.point(x, y)
		return Qt.point(Math.max(W.gap, Math.floor(areaW) - W.gap - zw), W.gap)
	}

	// ---- changes ----
	property string justAdded: ""        // the tile that should appear with its entrance motion
	function add(type, size, x, y) {
		if (!W.known(type)) return ""
		setHidden(false) // adding a widget shows them all again
		size = Math.max(type === "islandcard" ? 1 : 0, Math.min(2, size))
		const p = x === undefined ? firstFree(size) : snap(null, x, y, size)
		const i = { id: newId(), type: type, size: size, x: p.x, y: p.y, data: "" }
		justAdded = i.id
		widgets = widgets.concat([i])
		return i.id
	}
	function remove(id) { if (expanded === id) expanded = ""; widgets = widgets.filter(i => i.id !== id) }
	function resize(id, size) {
		const i = byId(id); if (!i || i.size === size) return
		const p = snap(i, i.x, i.y, size)
		change(id, { size: size, x: p.x, y: p.y })
	}
	function move(id, x, y) { const i = byId(id); if (!i) return Qt.point(0, 0); const p = snap(i, x, y); change(id, { x: p.x, y: p.y }); return p }
	// A changed screen or Dock: bring every widget back inside the work area, into a free slot so none is covered.
	function arrange() {
		if (areaW < 400 || areaH < 400) return // the window has no real size yet
		for (const i of widgets) {
			const maxX = Math.max(W.gap, Math.floor(areaW) - W.gap - W.w(i.size)), maxY = Math.max(W.gap, Math.floor(areaH) - W.gap - W.h(i.size))
			if (i.x <= maxX && i.y <= maxY) continue
			const p = snap(i, Math.min(i.x, maxX), Math.min(i.y, maxY))
			change(i.id, { x: p.x, y: p.y })
		}
	}

	// ---- stacks: a widget dropped onto another of the same size shares its slot ----
	function cardsOf(i) { return i.cards && i.cards.length > 0 ? i.cards : [{ id: i.id + "a", type: i.type, data: i.data || "" }] }
	function stack(dragId, ontoId) {
		const a = byId(dragId), b = byId(ontoId)
		if (!stacksOn || !a || !b || a.id === b.id || a.size !== b.size) return false
		const cards = cardsOf(b).concat(cardsOf(a))
		widgets = widgets.filter(i => i.id !== a.id).map(i => i.id === b.id ? { id: b.id, type: "stack", size: b.size, x: b.x, y: b.y, data: "", cards: cards, front: cards.length - cardsOf(a).length, smart: b.smart === true } : i)
		return true
	}
	function turn(id, to) { const i = byId(id); if (!i || !i.cards) return; const n = i.cards.length; change(id, { front: ((to % n) + n) % n }) }
	// Take the front card out (or all of them) and give each its own free slot.
	function unstack(id, all) {
		const i = byId(id); if (!i || !i.cards) return
		const out = all ? i.cards.slice() : [i.cards[Math.max(0, Math.min(i.cards.length - 1, i.front || 0))]]
		const keep = i.cards.filter(c => out.indexOf(c) < 0)
		let l = widgets.filter(o => o.id !== id)
		const plain = c => ({ id: newId(), type: c.type, size: i.size, x: i.x, y: i.y, data: c.data || "" })
		if (keep.length === 1) l.push(Object.assign(plain(keep[0]), { id: i.id }))
		else if (keep.length > 1) l.push(Object.assign({}, i, { cards: keep, front: 0 }))
		else { const first = out.shift(); l.push(Object.assign(plain(first), { id: i.id })) }
		widgets = l
		for (const c of out) { const n = plain(c); const p = snap(n, i.x + W.step * 2, i.y, i.size); n.x = p.x; n.y = p.y; widgets = widgets.concat([n]) }
	}
	function removeCard(id, cardId) {
		const i = byId(id); if (!i || !i.cards) return
		const keep = i.cards.filter(c => c.id !== cardId)
		if (keep.length === 0) remove(id)
		else if (keep.length === 1) widgets = widgets.map(o => o.id === id ? { id: id, type: keep[0].type, size: i.size, x: i.x, y: i.y, data: keep[0].data || "" } : o)
		else change(id, { cards: keep, front: Math.min(i.front || 0, keep.length - 1) })
	}

	// ---- Smart Stack: remembers what is opened in each part of the day ----
	readonly property int band: { const h = WidgetData.now.getHours(); return h >= 5 && h < 11 ? 0 : h >= 11 && h < 17 ? 1 : h >= 17 && h < 22 ? 2 : 3 }
	function used(type) { const u = Object.assign({}, uses); const k = band + "|" + type; u[k] = (u[k] || 0) + 1; uses = u }
	function usesOf(type) { return uses[band + "|" + type] || 0 }
	// Which card suits this part of the day: the one opened most then, else a fitting kind.
	function smartPick(i) {
		const suits = [["weather", "agenda", "calendar", "news", "reminders"], ["reminders", "agenda", "stocks", "notes", "screentime"], ["music", "applemusic", "podcasts", "photos", "cricket"], ["clock", "digital", "battery", "photos"]][band]
		let best = -1, score = 0
		i.cards.forEach((c, k) => { const s = usesOf(c.type) * 10 + (suits.indexOf(c.type) >= 0 ? 5 - suits.indexOf(c.type) : 0); if (s > score) { score = s; best = k } })
		return best
	}
	onBandChanged: if (smartOn) for (const i of widgets) if (i.cards && i.smart) { const k = smartPick(i); if (k >= 0 && k !== i.front) turn(i.id, k) }

	// ---- the saved lists (Contacts, Maps, TV, Home, Books): lines of "name|second|third" ----
	function list(key) { return lists[key] || [] }
	function setList(key, l) { const o = Object.assign({}, lists); o[key] = l; lists = o }

	IpcHandler {
		target: "widgets"
		function gallery(): void { if (root.galleryOpen) root.done(); else root.openGallery() }
		function hide(on: bool): void { root.setHidden(on) }
		function add(type: string, size: int): string { return root.add(type, size) }
		function remove(id: string): void { root.remove(id) }
		function resize(id: string, size: int): void { root.resize(id, size) }
		function expand(id: string): void { const i = root.byId(id); if (i) root.expand(id, Qt.rect(i.x, i.y, W.w(i.size), W.h(i.size))) }
		function collapse(): void { root.collapse() }
		function clear(): void { root.widgets = [] }
		function stack(a: string, b: string): void { root.stack(a, b) }
		function turn(id: string, to: int): void { root.turn(id, to) }
		function edit(on: bool): void { root.editMode = on }
		function list(): string { return JSON.stringify(root.widgets.map(i => ({ id: i.id, type: i.cards ? "stack:" + i.cards.map(c => c.type).join("+") : i.type, size: i.size, x: i.x, y: i.y }))) }
	}
}
