pragma Singleton
import Quickshell
import QtQuick

// Stage Manager, after macOS and MacDock: the app in front stays on stage, the windows of every other app
// are put away and stand as pictures down the left side (StageStrip.qml). Clicking a picture swaps.
Singleton {
	id: root
	readonly property bool on: Prefs.opt("stage-manager", false) === true
	property var held: []          // ids of windows this put away, so the Dock does not list them as minimised
	property var targets: []       // where each card is on screen, for the genie effect: rects with an id
	property string front: ""      // the app on stage
	readonly property var keyOf: w => { const e = Shell.entryFor(w.app); return e ? e.id : (w.app || w.resource || w.id) }

	// One card per app that is not on stage, the latest to leave first, six at most.
	property var recent: []        // app keys, latest first
	readonly property var groups: {
		if (!on) return []
		const by = {}
		for (const w of Shell.windows) {
			const k = keyOf(w)
			if (k === front || !w.minimized && held.indexOf(w.id) < 0) continue
			if (!by[k]) by[k] = { key: k, windows: [], entry: Shell.entryFor(w.app) }
			by[k].windows.push(w)
		}
		const rank = k => { const i = recent.indexOf(k); return i < 0 ? 99 : i }
		return Object.values(by).sort((a, b) => rank(a.key) - rank(b.key)).slice(0, 6)
	}

	function toggle() { Prefs.setOpt("stage-manager", !on) }
	onOnChanged: {
		if (on) { front = ""; settle.restart(); return }
		for (const w of Shell.windows) if (held.indexOf(w.id) >= 0) Shell.wm("unminimize " + w.id)
		held = []; targets = []; front = ""; recent = []
	}
	Connections { target: Shell; function onActiveWindowChanged() { if (root.on) settle.restart() } }
	Component.onCompleted: if (on) settle.restart()

	// Focus passes through several windows while an app opens or closes; act once it has come to rest.
	Timer { id: settle; interval: 220; onTriggered: root.arrange() }
	function arrange() {
		const active = Shell.activeWindow
		if (!on || !active) return
		const key = keyOf(active)
		const was = front
		front = key
		if (was && was !== key) recent = [was].concat(recent.filter(k => k !== was && k !== key))
		// Its own windows come back with it.
		const one = Prefs.opt("stage-windows", "all") === "one"
		if (!one) for (const w of Shell.windows) if (keyOf(w) === key && held.indexOf(w.id) >= 0 && w.minimized) Shell.wm("unminimize " + w.id)
		held = held.filter(id => Shell.windows.some(w => w.id === id && (keyOf(w) !== key || (one && w.id !== active.id && w.minimized))))
		const leaving = Shell.windows.filter(w => (keyOf(w) !== key || (one && w.id !== active.id)) && !w.minimized).map(w => w.id)
		if (!leaving.length) return
		held = held.concat(leaving.filter(id => held.indexOf(id) < 0))
		// Their pictures are taken while they are still on screen, then they are put away.
		Thumbs.take(leaving, () => { if (root.on) for (const id of leaving) if (root.held.indexOf(id) >= 0) Shell.wm("minimize " + id) })
	}
	function bring(group) {
		let best = group.windows[0], top = -1
		for (const w of group.windows) { const i = Shell.order.indexOf(w.id); if (i > top) { top = i; best = w } }
		Shell.wm("activate " + best.id)
	}
}
