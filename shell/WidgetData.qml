pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import QtQuick
import "lib/Widgets.js" as W
import "lib/Paths.js" as Paths

// What the desktop widgets show. Each feed runs only while a widget that needs it is on the desktop (or the
// gallery is open), and the online ones only after they have been turned on. The built-in apps' own saved files
// are read and written here, so a widget and its app always show the same thing.
Singleton {
	id: root
	readonly property string home: Quickshell.env("HOME")
	readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (home + "/.local/share")) + "/wacos/"
	readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")) + "/wacos/"

	// ---- which feeds are wanted ----
	readonly property bool active: WidgetStore.shown && !Shell.locked
	readonly property var inUse: {
		const s = {}
		for (const i of WidgetStore.widgets) { if (i.cards) for (const c of i.cards) s[c.type] = true; else s[i.type] = true }
		return s
	}
	property string previewType: ""      // the widget picked in the gallery: its feed runs for the preview
	function want() { for (let k = 0; k < arguments.length; k++) if (inUse[arguments[k]] || previewType === arguments[k]) return active; return false }

	// ---- the clock ----
	property date now: new Date()
	readonly property bool h24: Prefs.opt("clock-24h", false) === true
	readonly property string minuteKey: Qt.formatDateTime(now, "yyyyMMddHHmm")
	Timer { interval: 1000; repeat: true; running: root.active; triggeredOnStart: true; onTriggered: root.now = new Date() }
	function time(d) { return W.clock(d, h24, false) + (h24 ? "" : " " + W.ampm(d)) }

	// Time zones of the World Clock's cities: minutes east of UTC, asked from the system's own zone data.
	property var offsets: ({})
	readonly property var cityNames: clockStore.extra.cities || ["London", "New York", "Tokyo"]
	Process {
		id: zoneProc
		command: ["sh", "-c", 'for z in "$@"; do o=$(TZ="$z" date +%z); echo "$z $o"; done', "sh"].concat(Object.values(W.cities).filter((z, i, a) => a.indexOf(z) === i))
		stdout: StdioCollector { onStreamFinished: {
			const o = {}
			for (const l of text.split("\n")) { const p = l.trim().split(" "); if (p.length === 2) { const v = parseInt(p[1].slice(1, 3)) * 60 + parseInt(p[1].slice(3, 5)); o[p[0]] = p[1][0] === "-" ? -v : v } }
			root.offsets = o
		} }
	}
	Timer { interval: 1800000; repeat: true; running: root.want("worldclock"); triggeredOnStart: true; onTriggered: zoneProc.running = true }
	// The date as a clock in that city would show it, and "Today, +3HRS".
	function cityTime(name) {
		const z = W.cities[name]; if (!z || offsets[z] === undefined) return null
		const diff = offsets[z] + now.getTimezoneOffset()
		const t = new Date(now.getTime() + diff * 60000)
		const dd = Math.round((new Date(t.getFullYear(), t.getMonth(), t.getDate()) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
		const h = diff / 60
		return { t: t, off: (dd === 0 ? "Today" : dd > 0 ? "Tomorrow" : "Yesterday") + ", " + (h >= 0 ? "+" : "-") + (Math.abs(h) % 1 === 0 ? Math.abs(h) : Math.abs(h).toFixed(1)) + "HRS", short: (h >= 0 ? "+" : "-") + (Math.abs(h) % 1 === 0 ? Math.abs(h) : Math.abs(h).toFixed(1)) + "HRS" }
	}

	// ---- the built-in apps' saved files ----
	component Store: FileView {
		id: sf
		property string name
		property alias items: sa.items
		property alias extra: sa.extra
		path: root.dataDir + name + ".json"
		blockLoading: true; printErrors: false; watchChanges: true
		onFileChanged: reload()
		onAdapterUpdated: writeAdapter()
		// Read now: blockLoading alone does not, and a change made before the file is in would be saved over it.
		Component.onCompleted: sf.waitForJob()
		JsonAdapter { id: sa; property var items: []; property var extra: ({}) }
	}
	Store { id: remindersStore; name: "reminders" }
	Store { id: notesStore; name: "notes" }
	Store { id: calendarStore; name: "calendar" }
	Store { id: clockStore; name: "clock" }
	Store { id: stickiesStore; name: "stickies" }
	Store { id: webStore; name: "web" }

	// Reminders: { id, text, done, flag, due "yyyy-MM-dd", list }
	readonly property var reminders: remindersStore.items
	readonly property var openReminders: reminders.filter(r => !r.done)
	readonly property string todayKey: W.dayKey(now)
	function reminderWhen(r) { return !r.due ? "" : r.due === todayKey ? "Today" : r.due < todayKey ? "Overdue" : Qt.formatDate(new Date(r.due), "ddd d MMM") }
	function toggleReminder(id) { remindersStore.items = reminders.map(r => r.id === id ? Object.assign({}, r, { done: !r.done, doneAt: Date.now() }) : r) }
	function addReminder(text) { text = text.trim(); if (text === "") return; const lists = remindersStore.extra.lists; remindersStore.items = reminders.concat([{ id: Date.now(), text: text, done: false, flag: false, due: "", list: lists && lists.length > 0 ? lists[0].name : "Reminders" }]) }
	function removeReminder(id) { remindersStore.items = reminders.filter(r => r.id !== id) }
	readonly property int doneToday: reminders.filter(r => r.done && r.doneAt && W.dayKey(new Date(r.doneAt)) === todayKey).length

	// Notes: { id, folder, text, at, pinned }
	readonly property var notes: notesStore.items.filter(n => (n.text || "").trim() !== "").sort((a, b) => (b.at || 0) - (a.at || 0))
	function noteTitle(n) { const l = (n.text || "").split("\n").map(s => s.trim()).filter(s => s !== ""); return l.length > 0 ? l[0].slice(0, 80) : "New Note" }
	function notePreview(n) { return (n.text || "").split("\n").map(s => s.trim()).filter(s => s !== "").slice(1).join(" ").slice(0, 600) }
	function edited(ms) {
		const t = new Date(ms), d = Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(t.getFullYear(), t.getMonth(), t.getDate())) / 86400000)
		return d === 0 ? time(t) : d === 1 ? "Yesterday" : t.getDate() + "/" + (t.getMonth() + 1) + "/" + String(t.getFullYear()).slice(2)
	}
	function addNote(text) { const id = Date.now(); notesStore.items = notesStore.items.concat([{ id: id, folder: (notesStore.extra.folders || ["Notes"])[0], text: text, at: id, pinned: false }]); return id }
	function setNote(id, text) { notesStore.items = notesStore.items.map(n => n.id === id ? Object.assign({}, n, { text: text, at: Date.now() }) : n) }
	function removeNote(id) { notesStore.items = notesStore.items.filter(n => n.id !== id) }
	// Journal: one note a day, whose first line is "Journal 26 Dec 2026".
	function journalHead(d) { return "Journal " + d.getDate() + " " + W.months[d.getMonth()].slice(0, 3) + " " + d.getFullYear() }
	readonly property var journal: notes.filter(n => (n.text || "").indexOf("Journal ") === 0)
	readonly property var journalToday: { const h = journalHead(now); return journal.find(n => noteTitle(n) === h) || null }

	// Calendar: { id, day "yyyy-MM-dd", text, time?, tint? }
	readonly property var events: calendarStore.items
	readonly property var coming: {
		const to = W.dayKey(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 14))
		return events.filter(e => e.day >= todayKey && e.day <= to).sort((a, b) => a.day < b.day ? -1 : a.day > b.day ? 1 : String(a.time || "") < String(b.time || "") ? -1 : 1)
	}
	function eventsOn(k) { return events.filter(e => e.day === k) }
	function dayWord(k) {
		if (k <= todayKey) return "Today"
		const tm = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
		return k === W.dayKey(tm) ? "Tomorrow" : Qt.formatDate(new Date(k), "ddd d MMM")
	}
	function addEvent(day, text) { text = text.trim(); if (text === "") return; calendarStore.items = events.concat([{ id: Date.now(), day: day, text: text }]) }
	function removeEvent(id) { calendarStore.items = events.filter(e => e.id !== id) }
	readonly property var eventTints: ["#0a84ff", "#30d158", "#ff9f0a", "#ff453a", "#bf5af2", "#64d2ff"]

	// Stickies: { id, text, tint, at }; a Stickies widget keeps the id of its note.
	readonly property var stickies: stickiesStore.items
	function sticky(id) { return stickies.find(s => String(s.id) === String(id)) || null }
	function newSticky(tint) { const id = "s" + Date.now(); stickiesStore.items = stickies.concat([{ id: id, text: "", tint: tint || W.papers[0], at: Date.now() }]); return id }
	function setSticky(id, patch) { stickiesStore.items = stickies.map(s => String(s.id) === String(id) ? Object.assign({}, s, patch, { at: Date.now() }) : s) }

	// The Clock app's timers: { id, label, total, end (ms, 0 when paused), left }
	readonly property var clockTimers: clockStore.extra.timers || []
	function timerLeft(t) { return t.end > 0 ? Math.max(0, Math.ceil((t.end - now.getTime()) / 1000)) : (t.left || 0) }

	// The Web app's bookmarks and Reading List.
	function marks(l) { return (l || []).map(b => ({ name: b.t || b.title || b.name || "", url: b.u || b.url || "" })).filter(b => b.url !== "") }
	readonly property var bookmarks: marks(W.webBookmarks(webStore.extra))
	readonly property var readingList: marks(webStore.extra.reading)

	// ---- the stopwatch (the timer itself is Shell's, shared with Control Centre and the Island) ----
	property bool showWatch: false       // which of the two the Timer widget shows: the last one started or picked
	property bool watchRunning: false
	property real watchHeld: 0
	property real watchSince: 0
	property var watchLaps: []
	property real watchValue: 0
	function watchToggle() { if (watchRunning) { watchHeld = watchValue; watchRunning = false } else { watchSince = Date.now(); watchRunning = true; showWatch = true } }
	function watchReset() { watchRunning = false; watchHeld = 0; watchValue = 0; watchLaps = [] }
	function watchLap() { watchLaps = [watchValue].concat(watchLaps).slice(0, 30) }
	Timer { interval: 100; repeat: true; running: root.watchRunning; onTriggered: root.watchValue = root.watchHeld + (Date.now() - root.watchSince) / 1000 }
	readonly property int timerLength: Math.max(Shell.timerSecs, _timerLength)
	property int _timerLength: 300
	Connections { target: Shell; function onTimerRunningChanged() { if (Shell.timerRunning) { root._timerLength = Shell.timerSecs; root.showWatch = false } } }

	// ---- what is playing ----
	readonly property var player: {
		const all = Mpris.players.values
		for (const p of all) if (p.isPlaying) return p
		return all.length > 0 ? all[0] : null
	}
	property real position: 0
	Timer { interval: 1000; repeat: true; running: root.want("music", "applemusic", "podcasts", "islandcard") && root.player !== null; triggeredOnStart: true; onTriggered: { if (root.player) { root.player.positionChanged(); root.position = root.player.position } } }

	// ---- batteries ----
	readonly property var batteries: {
		const out = []
		const kind = d => { const n = (d.model || d.nativePath || "").toLowerCase(); return /buds|pods|ear/.test(n) ? "earbuds" : /head/.test(n) ? "headphones" : /mouse|mx/.test(n) ? "mouse" : /key/.test(n) ? "keyboard" : /phone/.test(n) ? "phone" : /pad|controller/.test(n) ? "gamepad" : /watch/.test(n) ? "watch" : /speaker/.test(n) ? "speaker" : "device" }
		for (const d of UPower.devices.values) {
			if (!d.ready || d.percentage === undefined) continue
			if (d.isLaptopBattery) out.unshift({ name: "This Computer", kind: "laptop", level: Math.round(d.percentage * 100), charging: d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged && !UPower.onBattery, note: d.state === UPowerDeviceState.Charging ? "Charging" : UPower.onBattery ? "On battery" : "Plugged in" })
			else if (d.isPresent !== false && d.model) out.push({ name: d.model, kind: kind(d), level: Math.round(d.percentage * 100), charging: d.state === UPowerDeviceState.Charging, note: d.state === UPowerDeviceState.Charging ? "Charging" : "Connected" })
		}
		return out
	}
	readonly property string batteryFx: Prefs.opt("battery-widget-fx", "pulse")

	// ---- system figures: disk, network and disk speed, with a minute of history for the graphs ----
	readonly property int points: 60
	property var histDown: new Array(60).fill(0)
	property var histUp: new Array(60).fill(0)
	property var histRead: new Array(60).fill(0)
	property var histWrite: new Array(60).fill(0)
	property var histCpu: new Array(60).fill(0)
	property var histMem: new Array(60).fill(0)
	property real down: 0
	property real up: 0
	property real diskRead: 0
	property real diskWrite: 0
	property int disk: 0
	property real uptime: 0
	property var drives: []              // { name, total, free } in bytes
	property var _prev: null
	Process {
		id: sysProc
		command: ["sh", "-c", "awk 'NR>2 && $1 !~ /^lo:/ {d+=$2; u+=$10} END {print d+0, u+0}' /proc/net/dev; awk '$3 ~ /^(sd[a-z]+|vd[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+)$/ {r+=$6; w+=$10} END {print r*512, w*512}' /proc/diskstats; cut -d' ' -f1 /proc/uptime; df -B1 --output=target,size,avail -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | tail -n +2; df -B1 --output=target,size,avail / | tail -1"]
		stdout: StdioCollector { onStreamFinished: {
			const l = text.split("\n"), n = l[0].split(" ").map(Number), d = (l[1] || "0 0").split(" ").map(Number), t = Date.now()
			if (root._prev && t > root._prev.t) {
				const dt = (t - root._prev.t) / 1000
				root.down = Math.max(0, (n[0] - root._prev.d) / dt); root.up = Math.max(0, (n[1] - root._prev.u) / dt)
				root.diskRead = Math.max(0, (d[0] - root._prev.r) / dt); root.diskWrite = Math.max(0, (d[1] - root._prev.w) / dt)
			}
			root._prev = { t: t, d: n[0], u: n[1], r: d[0], w: d[1] }
			root.uptime = parseFloat(l[2]) || 0
			const seen = {}, dr = []
			for (const row of l.slice(3)) {
				const p = row.trim().split(/\s+/)
				if (p.length < 3 || seen[p[0]] || Number(p[1]) < 1073741824 || /^\/(boot|snap|run|dev|sys|proc)/.test(p[0])) continue
				seen[p[0]] = true
				dr.push({ name: p[0] === "/" ? "System" : p[0].split("/").pop(), total: Number(p[1]), free: Number(p[2]) })
			}
			root.drives = dr
			if (dr.length > 0) root.disk = Math.round(100 * (1 - dr[0].free / dr[0].total))
			const push = (a, v) => { const o = a.slice(1); o.push(v); return o }
			root.histDown = push(root.histDown, root.down); root.histUp = push(root.histUp, root.up)
			root.histRead = push(root.histRead, root.diskRead); root.histWrite = push(root.histWrite, root.diskWrite)
			root.histCpu = push(root.histCpu, Shell.cpu); root.histMem = push(root.histMem, Shell.mem)
		} }
	}
	Timer { interval: 2000; repeat: true; running: root.want("system", "netdisk", "pcmanager", "activitymon", "findmy", "islandcard", "storage"); triggeredOnStart: true; onTriggered: sysProc.running = true }
	function uptimeText() { const s = uptime, d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60); return (d > 0 ? d + " d " : "") + h + " h " + m + " min" }
	readonly property string hostName: hostFile.text().trim() || "WacOS"
	FileView { id: hostFile; path: "/etc/hostname"; blockLoading: true; printErrors: false }

	// PC Manager's cleanup: the thumbnail cache, which the system makes again when it is needed.
	property string cleanNote: ""
	Process { id: cleanProc; command: ["sh", "-c", "s=$(du -sm ~/.cache/thumbnails 2>/dev/null | cut -f1); rm -rf ~/.cache/thumbnails/* 2>/dev/null; echo ${s:-0}"]; stdout: StdioCollector { onStreamFinished: root.cleanNote = "Freed " + (parseInt(text) || 0) + " MB" } }
	function freeUp() { cleanProc.running = true }

	// ---- screen time: counted here, on this computer, from the window in front ----
	readonly property bool screenOn: Prefs.opt("screen-time", true) !== false
	property var screen: ({})            // "yyyy-MM-dd" -> { apps: { name: seconds }, hours: [24 x seconds] }
	// The widgets' own count. screentime.json is Settings' Screen Time record (SettingsAgent.qml), in another
	// form: sharing it, each saved over the other's history.
	FileView {
		id: screenFile
		path: root.dataDir + "screentime-widgets.json"
		blockLoading: true; printErrors: false
		onLoaded: { try { root.screen = JSON.parse(text()) || {} } catch (e) { root.screen = {} } }
		onLoadFailed: oldScreen.path = root.dataDir + "screentime.json"   // take over what was counted before
	}
	FileView {
		id: oldScreen
		printErrors: false
		onLoaded: {
			try {
				const old = JSON.parse(text()), days = {}
				for (const k in old) if (/^\d{4}-\d\d-\d\d$/.test(k)) days[k] = old[k]
				root.screen = Object.assign(days, root.screen)
			} catch (e) {}
		}
	}
	Timer {
		interval: 10000; repeat: true; running: root.screenOn && !Shell.locked
		onTriggered: {
			if (!Shell.activeWindow) return
			const k = W.dayKey(new Date()), s = Object.assign({}, root.screen), d = s[k] ? { apps: Object.assign({}, s[k].apps), hours: s[k].hours.slice() } : { apps: {}, hours: new Array(24).fill(0) }
			const name = Shell.activeAppName
			d.apps[name] = (d.apps[name] || 0) + 10; d.hours[new Date().getHours()] += 10
			// Time in an AI assistant inside a browser is counted by the window's title.
			const title = (Shell.activeWindow.title || "").toLowerCase(), ai = root.aiNames.find(a => title.indexOf(a.toLowerCase()) >= 0 || name.toLowerCase().indexOf(a.toLowerCase()) >= 0)
			if (ai) { d.ai = Object.assign({}, d.ai); d.ai[ai] = (d.ai[ai] || 0) + 10 }
			s[k] = d
			const keys = Object.keys(s).sort(); while (keys.length > 8) delete s[keys.shift()]
			root.screen = s
			if (++root._screenSaves % 6 === 0) screenFile.setText(JSON.stringify(s))
		}
	}
	property int _screenSaves: 0
	readonly property var aiNames: ["Claude", "ChatGPT", "Gemini", "Copilot", "Perplexity", "Grok", "DeepSeek", "Mistral"]
	// One day's figures: total seconds, apps sorted by time, seconds per hour.
	function screenDay(back) {
		const d = screen[W.dayKey(new Date(now.getFullYear(), now.getMonth(), now.getDate() - (back || 0)))] || { apps: {}, hours: new Array(24).fill(0), ai: {} }
		const sorted = o => Object.keys(o || {}).map(n => ({ name: n, secs: o[n] })).sort((a, b) => b.secs - a.secs)
		const apps = sorted(d.apps), ai = sorted(d.ai)
		return { total: apps.reduce((t, a) => t + a.secs, 0), apps: apps, hours: d.hours, ai: ai, aiTotal: ai.reduce((t, a) => t + a.secs, 0) }
	}
	readonly property var today: screenDay(0)

	// ---- switches ----
	property var wifiOn: null            // null = unavailable
	property var btOn: null
	Process {
		id: radioProc
		command: ["sh", "-c", "nmcli -t radio wifi 2>/dev/null || echo none; bluetoothctl show 2>/dev/null | grep -m1 Powered || echo none"]
		stdout: StdioCollector { onStreamFinished: {
			const l = text.split("\n")
			root.wifiOn = /enabled/.test(l[0]) ? true : /disabled/.test(l[0]) ? false : null
			root.btOn = /yes/.test(l[1] || "") ? true : /no/.test(l[1] || "") && !/none/.test(l[1]) ? false : null
		} }
	}
	Timer { interval: 5000; repeat: true; running: root.want("switches"); triggeredOnStart: true; onTriggered: radioProc.running = true }
	function setWifi(on) { if (wifiOn === null) return; wifiOn = on; Shell.run(["nmcli", "radio", "wifi", on ? "on" : "off"]) }
	function setBt(on) { if (btOn === null) return; btOn = on; Shell.run(["bluetoothctl", "power", on ? "on" : "off"]) }

	// ---- files: recent ones, pictures of a folder, books, wallpapers ----
	property var recentFiles: []
	Process {
		id: recentProc
		command: ["sh", "-c", "grep -o 'href=\"file://[^\"]*\"' ~/.local/share/recently-used.xbel 2>/dev/null | tail -40"]
		stdout: StdioCollector { onStreamFinished: {
			const out = []
			for (const l of text.split("\n").reverse()) { const m = l.match(/href="(file:\/\/.*)"/); if (m) { try { const p = Paths.fromXbel(m[1]); if (out.indexOf(p) < 0) out.push(p) } catch (e) {} } }
			root.recentFiles = out.slice(0, 12)
		} }
	}
	Timer { interval: 30000; repeat: true; running: root.want("quicklook"); triggeredOnStart: true; onTriggered: recentProc.running = true }

	property var albums: ({})            // folder -> [paths]
	property string _albumFolder: ""
	Process {
		id: albumProc
		// Screenshots can show private things: never in a slideshow unless that folder itself is chosen.
		command: ["sh", "-c", "find \"$1\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) ! -ipath '*screenshot*' 2>/dev/null | head -500", "sh", root._albumFolder]
		stdout: StdioCollector { onStreamFinished: { const a = Object.assign({}, root.albums); a[root._albumFolder] = text.split("\n").filter(p => p !== ""); root.albums = a } }
	}
	function album(folder) {
		const f = folder && folder !== "" ? folder : home + "/Pictures"
		if (albums[f] === undefined && !albumProc.running) { _albumFolder = f; albumProc.running = true }
		return albums[f] || []
	}
	function relist(folder) { const a = Object.assign({}, albums); delete a[folder && folder !== "" ? folder : home + "/Pictures"]; albums = a }
	readonly property int photoStep: Math.floor(now.getTime() / 15000)

	property var books: null             // null = not read yet
	readonly property string bookFolder: Prefs.opt("books-folder", home + "/Documents/Books")
	Process {
		id: bookProc
		command: ["sh", "-c", "find \"$1\" -maxdepth 2 -type f \\( -iname '*.epub' -o -iname '*.pdf' \\) 2>/dev/null | head -60", "sh", root.bookFolder]
		stdout: StdioCollector { onStreamFinished: root.books = text.split("\n").filter(p => p !== "") }
	}
	Timer { interval: 60000; repeat: true; running: root.want("books"); triggeredOnStart: true; onTriggered: bookProc.running = true }
	onBookFolderChanged: bookProc.running = true

	property var wallpapers: []
	Process {
		id: wallProc
		command: ["sh", "-c", "ls -1 /usr/share/wacos/wallpapers/*.jpg /usr/share/wacos/wallpapers/*.png \"$HOME\"/Pictures/Wallpapers/*.jpg \"$HOME\"/Pictures/Wallpapers/*.png \"$HOME\"/Pictures/*.jpg \"$HOME\"/Pictures/*.png 2>/dev/null | head -80"]
		stdout: StdioCollector { onStreamFinished: root.wallpapers = [""].concat(text.split("\n").filter(p => p !== "")) }
	}
	Timer { interval: 120000; repeat: true; running: root.want("wallpaper"); triggeredOnStart: true; onTriggered: wallProc.running = true }
	function wallStep(by) {
		if (wallpapers.length === 0) return
		const at = Math.max(0, wallpapers.indexOf(Prefs.wallpaper))
		Prefs.wallpaper = wallpapers[by === 0 ? Math.floor(Math.random() * wallpapers.length) : (at + by + wallpapers.length) % wallpapers.length]
	}

	function open(path) { Shell.run(["wacos-open", path]) }
	function openUrl(url) { Shell.run(["xdg-open", url]) }
	function app(name, arg) { Shell.run(arg ? ["wacos-app", name, arg] : ["wacos-app", name]) }

	// ---- the internet ----
	readonly property bool netAllowed: Prefs.opt("allow-internet", true) !== false
	function get(url, done) {
		const r = new XMLHttpRequest()
		r.onreadystatechange = () => { if (r.readyState === XMLHttpRequest.DONE) done(r.status === 200 ? r.responseText : null) }
		r.open("GET", url); r.send()
	}
	function getJson(url, done) { get(url, t => { let v = null; try { v = t ? JSON.parse(t) : null } catch (e) {} done(v) }) }

	// Weather: one cache file shared with the Weather app (~/.cache/wacos/weather.json), Open-Meteo's own values.
	readonly property bool weatherOn: netAllowed && Prefs.opt("net-weather", true) !== false
	readonly property bool fahrenheit: Prefs.opt("weather-temp", "c") === "f"
	property var weather: null
	property string weatherStatus: "Loading..."
	FileView {
		id: weatherFile
		path: root.cacheDir + "weather.json"
		blockLoading: true; printErrors: false; watchChanges: true
		onFileChanged: reload()
		onLoaded: { try { const v = JSON.parse(text()); if (v && v.current && v.daily) root.weather = v } catch (e) {} }
	}
	function deg(c) { return Math.round(fahrenheit ? c * 9 / 5 + 32 : c) }
	property string zone: ""
	Process { running: true; command: ["readlink", "-f", "/etc/localtime"]; stdout: StdioCollector { onStreamFinished: root.zone = text.trim() } }
	function fetchWeather() {
		if (!weatherOn) { weatherStatus = netAllowed ? "Turned off in Settings" : "Internet is off"; return }
		const load = (name, lat, lon) => getJson("https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=7&timezone=auto", f => {
			if (!f || !f.current) { weatherStatus = "No connection"; return }
			const v = { place: { name: name, lat: lat, lon: lon }, current: f.current, hourly: f.hourly, daily: f.daily, utc_offset_seconds: f.utc_offset_seconds, fetched: Date.now() }
			weather = v; weatherFile.setText(JSON.stringify(v))
		})
		// The Weather app's first city, else the city chosen in Settings, else the city of the time zone.
		const first = (weatherApp.extra.cities || [])[0]
		if (first && Prefs.weatherCity === "") { load(first.name, first.lat, first.lon); return }
		const name = Prefs.weatherCity !== "" ? Prefs.weatherCity : (zone.split("/").pop() || "").replace(/_/g, " ")
		if (name === "") return
		getJson("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name), g => {
			if (!g || !g.results || g.results.length === 0) { weatherStatus = g ? "City not found" : "No connection"; return }
			load(g.results[0].name, g.results[0].latitude, g.results[0].longitude)
		})
	}
	Store { id: weatherApp; name: "weather" }
	readonly property bool weatherStale: !weather || now.getTime() - (weather.fetched || 0) > 30 * 60000
	Timer { interval: 60000; repeat: true; running: root.want("weather", "islandcard", "sun") && root.zone !== ""; triggeredOnStart: true; onTriggered: if (root.weatherStale) root.fetchWeather() }
	Connections { target: Prefs; function onWeatherCityChanged() { root.weather = null; root.fetchWeather() } }
	onWeatherOnChanged: if (weatherOn && want("weather")) fetchWeather()
	// The hour the forecast starts from, in the place's own time.
	readonly property int weatherHour: {
		if (!weather || !weather.hourly) return 0
		const local = new Date(now.getTime() + ((weather.utc_offset_seconds || 0) + now.getTimezoneOffset() * 60) * 1000)
		const key = Qt.formatDateTime(local, "yyyy-MM-ddTHH:00")
		const i = weather.hourly.time.indexOf(key)
		return i < 0 ? 0 : i
	}

	// The online widgets. Each is off until it is turned on, and also needs "Allow internet features".
	component Feed: QtObject {
		id: feed
		property string name
		property string title
		property string source
		property var choices: [15, 30, 120]
		readonly property bool on: Prefs.opt("net-" + name, false) === true
		readonly property int minutes: Prefs.opt("net-" + name + "-every", choices[1])
		property var rows: []            // { name, value, change, sub, url }
		property real fetched: 0
		property bool failed: false
		readonly property bool live: root.netAllowed && on
		readonly property string stamp: fetched > 0 ? root.time(new Date(fetched)) : ""
		readonly property string state: !root.netAllowed ? "Internet is off" : !on ? "Off" : failed ? "Offline" : rows.length === 0 ? (fetched > 0 ? "Nothing to show" : "Loading...") : ""
		property var fetch: null
		function turnOn() { Prefs.setOpt("net-" + name, true) }
		function turnOff() { Prefs.setOpt("net-" + name, false) }
		function refresh(force) { if (live && fetch && (force || Date.now() - fetched > minutes * 60000 - 5000)) fetch(feed) }
		function done(r) { if (r) { rows = r; failed = false } else failed = true; fetched = Date.now() }   // null: the fetch failed
		onLiveChanged: if (live && root.want(name)) refresh(true)
	}
	readonly property var feeds: [stocks, gold, cricket, funds, news]
	function feed(type) { return feeds.find(f => f.name === type) || null }
	Timer { interval: 30000; repeat: true; running: root.want("stocks", "gold", "cricket", "funds", "news"); triggeredOnStart: true; onTriggered: { for (const f of root.feeds) if (root.want(f.name)) f.refresh(false) } }

	readonly property var stockSymbols: Prefs.opt("stocks-symbols", ["^NSEI", "^BSESN", "AAPL", "MSFT", "GOOGL", "NVDA", "TSLA", "AMZN"])
	function quote(symbol, done) {
		getJson("https://query1.finance.yahoo.com/v8/finance/chart/" + encodeURIComponent(symbol) + "?range=1d&interval=1d", j => {
			try { const m = j.chart.result[0].meta; done({ price: m.regularMarketPrice, prev: m.chartPreviousClose || m.previousClose, currency: m.currency, name: m.shortName || symbol }) } catch (e) { done(null) }
		})
	}
	function money(v) { return v >= 1000 ? Math.round(v).toLocaleString(Qt.locale("en_IN"), "f", 0) : v.toFixed(2) }
	Feed {
		id: stocks; name: "stocks"; title: "Stocks"; source: "Yahoo Finance"; choices: [1, 2, 5]
		fetch: f => {
			const want = root.stockSymbols, got = new Array(want.length); let left = want.length
			want.forEach((s, k) => root.quote(s, q => {
				if (q) got[k] = { name: s.replace("^NSEI", "NIFTY 50").replace("^BSESN", "SENSEX").replace("^", ""), value: root.money(q.price), change: q.prev ? (q.price - q.prev) / q.prev * 100 : 0, sub: q.currency || "", url: "https://finance.yahoo.com/quote/" + encodeURIComponent(s) }
				if (--left === 0) { const rows = got.filter(r => !!r); f.done(rows.length > 0 || want.length === 0 ? rows : null) }
			}))
		}
	}
	// Gold per 10 g from the world price and the rupee rate: close to, not the same as, a jeweller's rate.
	readonly property string goldCurrency: Prefs.opt("gold-currency", "INR")
	Feed {
		id: gold; name: "gold"; title: "Gold Rate"; source: "Yahoo Finance"; choices: [15, 60, 360]
		fetch: f => root.quote("GC=F", g => {
			if (!g) { f.done(null); return }
			const make = rate => {
				const per10 = g.price / 31.1035 * 10 * rate, ch = g.prev ? (g.price - g.prev) / g.prev * 100 : 0, sign = root.goldCurrency === "INR" ? "₹" : root.goldCurrency + " "
				f.done([{ name: "24K", value: sign + Math.round(per10).toLocaleString(Qt.locale("en_IN"), "f", 0), change: ch, sub: "approximate" }, { name: "22K", value: sign + Math.round(per10 * 22 / 24).toLocaleString(Qt.locale("en_IN"), "f", 0), change: ch, sub: "approximate" }])
			}
			if (root.goldCurrency === "USD") make(1); else root.quote("USD" + root.goldCurrency + "=X", r => { if (r) make(r.price); else f.done(null) })
		})
	}
	Feed {
		id: cricket; name: "cricket"; title: "Cricket"; source: "ESPN"; choices: [2, 5, 15]
		fetch: f => root.getJson("https://site.api.espn.com/apis/personalized/v2/scoreboard/header?sport=cricket", j => {
			if (!j) { f.done(null); return }
			const out = []
			try {
				for (const lg of j.sports[0].leagues) for (const e of lg.events || []) {
					const c = e.competitors || []
					out.push({ name: e.shortName || e.name, value: c.map(t => (t.abbreviation || t.displayName) + " " + (t.score || "")).join("\n"), change: e.status === "in" ? 1 : 0, sub: e.summary || (e.fullStatus && e.fullStatus.type ? e.fullStatus.type.detail : "") || "", url: e.link || "" })
				}
			} catch (e) {}
			out.sort((a, b) => b.change - a.change)
			f.done(out.slice(0, 8))
		})
	}
	// Mutual funds: the person's own list ("scheme code|name|units|invested"); NAV from AMFI's daily file.
	readonly property var fundList: WidgetStore.list("funds")
	Feed {
		id: funds; name: "funds"; title: "Mutual Funds"; source: "AMFI"; choices: [180, 360, 1440]
		fetch: f => {
			const mine = root.fundList.map(l => l.split("|"))
			if (mine.length === 0) { f.done(null); return }
			root.get("https://portal.amfiindia.com/spages/NAVAll.txt", t => {
				if (!t) { f.done(null); return }
				const nav = {}
				for (const l of t.split("\n")) { const p = l.split(";"); if (p.length >= 6 && mine.some(m => m[0] === p[0])) nav[p[0]] = parseFloat(p[4]) }
				f.done(mine.filter(m => nav[m[0]]).map(m => { const units = parseFloat(m[2]) || 0, inv = parseFloat(m[3]) || 0, val = units * nav[m[0]]; return { name: m[1] || m[0], value: "₹" + nav[m[0]].toFixed(2), change: inv > 0 ? (val - inv) / inv * 100 : 0, sub: units > 0 ? "₹" + Math.round(val).toLocaleString(Qt.locale("en_IN"), "f", 0) : "", worth: val, invested: inv } }))
			})
		}
	}
	readonly property string newsRegion: Prefs.opt("news-region", "IN")
	Feed {
		id: news; name: "news"; title: "News"; source: "Google News"; choices: [15, 30, 120]
		fetch: f => root.get("https://news.google.com/rss?hl=en-" + root.newsRegion + "&gl=" + root.newsRegion + "&ceid=" + root.newsRegion + ":en", t => {
			const out = []
			if (t) {
				const un = s => s.replace(/<!\[CDATA\[|\]\]>/g, "").replace(/&amp;/g, "&").replace(/&#39;|&apos;/g, "'").replace(/&quot;/g, '"').replace(/&lt;/g, "<").replace(/&gt;/g, ">")
				const re = /<item>([\s\S]*?)<\/item>/g; let m
				while ((m = re.exec(t)) && out.length < 12) {
					const pick = tag => { const x = new RegExp("<" + tag + "[^>]*>([\\s\\S]*?)</" + tag + ">").exec(m[1]); return x ? un(x[1]) : "" }
					const src = pick("source"); let title = pick("title")
					if (src && title.endsWith(" - " + src)) title = title.slice(0, -src.length - 3)
					out.push({ name: title, value: "", change: 0, sub: src, url: pick("link") })
				}
			}
			f.done(t && out.length > 0 ? out : null)
		})
	}
}
