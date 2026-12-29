pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Shared state: open windows, the Dock's apps, which panel is showing, system figures.
Singleton {
	id: root

	readonly property string wallpaper: Walls.still !== "" ? Walls.still : Walls.fallback   // the still picture now on the desktop

	// "" or one of: launchpad, spotlight, cc, menu
	property string panel: ""
	function toggle(name) {
		// "spot-island": the Search key opens search in the Dynamic Island.
		if (name === "spotlight" && Prefs.opt("spot-island", false) === true && Prefs.showIsland) { if (Isle.view === "search") Isle.close(); else Isle.pull(); return }
		panel = (panel === name) ? "" : name
	}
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
	// The account's full name, as set in Settings > Users & Groups; the sign-in name while there is none.
	property string fullName: ""
	readonly property string displayName: fullName || userName
	function readName() { nameProc.running = true }
	Process { id: nameProc; running: true; command: ["sh", "-c", "getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1"]; stdout: StdioCollector { onStreamFinished: root.fullName = text.trim() } }

	// Menu shown by the menu bar: { x, items: [{ text, action } | { separator: true }] }
	property var menu: null
	// up: the menu grows upward from the Dock; centre: x is the middle of the thing clicked
	function openMenu(x, items, up, side) { menu = { x: x, items: items, up: up === true, side: side || "" }; panel = "menu" }
	readonly property var minimisedWindows: windows.filter(w => w.minimized)
	// Sign-in items are plain autostart files, as on any Linux desktop.
	function loginFile(id) { return Quickshell.env("HOME") + "/.config/autostart/" + id + ".desktop" }
	function setOpenAtLogin(entry, on) {
		if (on) run(["sh", "-c", 'mkdir -p ~/.config/autostart && for d in /usr/share/applications ~/.local/share/applications; do [ -f "$d/$1.desktop" ] && cp "$d/$1.desktop" ~/.config/autostart/; done', "sh", entry.id])
		else run(["rm", "-f", loginFile(entry.id)])
		const l = (Prefs.opt("login-items", []) || []).filter(i => i !== entry.id); if (on) l.push(entry.id); Prefs.setOpt("login-items", l)
	}
	function pin(id, on) { const l = []; for (const i of Prefs.pinned) if (i !== id) l.push(i); if (on) l.push(id); Prefs.pinned = l }

	// ---- choices kept as lists of names --------------------------------
	function listHas(key, value) { const l = Prefs.opt(key, []); return !!l && l.indexOf(value) >= 0 }
	function listSet(key, value, on) {
		const l = (Prefs.opt(key, []) || []).filter(v => v !== value)
		if (on) l.push(value)
		Prefs.setOpt(key, l)
	}
	// The name the person gave an app in Applications, or its own.
	function appName(e) { if (!e) return ""; const n = Prefs.opt("lp-names", null); return n && n[e.id] ? n[e.id] : e.name }
	function openWith(entry, files) {
		if (!entry || !files.length) return
		if (launching.indexOf(entry.id) < 0) launching = launching.concat([entry.id])
		launchTimeout.restart()
		run(Array.from(entry.command).concat(files))
	}
	// A folder in the Dock, opened as a fan, grid or list above its icon.
	property string stackPath: ""
	property real stackX: 0
	property string stackSide: "bottom"      // where the Dock that opened the folder is
	function openStack(path, x, side) { if (panel === "stack" && stackPath === path) { close(); return } stackPath = path; stackX = x; stackSide = side || "bottom"; panel = "stack" }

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
		for (const id of launching) {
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
			if (item.entry) start(item.entry)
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
	// Every way of starting an app goes through here, so its Dock icon starts bouncing at the click, whatever kind
	// of app it is (Linux, Mac, Windows, Android), and stops when its first window appears.
	property var launching: []      // ids of apps started and not yet on screen
	// spot: where on the screen the app was started from (its Dock icon), so that its window grows out of it
	function start(entry, spot) {
		if (!entry) return
		if (spot && Theme.motion && Prefs.opt("open-effect", "scale") !== "off") run(["wacos-origin", "screen", String(entry.id).toLowerCase(), Math.round(spot.x), Math.round(spot.y), Math.round(spot.width), Math.round(spot.height)])
		if (launching.indexOf(entry.id) < 0) launching = launching.concat([entry.id])
		launchTimeout.restart()
		entry.execute()
	}
	function launched(id) { if (launching.indexOf(id) >= 0) launching = launching.filter(i => i !== id) }
	Timer { id: launchTimeout; interval: 12000; onTriggered: root.launching = [] }
	function launch(entry) { close(); start(entry) }
	function kwin(shortcut) { run(["qdbus6", "org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", shortcut]) }
	function missionControl() { kwin("Overview") }
	// Trackpad gestures (the wacosgestures compositor script); each has a switch in Settings > Trackpad.
	function gesture(name) {
		if (locked || Prefs.opt("ges-" + name.replace("previous-app", "next-app"), true) === false) return
		if (name === "mission") missionControl()
		else if (name === "expose") kwin("ExposeClass")
		else if (name === "launchpad") toggle("launchpad")
		else if (name === "desktop") cornerAction("desktop")
		else if (name === "stage") Stage.toggle()
		else stepApp(name === "next-app" ? 1 : -1)
	}
	// The next or previous app in the Dock's order that has a window.
	function stepApp(by) {
		const open = dockApps.filter(a => a.windows.length > 0)
		if (open.length < 2) return
		const at = open.findIndex(a => a.windows.some(w => w.active))
		// With no app in front, forwards starts at the first app and backwards at the last.
		const next = open[at < 0 ? (by > 0 ? 0 : open.length - 1) : (at + by + open.length) % open.length]
		wm("activate " + next.windows[next.windows.length - 1].id)
	}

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

	// Extra menu bar readouts, read only while one of them is switched on.
	property int disk: 0
	property real netDown: 0   // bytes a second
	property real netUp: 0
	property int temp: 0       // °C, 0 = no sensor
	property var _netPrev: null
	readonly property bool wantExtra: Prefs.opt("bar-disk", false) === true || Prefs.opt("bar-net", false) === true || Prefs.opt("bar-temp", false) === true || Isle.wantNet > 0 || Isle.open
	Process {
		id: extraProc
		command: ["sh", "-c", "df --output=pcent / | tail -1 | tr -dc 0-9; echo; awk 'NR>2 && $1 !~ /^lo:/ {d+=$2; u+=$10} END {print d+0, u+0}' /proc/net/dev; cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1"]
		stdout: StdioCollector {
			onStreamFinished: {
				const l = text.split("\n")
				root.disk = parseInt(l[0]) || 0
				const n = (l[1] || "").split(" ").map(Number), now = Date.now()
				if (root._netPrev && now > root._netPrev.t) {
					const dt = (now - root._netPrev.t) / 1000
					root.netDown = Math.max(0, (n[0] - root._netPrev.d) / dt); root.netUp = Math.max(0, (n[1] - root._netPrev.u) / dt)
				}
				root._netPrev = { t: now, d: n[0], u: n[1] }
				root.temp = Math.round((parseInt(l[2]) || 0) / 1000)
			}
		}
	}
	Timer { interval: 2000; repeat: true; running: root.wantExtra; triggeredOnStart: true; onTriggered: extraProc.running = true }
	function speed(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s" }

	// Notification Centre: the list of waiting notifications.
	function showNotes() { toggle("notes") }

	// Hot corners and the keyboard both end here.
	property bool desktopShown: false
	function cornerAction(name) {
		if (name === "mission") missionControl()
		else if (name === "desktop") { desktopShown = !desktopShown; wm("showdesktop " + (desktopShown ? "on" : "off")) }
		else if (name === "launchpad") toggle("launchpad")
		else if (name === "notifications") showNotes()
		else if (name === "cc") toggle("cc")
		else if (name === "lock") locked = true
		else if (name === "sleep") run(["wacos-setting", "set", "display-off", "1"])
	}

	// Saved choices the compositor does not keep by itself are applied again at sign-in.
	Component.onCompleted: run(["wacos-setting", "restore"])

	// ---- commands from outside (keyboard shortcuts call `qs ipc call shell ...`) ----
	IpcHandler {
		target: "shell"
		function toggle(name: string): void { root.toggle(name) }
		function close(): void { root.close() }
		function dark(on: bool): void { Prefs.dark = on }
		function settings(page: string): void { root.openSettings(page) }
		function lock(): void { root.locked = true }
		function gesture(name: string): void { root.gesture(name) }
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
	// The Control Centre tile and the row in Displays are the same switch.
	readonly property bool nightOpt: Prefs.opt("night-light", false) === true
	onNightOptChanged: if (Prefs.nightLight !== nightOpt) Prefs.nightLight = nightOpt
	onNightLightChanged: { if (nightOpt !== nightLight) Prefs.setOpt("night-light", nightLight); run(["wacos-setting", "set", "night-light", nightLight ? "true" : "false"]) }

	// Tell the compositor's glass effect about the glass settings.
	readonly property string glassKey: [Prefs.glassLevel, Prefs.glassBend, Prefs.glassLiquid, Prefs.glassGrain, Theme.dark].join(" ")
	onGlassKeyChanged: glassTimer.restart()
	Timer {
		id: glassTimer
		interval: 250; running: true
		onTriggered: root.run(["wacos-glass", String(Prefs.glassLevel), String(Prefs.glassBend), Prefs.glassLiquid ? "1" : "0", Prefs.glassGrain ? "1" : "0", Theme.dark ? "1" : "0"])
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
