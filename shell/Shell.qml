pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Shared state: open windows, the Dock's apps, which panel is showing, system figures.
Singleton {
	id: root

	readonly property string wallpaper: Prefs.wallpaper !== "" ? "file://" + Prefs.wallpaper : Qt.resolvedUrl("assets/wallpaper.jpg")

	// "" or one of: launchpad, spotlight, cc, menu
	property string panel: ""
	signal showNotes()
	function toggle(name) { panel = (panel === name) ? "" : name }
	function close() { panel = "" }

	property var notifications: []
	property var banners: []
	property bool doNotDisturb: false
	readonly property bool showWidgets: Prefs.showWidgets
	property bool settingsOpen: false
	property string macSource: ""
	property string settingsPage: "general"
	function openSettings(page) { if (page) settingsPage = page; settingsOpen = true; close() }
	property bool locked: false
	onLockedChanged: if (locked) close()
	readonly property string userName: Quickshell.env("USER") || "User"

	// Menu shown by the menu bar: { x, items: [{ text, action } | { separator: true }] }
	property var menu: null
	function openMenu(x, items) { menu = { x: x, items: items }; panel = "menu" }

	// ---- windows -------------------------------------------------------
	property var windows: []
	property var order: []
	readonly property var activeWindow: {
		for (const w of windows) if (w.active) return w
		return null
	}
	readonly property var activeEntry: activeWindow ? entryFor(activeWindow.app) : null
	readonly property string activeAppName: {
		if (!activeWindow) return "Desktop"
		if (activeEntry && activeEntry.name) return activeEntry.name
		return prettify(activeWindow.app || activeWindow.resource || "App")
	}

	function prettify(id) {
		const last = id.split(".").pop().replace(/[-_]/g, " ")
		return last.charAt(0).toUpperCase() + last.slice(1)
	}
	function entryFor(appId) {
		if (!appId) return null
		const hit = DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId)
		if (hit) return hit
		// Mac and Windows apps name their windows after the program, not the launcher file.
		const want = String(appId).toLowerCase()
		const all = DesktopEntries.applications.values
		return all.find(e => { const c = (e.startupClass || "").toLowerCase(); return c !== "" && (c === want || want.endsWith("." + c)) })
			|| all.find(e => (e.name || "").toLowerCase() === want)
			|| all.find(e => (e.id || "").toLowerCase().endsWith("." + want))
			|| all.find(e => e.id && want.endsWith("." + e.id.toLowerCase()))
			|| null
	}
	function wm(cmd) { windowd.write(cmd + "\n") }

	Process {
		id: windowd
		command: ["/usr/libexec/wacos-windowd"]
		running: true
		stdinEnabled: true
		stdout: SplitParser {
			onRead: line => {
				try {
					const d = JSON.parse(line)
					root.windows = d.windows.filter(w => !w.skip)
					root.order = d.order
				} catch (e) { console.warn("windowd: bad line", e) }
			}
		}
		onExited: restart.start()
	}
	Timer { id: restart; interval: 1500; onTriggered: windowd.running = true }

	// ---- Dock ----------------------------------------------------------
	readonly property var pinned: Prefs.pinned

	// One item per app: pinned apps first, then running apps that are not pinned.
	readonly property var dockApps: {
		const out = []
		const byKey = {}
		const known = DesktopEntries.applications.values.length // re-run when the app list loads
		const add = (key, entry, appId) => {
			if (byKey[key]) return byKey[key]
			const item = { key: key, entry: entry, appId: appId, windows: [] }
			byKey[key] = item
			out.push(item)
			return item
		}
		for (const id of pinned) {
			const e = DesktopEntries.byId(id)
			if (e) add(e.id, e, id)
		}
		for (const w of windows) {
			const e = entryFor(w.app)
			const item = add(e ? e.id : (w.app || w.resource || w.id), e, w.app)
			item.windows.push(w)
			if (!item.entry && !item.icon) item.icon = w.icon || (String(w.app || "").toLowerCase().endsWith(".exe") ? "wacos-app-windows" : "")
		}
		return out
	}

	function activateApp(item) {
		if (item.windows.length === 0) {
			if (item.entry) item.entry.execute()
			return
		}
		// Prefer the window nearest the top of the stack.
		let best = item.windows[0], bestIdx = -1
		for (const w of item.windows) {
			const i = order.indexOf(w.id)
			if (i > bestIdx) { bestIdx = i; best = w }
		}
		wm("toggle " + best.id)
	}

	// ---- apps ----------------------------------------------------------
	readonly property var apps: {
		const list = DesktopEntries.applications.values.filter(e => !e.noDisplay)
		list.sort((a, b) => a.name.localeCompare(b.name))
		return list
	}
	function launch(entry) { close(); entry.execute() }
	function missionControl() { run(["qdbus6", "org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", "Overview"]) }

	// ---- system figures ------------------------------------------------
	property int cpu: 0
	property int mem: 0
	property real memUsedGb: 0
	property real memTotalGb: 0
	property var _cpuPrev: null

	FileView { id: statFile; path: "/proc/stat"; onLoaded: root._readCpu(text()) }
	FileView { id: memFile; path: "/proc/meminfo"; onLoaded: root._readMem(text()) }
	Timer {
		interval: 3000; running: true; repeat: true; triggeredOnStart: true
		onTriggered: { statFile.reload(); memFile.reload() }
	}
	function _readCpu(t) {
		const p = t.split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
		const idle = p[3] + (p[4] || 0)
		const total = p.reduce((a, b) => a + b, 0)
		if (_cpuPrev) {
			const dt = total - _cpuPrev.total
			if (dt > 0) cpu = Math.round(100 * (1 - (idle - _cpuPrev.idle) / dt))
		}
		_cpuPrev = { idle: idle, total: total }
	}
	function _readMem(t) {
		const get = k => { const m = t.match(new RegExp(k + ":\\s+(\\d+)")); return m ? Number(m[1]) : 0 }
		const total = get("MemTotal"), avail = get("MemAvailable")
		if (total > 0) {
			mem = Math.round(100 * (total - avail) / total)
			memUsedGb = (total - avail) / 1048576
			memTotalGb = total / 1048576
		}
	}

	// ---- commands from outside (keyboard shortcuts call `qs ipc call shell ...`) ----
	IpcHandler {
		target: "shell"
		function toggle(name: string): void { root.toggle(name) }
		function close(): void { root.close() }
		function dark(on: bool): void { Prefs.dark = on }
		function settings(page: string): void { root.openSettings(page) }
		function lock(): void { root.locked = true }
		function macinstall(path: string): void { root.macSource = ""; root.macSource = path }
		function state(): string { return JSON.stringify({ panel: root.panel, windows: root.windows.length, banners: root.banners.length, notifications: root.notifications.length, apps: root.apps.length, locked: root.locked, dark: Theme.dark }) }
		function widgets(on: bool): void { Prefs.showWidgets = on }
		// For tests: the open windows with the app each one was matched to.
		function windows(): string { return JSON.stringify(root.windows.map(w => ({ app: w.app, title: w.title, name: (root.entryFor(w.app) || {}).name || "", icon: (root.entryFor(w.app) || {}).icon || "" }))) }
	}

	function run(cmd) { Quickshell.execDetached(cmd) }

	// The timer shared by the desktop widget and Control Centre.
	property int timerSecs: 300
	property bool timerRunning: false
	readonly property string timerText: String(Math.floor(timerSecs / 60)).padStart(2, "0") + ":" + String(timerSecs % 60).padStart(2, "0")
	function timerToggle() { if (timerSecs === 0) timerSecs = 300; timerRunning = !timerRunning }
	function timerReset() { timerRunning = false; timerSecs = 300 }
	Timer { interval: 1000; repeat: true; running: root.timerRunning; onTriggered: { root.timerSecs -= 1; if (root.timerSecs <= 0) { root.timerRunning = false; root.timerSecs = 0; root.run(["notify-send", "-a", "Timer", "Timer", "Time is up."]) } } }

	property bool powerSaver: false
	readonly property bool nightLight: Prefs.nightLight
	onNightLightChanged: run(["wacos-nightlight", nightLight ? "on" : "off"])

	// Tell the compositor's glass effect about the glass settings.
	readonly property string glassKey: [Prefs.glassLevel, Prefs.glassBend, Prefs.glassLiquid, Prefs.glassGrain].join(" ")
	onGlassKeyChanged: glassTimer.restart()
	Timer {
		id: glassTimer
		interval: 250; running: true
		onTriggered: root.run(["wacos-glass", String(Prefs.glassLevel), String(Prefs.glassBend), Prefs.glassLiquid ? "1" : "0", Prefs.glassGrain ? "1" : "0"])
	}

	// Make other apps and window title bars follow light/dark and the accent colour.
	readonly property string appearanceKey: (Prefs.dark ? "dark" : "light") + " " + Prefs.accent
	onAppearanceKeyChanged: appearanceTimer.restart()
	Timer {
		id: appearanceTimer
		interval: 500; running: true
		onTriggered: root.run(["wacos-appearance", Prefs.dark ? "dark" : "light", Prefs.accent])
	}
}
