pragma Singleton
import "lib/Paths.js" as Paths
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import "lib/Sun.js" as Sun

// Wallpapers: which one the desktop shows, the lists Settings offers, downloads, and changing by itself.
//
// The choice is one line in the settings file ("wallpaper-design"), fields separated by "|":
//   still|Name|light|dark        a picture, with an optional night version
//   day|Name|dawn|noon|late|night   four pictures of one place, shown by the sun
//   aerial|Name|4K file|2K file  a moving wallpaper
//   online|Name|file             a picture saved from the online gallery
//   file|Name|/path              one of the person's own pictures
//   colour|Name|#rrggbb          a plain colour
// A picture is "b:name.jpg" (ships with WacOS) or "p:name.jpg" (downloaded). The line holds everything needed to draw
// the desktop, so the long download lists are only read when Settings > Wallpaper opens.
Singleton {
	id: root

	// ---------- places ----------
	readonly property string home: Quickshell.env("HOME")
	readonly property string builtinDir: String(Qt.resolvedUrl("assets/wallpapers")).replace("file://", "")
	readonly property string defaultRoot: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/wacos/wallpapers"
	readonly property string dlRoot: { const d = String(Prefs.opt("wallpaper-download-dir", "")); return d.length > 0 ? d : defaultRoot }
	function pathOf(ref) {
		ref = String(ref || "")
		if (ref.startsWith("b:")) return builtinDir + "/" + ref.slice(2)
		if (ref.startsWith("p:")) return dlRoot + "/photos/" + ref.slice(2)
		return ref
	}

	// ---------- the choice ----------
	readonly property string defaultDesign: "still|Ridgeline|b:ridgeline-noon.jpg|b:ridgeline-night.jpg"
	readonly property string design: {
		const d = String(Prefs.opt("wallpaper-design", ""))
		if (d.length > 0) return d
		return Prefs.wallpaper !== "" ? "file|" + Prefs.wallpaper.split("/").pop() + "|" + Prefs.wallpaper : defaultDesign   // a picture chosen before this page existed
	}
	readonly property var parts: design.split("|")
	readonly property string kind: parts[0]
	readonly property string name: parts[1] || ""
	// time: by the sun (day sets only) · system: follows light and dark · fixed: one appearance
	readonly property string mode: { const m = Prefs.opt("wallpaper-mode", "system"); return kind === "day" ? "time" : (m === "time" ? "system" : m) }
	readonly property bool darkNow: mode === "fixed" ? Prefs.opt("wallpaper-look", "light") === "dark" : Theme.dark
	readonly property string fill: Prefs.opt("wallpaper-fill", "fill")   // fill, fit, stretch, centre, tile
	readonly property bool aerialWanted: Prefs.opt("wallpaper-aerial", true) !== false
	readonly property bool lighterClips: Prefs.opt("wallpaper-aerial-saver", true) !== false   // play the 2K copy: far less memory
	readonly property string city: String(Prefs.opt("wallpaper-city", "") || Prefs.weatherCity || "")

	property date clock: new Date()        // moves once a minute
	property real previewHour: -1          // Settings' "Preview the day" slider; -1: the real time
	readonly property int dayPart: {
		if (previewHour >= 0) { const d = new Date(); d.setHours(Math.floor(previewHour), Math.round((previewHour % 1) * 60), 0, 0); return Sun.part(d, Sun.place(city)) }
		return Sun.part(clock, Sun.place(city))
	}
	function previewDay(hour) { previewHour = hour; previewEnd.restart() }
	Timer { id: previewEnd; interval: 5000; onTriggered: root.previewHour = -1 }
	Timer { interval: 60000; repeat: true; running: true; onTriggered: { root.clock = new Date(); root.autoTick() } }

	// What the desktop draws now: { kind: "image" | "video" | "colour", source, still, colour }
	readonly property var now: {
		const p = parts
		if (kind === "colour") return { kind: "colour", source: "", still: "", colour: p[2] || "#1f3a5f" }
		if (kind === "aerial") {
			const file = clipFile(p[2], p[3])
			return { kind: aerialWanted ? "video" : "image", source: Paths.url(dlRoot + "/aerial/" + file), still: Paths.url(dlRoot + "/aerial/" + file.replace(/\.[^.]+$/, ".jpg")), colour: "#0b1020" }
		}
		let ref = p[2]
		if (kind === "day") ref = p[2 + dayPart] || p[2]
		else if (kind === "still") ref = darkNow && p[3] ? p[3] : p[2]
		else if (kind === "online") ref = dlRoot + "/online/" + p[2]
		const url = Paths.url(pathOf(ref))
		return { kind: "image", source: url, still: url, colour: "#0e1c40" }
	}
	// The picture on the desktop as a still (a clip's first frame): for the lock screen and previews.
	readonly property string still: now.still
	readonly property string fallback: "file://" + builtinDir + "/ridgeline-" + (Theme.dark ? "night" : "noon") + ".jpg"

	// The 2K copy when lighter clips are wanted and it is here (or nothing is here yet), else the 4K file.
	function clipFile(big, small) {
		const haveBig = have.aerial[big] === true, haveSmall = small && have.aerial[small] === true
		if (!scanned) return lighterClips && small ? small : big   // before the first look at the folder: go by the setting
		if (lighterClips && haveSmall) return small
		if (haveBig) return big
		return haveSmall ? small : (lighterClips && small ? small : big)
	}

	function use(line, keepMode) {
		Prefs.setOpt("wallpaper-design", line)
		if (line.startsWith("day|")) { Prefs.setOpt("wallpaper-dayset", line); Prefs.setOpt("wallpaper-mode", "time") }
		else if (!keepMode && Prefs.opt("wallpaper-mode", "system") === "time") Prefs.setOpt("wallpaper-mode", "system")
		stamp()
	}
	function useStill(d) { use("still|" + d.name + "|" + d.light + "|" + (d.dark || "")) }
	function useDaySet(s) { use("day|" + s.name + "|" + s.refs.join("|")) }
	function useClip(c) { use("aerial|" + c.name + "|" + c.file + "|" + (c.file2k || "")) }
	function useOnline(o) { use("online|" + o.title + "|" + o.file) }
	function useFile(path) { use("file|" + String(path).split("/").pop().replace(/\.[^.]+$/, "") + "|" + path) }
	function useColour(hex) { use("colour|" + hex + "|" + hex) }
	function setMode(m) {
		if (m === "time") { const s = String(Prefs.opt("wallpaper-dayset", "")); use(s.length > 0 ? s : "day|Ridgeline|b:ridgeline-dawn.jpg|b:ridgeline-noon.jpg|b:ridgeline-afternoon.jpg|b:ridgeline-night.jpg"); return }
		if (m === "fixed") Prefs.setOpt("wallpaper-look", Theme.dark ? "dark" : "light")   // fixing keeps what shows
		Prefs.setOpt("wallpaper-mode", m)
		if (kind === "day") {   // a day set's midday and night pictures become the still
			const p = parts
			Prefs.setOpt("wallpaper-design", "still|" + p[1] + "|" + p[3] + "|" + p[5])
		}
	}

	// Moving wallpapers stand still when nobody can see them or the battery is in use.
	readonly property bool covered: Shell.windows.some(w => !w.minimized && (w.maximized || w.fullscreen))
	readonly property bool fullscreenApp: Shell.windows.some(w => !w.minimized && w.fullscreen)
	readonly property bool onBattery: UPower.onBattery
	readonly property bool pauseWanted: Prefs.opt("wallpaper-pause", true) !== false
	readonly property bool paused: covered || Shell.locked || saverShowing || (pauseWanted && onBattery)
	property bool saverShowing: false

	// ---------- what ships with WacOS (drawn by tools/wallpapers/gen.py) ----------
	readonly property var builtinStills: [
		{ name: "Ridgeline", light: "b:ridgeline-noon.jpg", dark: "b:ridgeline-night.jpg" },
		{ name: "Dunes", light: "b:dunes-noon.jpg", dark: "b:dunes-night.jpg" },
		{ name: "Fjord", light: "b:fjord-noon.jpg", dark: "b:fjord-night.jpg" },
		{ name: "Lagoon", light: "b:lagoon.jpg", dark: "b:lagoon-dark.jpg" },
		{ name: "Ember", light: "b:ember.jpg", dark: "b:ember-dark.jpg" },
		{ name: "Orchid", light: "b:orchid.jpg", dark: "b:orchid-dark.jpg" },
		{ name: "Meadow", light: "b:meadow.jpg", dark: "b:meadow-dark.jpg" },
		{ name: "Slate", light: "b:slate.jpg", dark: "b:slate-dark.jpg" },
		{ name: "Desert", light: String(Qt.resolvedUrl("assets/wallpaper.jpg")).replace("file://", ""), dark: "" }
	].map(d => Object.assign(d, { category: "WacOS", files: [], builtin: true }))
	readonly property var builtinDaySets: ["Ridgeline", "Dunes", "Fjord"].map(n => ({
		name: n, category: "WacOS", builtin: true, files: [],
		refs: ["dawn", "noon", "afternoon", "night"].map(m => "b:" + n.toLowerCase() + "-" + m + ".jpg") }))

	// ---------- the download lists (read when Settings > Wallpaper first opens) ----------
	property bool loaded: false
	property var stills: []      // { name, category, light, dark, files: [row, ...] }
	property var daySets: []     // { name, category, refs: [4], files: [row x 4] }
	property var clips: []       // { name, time, category, source, url, file, url2k, file2k }
	property var credits: []     // rows, for the Credits page
	readonly property var clipCategories: ["Landscapes", "Cities", "Space", "Underwater"]
	readonly property var dayThemes: ({
		"Cities": ["Hong Kong", "Rio de Janeiro", "Dubai", "New York", "Tokyo", "Singapore", "London", "Chicago", "Amsterdam", "San Francisco", "Toronto", "Shanghai Pudong", "Bruges", "Salzburg", "Dubrovnik", "Valletta", "Hoi An", "Jaipur", "New York Manhattan", "Singapore Marina Bay", "Dubai Marina", "Matera"],
		"Landmarks": ["Golden Gate", "Eiffel Tower", "Neuschwanstein", "Mont Saint-Michel", "Cologne Cathedral", "Sydney Opera House", "Taj Mahal", "Angkor Wat", "Bagan", "London Tower Bridge", "Golden Gate Bridge", "Tokyo Tower", "Rome Colosseum", "Sydney Harbour Bridge", "Gateway of India Mumbai", "Hawa Mahal", "Golden Temple Amritsar", "Varanasi ghats"],
		"Mountains": ["Yosemite", "Matterhorn", "Mount Fuji", "Mount Rainier", "Mount Cook", "Tre Cime", "Grand Teton", "Banff", "Chamonix", "Lauterbrunnen", "Table Mountain", "Torres del Paine", "Mount Teide", "Zermatt", "Yosemite Valley", "Kilimanjaro", "Dolomites"],
		"Lakes and Waterfalls": ["Hallstatt", "Lake Wanaka", "Moraine Lake", "Lake Lucerne", "Lake Tekapo", "Lake Como", "Skogafoss", "Seljalandsfoss", "Niagara Falls", "Godafoss", "Multnomah Falls", "Mono Lake", "Lake Bled", "Lake Louise", "Annecy lake", "Lake Tahoe"],
		"Coasts and Islands": ["Santorini", "Maldives", "Bora Bora", "Cannon Beach", "Reynisfjara", "Waikiki", "Bondi Beach", "Durdle Door", "Amalfi Coast", "Ha Long Bay", "Cinque Terre"],
		"Deserts and Canyons": ["Monument Valley", "Delicate Arch", "Wadi Rum", "Sossusvlei", "Atacama", "Merzouga", "Death Valley", "Uluru", "Bryce Canyon", "Zion National Park", "Grand Canyon", "Cappadocia"],
		"Forests": ["Redwoods", "Sequoia", "Black Forest", "Smoky Mountains", "Olympic Forest", "Yellowstone"],
		"Northern Lands": ["Kirkjufell", "Lofoten", "Tromso", "Abisko", "Senja", "Jokulsarlon", "Fairbanks", "Lapland", "Hokkaido"] })
	function themeOf(place) { for (const t in dayThemes) if (dayThemes[t].indexOf(place) >= 0) return t; return "Landscapes" }

	FileView { id: photoList; path: root.builtinDir + "/photos.tsv"; preload: false; blockLoading: true }
	FileView { id: clipList; path: root.builtinDir + "/aerial.tsv"; preload: false; blockLoading: true }
	function load() {
		scan()
		if (loaded) return
		const stillBy = {}, setBy = {}, stillList = [], setList = [], rows = []
		const moments = ["dawn", "noon", "afternoon", "night"]
		for (const line of photoList.text().split("\n")) {
			const f = line.split("\t")
			if (f.length < 10) continue
			const row = { file: f[0], title: f[1], group: f[2], set: f[3], moment: f[4], by: f[5], page: f[6], licence: f[7], url: f[8], bytes: Number(f[9]) || 0, crop: f[10] || "", thumb: f[11] || "", alt: f[12] || "" }
			rows.push(row)
			if (row.group === "still") {
				let d = stillBy[row.title]
				if (!d) { d = stillBy[row.title] = { name: row.title, category: row.set || "Featured", light: "", dark: "", files: [] }; stillList.push(d) }
				if (row.file.endsWith("-dark.jpg")) d.dark = "p:" + row.file; else { d.light = "p:" + row.file; d.files.unshift(row); continue }
				d.files.push(row)
			} else if (row.group === "day" && moments.indexOf(row.moment) >= 0) {
				let s = setBy[row.set]
				if (!s) { s = setBy[row.set] = { name: row.set, category: themeOf(row.set), refs: ["", "", "", ""], files: [null, null, null, null] }; setList.push(s) }
				const m = moments.indexOf(row.moment)
				s.refs[m] = "p:" + row.file; s.files[m] = row
			}
		}
		const order = Object.keys(dayThemes).concat(["Landscapes"])
		stills = stillList.filter(d => d.light !== "")
		daySets = setList.filter(s => s.files.every(r => r !== null)).sort((a, b) => order.indexOf(a.category) - order.indexOf(b.category))
		credits = rows
		const list = []
		for (const line of clipList.text().split("\n")) {
			const p = line.split("|")
			if (p.length < 6) continue
			const base = u => decodeURIComponent(u.split("?")[0].split("/").pop())
			list.push({ url: p[0], name: p[1], time: p[2], category: p[3], source: p[4], url2k: p[5], file: base(p[0]), file2k: p[5] ? base(p[5]) : "" })
		}
		clips = list
		loaded = true
	}

	// ---------- what is on the disk ----------
	property bool scanned: false
	property var have: ({ photos: {}, aerial: {}, stills: {}, previews: {}, online: [], parts: {}, aerialBytes: 0, reachable: true })
	function set(names) { const o = {}; for (const n of names) o[n] = true; return o }
	Process {
		id: scanner
		command: ["wacos-wallpaper", "scan", root.dlRoot]
		stdout: StdioCollector {
			onStreamFinished: {
				try {
					const d = JSON.parse(text)
					root.have = { photos: root.set(d.photos), aerial: root.set(d.aerial), stills: root.set(d.stills), previews: root.set(d.previews), online: d.online, parts: d.parts, aerialBytes: d.aerialBytes, reachable: d.reachable }
					root.scanned = true
				} catch (e) { console.warn("wallpapers: scan", e) }
				if (root.rescan) { root.rescan = false; scanner.running = true }
			}
		}
	}
	property bool rescan: false
	function scan() { if (scanner.running) rescan = true; else scanner.running = true }
	onDlRootChanged: if (scanned) scan()

	function hasRef(ref) { ref = String(ref || ""); return ref.startsWith("p:") ? have.photos[ref.slice(2)] === true : ref.length > 0 }
	function stillReady(d) { return hasRef(d.light) }
	function setReady(s) { return s.refs.every(r => hasRef(r)) }
	function clipReady(c) { return have.aerial[c.file] === true || (c.file2k !== "" && have.aerial[c.file2k] === true) }
	function previewOf(row) { return have.previews[row.file] === true ? Paths.url(dlRoot + "/previews/" + row.file) : "" }
	// A tile's picture: the real one once downloaded, else its small preview, else nothing (a plain plate).
	function tileOf(ref, row) {
		if (hasRef(ref)) return Paths.url(pathOf(ref))
		return row ? previewOf(row) : ""
	}
	function clipStill(c) {
		for (const f of [c.file2k, c.file]) { if (!f) continue; const j = f.replace(/\.[^.]+$/, ".jpg"); if (have.stills[j] === true) return Paths.url(dlRoot + "/aerial/" + j) }
		return ""
	}

	// ---------- downloads: three at a time, the rest wait ----------
	property var jobs: ({})     // id -> { state: "queued" | "busy" | "failed", done, total, error }
	property var queue: []      // { id, url, dest, crop, alt, cap }
	property var running: ({})  // id -> Process
	function jobOf(id) { return jobs[id] || null }
	// none, ready, queued, busy, paused, failed; and how far along (0..99)
	function fileState(id, ready) {
		const j = jobs[id]
		if (j) return j.state
		if (ready) return "ready"
		return have.parts[id] !== undefined ? "paused" : "none"
	}
	function percent(id, bytes) {
		const j = jobs[id]
		const done = j && j.done > 0 ? j.done : (have.parts[id] || 0), total = j && j.total > 0 ? j.total : bytes
		return total > 0 ? Math.max(0, Math.min(99, Math.floor(done * 100 / total))) : 0
	}
	// The state of several files shown as one tile (a picture and its night version, a day set's four).
	function groupState(rows) {
		const s = rows.map(r => fileState(r.file, have.photos[r.file] === true))
		if (s.every(x => x === "ready")) return "ready"
		for (const want of ["busy", "queued", "failed", "paused"]) if (s.indexOf(want) >= 0) return want
		return "none"
	}
	function groupPercent(rows) { let n = 0; for (const r of rows) n += have.photos[r.file] === true ? 100 : percent(r.file, r.bytes); return Math.min(99, Math.floor(n / Math.max(1, rows.length))) }

	function setJob(id, j) { const o = Object.assign({}, jobs); if (j) o[id] = j; else delete o[id]; jobs = o }
	function fetchRows(rows) {
		for (const r of rows) {
			if (have.photos[r.file] === true || jobs[r.file] && jobs[r.file].state !== "failed") continue
			queue.push({ id: r.file, url: r.url, dest: dlRoot + "/photos/" + r.file, crop: r.crop, alt: r.alt, cap: 0 })
			setJob(r.file, { state: "queued", done: 0, total: r.bytes, error: "" })
		}
		pump()
	}
	function fetchClip(c) {
		const small = lighterClips && c.file2k !== ""
		const id = small ? c.file2k : c.file
		if (have.aerial[id] === true || jobs[id] && jobs[id].state !== "failed") return
		queue.push({ id: id, url: small ? c.url2k : c.url, dest: dlRoot + "/aerial/" + id, crop: "", alt: "", cap: Number(Prefs.opt("wallpaper-aerial-cap", 5)) * 1073741824 })
		setJob(id, { state: "queued", done: 0, total: 0, error: "" })
		pump()
	}
	function clipState(c) {
		for (const f of [c.file2k, c.file]) if (f && jobs[f]) return jobs[f].state
		if (clipReady(c)) return "ready"
		return (c.file2k && have.parts[c.file2k] !== undefined) || have.parts[c.file] !== undefined ? "paused" : "none"
	}
	function clipPercent(c) { for (const f of [c.file2k, c.file]) if (f && (jobs[f] || have.parts[f] !== undefined)) return percent(f, 0); return 0 }
	function clipError(c) { for (const f of [c.file2k, c.file]) if (f && jobs[f] && jobs[f].error) return jobs[f].error; return "" }
	// Stops; what arrived stays for a later resume.
	function cancel(ids) {
		queue = queue.filter(q => ids.indexOf(q.id) < 0)
		for (const id of ids) {
			if (running[id]) running[id].running = false
			else if (jobs[id]) setJob(id, null)
		}
	}
	function cancelClip(c) { cancel([c.file, c.file2k].filter(f => f)) }
	readonly property int busyCount: Object.keys(running).length
	function pump() {
		while (busyCount < 3 && queue.length > 0) {
			const q = queue.shift()
			const cmd = ["wacos-wallpaper", "get", q.url, q.dest]
			if (q.crop) cmd.push("--crop", q.crop)
			if (q.alt) cmd.push("--alt", q.alt)
			if (q.cap > 0) cmd.push("--cap", String(q.cap))
			const p = fetcher.createObject(root, { job: q.id, command: cmd })
			const r = Object.assign({}, running); r[q.id] = p; running = r
			setJob(q.id, { state: "busy", done: 0, total: jobs[q.id] ? jobs[q.id].total : 0, error: "" })
			p.running = true
		}
	}
	Component {
		id: fetcher
		Process {
			id: one
			property string job
			property string error: ""
			stdout: SplitParser {
				onRead: line => {
					const w = line.split(" ")
					if (w[0] === "P" && root.jobs[one.job]) root.setJob(one.job, { state: "busy", done: Number(w[1]), total: Number(w[2]), error: "" })
					else if (w[0] === "E") one.error = line.slice(2)
				}
			}
			onExited: code => {
				const r = Object.assign({}, root.running); delete r[one.job]; root.running = r
				root.setJob(one.job, code !== 0 && one.error !== "" ? { state: "failed", done: 0, total: 0, error: one.error } : null)
				root.scan(); root.pump()
				one.destroy()
			}
		}
	}
	function removeRows(rows) {
		cancel(rows.map(r => r.file))
		const files = []
		for (const r of rows) files.push(dlRoot + "/photos/" + r.file, dlRoot + "/photos/" + r.file + ".part")
		Shell.run(["rm", "-f", "--"].concat(files)); later.restart()
	}
	function removeClip(c) {
		cancelClip(c)
		const files = []
		for (const f of [c.file, c.file2k]) if (f) files.push(dlRoot + "/aerial/" + f, dlRoot + "/aerial/" + f + ".part", dlRoot + "/aerial/" + f.replace(/\.[^.]+$/, ".jpg"))
		Shell.run(["rm", "-f", "--"].concat(files)); later.restart()
	}
	function removeOnline(o) { Shell.run(["rm", "-f", "--", dlRoot + "/online/" + o.file, dlRoot + "/online/" + o.file.replace(/\.[^.]+$/, ".txt")]); later.restart() }
	Timer { id: later; interval: 400; onTriggered: root.scan() }

	// Small previews of pictures not downloaded yet: one at a time, only for tiles that came into view.
	readonly property bool previewsWanted: Prefs.opt("wallpaper-previews", true) !== false
	property var asked: ({})
	function wantPreview(row) {
		if (!previewsWanted || !row || !row.thumb || asked[row.file] || have.previews[row.file] === true) return
		asked[row.file] = true
		previewQueue.push(row.file + "\t" + row.thumb + "\n")
		if (!previewer.running) previewer.running = true
		else flushPreviews()
	}
	property var previewQueue: []
	function flushPreviews() { if (!previewer.running || !previewQueue.length) return; previewer.write(previewQueue.join("")); previewQueue = [] }
	Process {
		id: previewer
		command: ["wacos-wallpaper", "previews", root.dlRoot + "/previews"]
		stdinEnabled: true
		onStarted: root.flushPreviews()
		stdout: SplitParser {
			onRead: line => {
				if (!line.startsWith("D ")) return
				root.arrived.push(line.slice(2)); if (!gather.running) gather.start()
			}
		}
	}
	property var arrived: []
	Timer { id: gather; interval: 300; onTriggered: { const h = Object.assign({}, root.have); const p = Object.assign({}, h.previews); for (const n of root.arrived) p[n] = true; root.arrived = []; h.previews = p; root.have = h } }

	// ---------- changing by itself ----------
	readonly property var intervals: [[5, "5 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "Hour"], [1440, "Day"], [0, "Sign-in and wake"]]
	readonly property bool autoOn: Prefs.opt("wallpaper-auto", false) === true
	readonly property int autoEvery: Number(Prefs.opt("wallpaper-auto-every", 60))
	property var folderFiles: []
	property real lastTick: Date.now()
	property bool woke: true   // a new sign-in counts as waking
	function stamp() { Prefs.setOpt("wallpaper-auto-last", Date.now()) }
	Process {
		id: folderLister
		command: ["wacos-wallpaper", "folder", String(Prefs.opt("wallpaper-auto-folder", ""))]
		stdout: StdioCollector { onStreamFinished: { root.folderFiles = text.split("\n").filter(l => /\.(jpe?g|png|bmp|webp)$/i.test(l)); if (root.pendingNext) { if (root.folderFiles.length > 0) root.next(); root.pendingNext = false } } }
	}
	property bool pendingNext: false
	// Everything the next picture may be, as choice lines, in a stable order. Only pictures that are here.
	function pool() {
		const source = Prefs.opt("wallpaper-auto-source", "all")
		if (source === "folder") return folderFiles.map(f => "file|" + f.split("/").pop().replace(/\.[^.]+$/, "") + "|" + f)
		const out = []
		if (source !== "photos") for (const d of builtinStills) out.push("still|" + d.name + "|" + d.light + "|" + d.dark)
		if (source !== "builtin") {
			const names = Object.keys(have.photos).filter(n => n.startsWith("still-") && !n.endsWith("-dark.jpg")).sort()
			for (const n of names) {
				const dark = n.replace(/\.jpg$/, "-dark.jpg")
				let title = n.replace(/\.[^.]+$/, "")
				if (loaded) { const d = stills.find(s => s.light === "p:" + n); if (d) title = d.name }
				out.push("still|" + title + "|p:" + n + "|" + (have.photos[dark] === true ? "p:" + dark : ""))
			}
		}
		if (source === "all") for (const o of have.online) out.push("online|" + o.title + "|" + o.file)
		return out
	}
	function next(back) {
		if (Prefs.opt("wallpaper-auto-source", "all") === "folder" && folderFiles.length === 0 && !pendingNext) { pendingNext = true; folderLister.running = true; return false }
		const list = pool()
		const at = list.findIndex(k => k.split("|")[2] === parts[2] && k.split("|")[0] === kind)
		if (list.length === 0 || (list.length === 1 && at === 0)) return false
		let pick
		if (Prefs.opt("wallpaper-auto-order", "random") === "order" || back) pick = (at + (back ? list.length - 1 : 1)) % list.length
		else { pick = Math.floor(Math.random() * (list.length - (at >= 0 ? 1 : 0))); if (at >= 0 && pick >= at) pick++ }
		use(list[pick], true)
		return true
	}
	function autoTick() {
		const gap = Date.now() - lastTick
		lastTick = Date.now()
		if (gap > 5 * 60000) woke = true   // the clock jumped: the computer slept
		if (!autoOn || mode === "time" || fullscreenApp || Shell.locked) return
		if (autoEvery === 0) { if (!woke) return }
		else {
			const last = Number(Prefs.opt("wallpaper-auto-last", 0))
			if (!(last > 0) || last > Date.now()) { stamp(); return }
			if (Date.now() - last < autoEvery * 60000) return
		}
		woke = false
		if (!scanned) { scan(); return }   // the next minute finds the list
		if (!next()) stamp()
	}
	Component.onCompleted: if (autoOn) { scan(); if (Prefs.opt("wallpaper-auto-source", "all") === "folder") folderLister.running = true }
}
