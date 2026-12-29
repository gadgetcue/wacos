pragma Singleton
import "lib/Paths.js" as Paths
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import "lib/Lyrics.js" as Lrc

// Everything the Dynamic Island knows: what is playing, pop-ups, live activities, alerts, timers,
// clipboard and shelf. The window (Island.qml) only draws this. Option names are MacDock's.
Singleton {
	id: root

	// ---------- options ----------
	function on(key, d) { const v = Prefs.opt(key, d === undefined ? true : d); return v === true || v === "true" }
	function num(key, d) { const v = Number(Prefs.opt(key, d)); return isNaN(v) ? d : v }
	function str(key, d) { const v = Prefs.opt(key, d); return v === undefined || v === null ? d : String(v) }
	readonly property bool net: on("island-net", false)
	readonly property real scale: Math.max(0.8, Math.min(1.5, num("island-size", 100) / 100))
	readonly property string glass: str("island-glass", "frosted")       // liquid, frosted, off
	readonly property bool classic: str("island-layout", "macdock") === "classic"
	readonly property real tile: ({ small: 0.86, medium: 1, large: 1.14 })[str("island-tile-size", "medium")] || 1

	// ---------- what is showing ----------
	property bool open: false                 // the expanded sheet
	property string tab: "alerts"
	property string view: ""                  // "", "siri", "dictation", "edit"
	property var pop: null                    // the pop-up on show: { kind, icon, title, sub, level, tint, fx }
	property var toast: null                  // a notification shown for a moment
	property bool hovering: false
	property bool startup: true               // the first seconds after sign-in show no pop-ups
	Timer { interval: 4000; running: true; onTriggered: root.startup = false }

	// MacDock's way (the default): resting the pointer on the Island opens it, and it closes when the pointer
	// leaves. The other choice opens by click: a Live Activity alone, or Search on the empty Island.
	readonly property bool mac: str("island-behaviour", "macdock") === "macos"
	property bool hoverOpen: false            // opened by the pointer: clicks beside it go to what is under them
	property bool entered: false              // the pointer has been on the opened Island
	property bool shut: false                 // closed under the pointer: stays shut until it leaves
	function hoverIn() {
		if (mac || shut || open || view !== "" || live !== "") return
		hoverOpen = true
		show(shelf.length > 0 && tabs.indexOf("files") >= 0 ? "files" : "")    // held files show first
		entered = true
	}
	onHoveringChanged: if (!hovering) shut = false; else if (open) entered = true
	onOpenChanged: {
		if (!open) { hoverOpen = false; entered = false }
		else if (str("island-places", "") !== "") wifiAsk.running = true
	}
	// 0.3 s after the pointer leaves (4 s if it never came: opened from the menu bar or a shortcut). Typing keeps it.
	Timer {
		interval: root.entered ? 300 : 4000
		running: !root.mac && root.open && !root.hovering && root.view === "" && root.tab !== "note"
		onTriggered: root.open = false
	}
	property string live: ""                  // the Live Activity opened by itself: its id, or "media"
	readonly property bool mediaLive: player !== null && on("island-media") && playing
	// Activities side by side: the first is in the Island, the next one in its own bubble beside it.
	readonly property string beside: !mac ? "" : headline === null ? "" : mediaLive ? "media" : activities.length > 1 ? activities[1].id : ""
	onActivitiesChanged: if (live !== "" && live !== "media" && !activities.some(a => a.id === live)) live = ""
	function pull() { if (!on("island-search")) { toggle(); return } live = ""; show("alerts"); query = ""; view = "search" }
	function tap() {
		if (!mac) toggle()
		else if (view !== "" || open) toggle()
		else if (live !== "") live = ""
		else if (headline !== null) live = headline.id
		else if (mediaLive) live = "media"
		else pull()
	}
	// How far the closed or opened Island reaches to each side of the middle, for the menu bar to keep clear of.
	property real reachLeft: 0
	property real reachRight: 0
	property string screenName: ""
	function toggle() { live = ""; if (view !== "") { view = ""; return } if (open && hovering) shut = true; open = !open; if (open) { pop = null; toast = null; openTab() } }
	function close() { if (hovering) shut = true; open = false; view = ""; live = ""; }
	function openTab(t) {
		if (t) tab = t
		else if (on("island-open-alerts", true)) tab = str("island-tab-default", "alerts")
		if (tabs.indexOf(tab) < 0) tab = tabs[0]
	}
	function show(t) { live = ""; view = ""; openTab(t); open = true; pop = null; toast = null }
	Connections { target: Shell; function onPanelChanged() { if (Shell.panel !== "" && root.view === "") root.open = false }
		function onLockedChanged() { if (Shell.locked) root.close() } }

	// ---------- tabs ----------
	readonly property var tabNames: ({ alerts: "Alerts", clipboard: "Clipboard", timer: "Focus", files: "Files", apps: "Apps", nowplaying: "Playing", weather: "Weather",
		calendar: "Calendar", stopwatch: "Timers", activity: "Activity", battery: "Battery", note: "Note", controls: "Controls", worldclock: "Clock" })
	readonly property var tabIcons: ({ alerts: "bell", clipboard: "clip", timer: "focus", files: "tray", apps: "apps", nowplaying: "music", weather: "cloud",
		calendar: "cal", stopwatch: "stopwatch", activity: "pulse", battery: "batt", note: "pen", controls: "cc", worldclock: "clock" })
	readonly property var tabDefault: ["alerts", "nowplaying", "timer", "stopwatch", "clipboard", "files", "apps", "weather", "calendar", "activity", "battery", "note", "controls", "worldclock"]
	// "island-tabs": keys in order, a leading "-" hides one.
	readonly property var tabs: {
		const saved = str("island-tabs", "").split(",").map(s => s.trim()).filter(s => s !== "")
		const out = [], seen = {}
		for (const s of saved) { const k = s.replace(/^-/, ""); if (tabNames[k] && !seen[k]) { seen[k] = true; if (s[0] !== "-") out.push(k) } }
		for (const k of tabDefault) if (!seen[k]) out.push(k)
		const ok = out.filter(k => (k !== "files" || on("island-shelf")) && (k !== "clipboard" || on("island-clipboard", false)) && (k !== "apps" || on("island-pinned")))
		return ok.length > 0 ? ok : ["alerts"]
	}
	function tabCards(t) {
		return ({ nowplaying: ["media"], weather: ["weather", "sun"], calendar: ["calendar", "month"], stopwatch: ["multitimer", "liveactivity"], activity: ["system", "network"],
			battery: ["battery", "screentime"], note: ["note", "reminders"], worldclock: ["worldclock", "yearprogress"], controls: ["controls", "tools", "grab", "prompter"] })[t] || []
	}

	// ---------- Smart Stack cards ----------
	// id, name, the switch that turns it on (and its default), and the desktop widget that draws it where there is one.
	readonly property var cardDefs: [
		{ id: "media", name: "Now Playing", key: "island-media" },
		{ id: "activities", name: "Live activities", key: "island-activities" },
		{ id: "calendar", name: "Calendar", key: "island-calendar", face: "agenda" },
		{ id: "weather", name: "Weather and clocks", key: "island-weather", face: "weather" },
		{ id: "reminders", name: "Reminders", key: "island-notes", face: "reminders" },
		{ id: "worldclock", name: "Clock", key: "island-worldclock", face: "worldclock" },
		{ id: "screenshot", name: "Screenshot", key: "island-screenshot" },
		{ id: "rings", name: "Focus and habit rings", key: "island-rings" },
		{ id: "tools", name: "Tools", key: "island-toggles" },
		{ id: "grab", name: "Screen and picture tools", key: "island-grab" },
		{ id: "battery", name: "Batteries", key: "island-battery", face: "battery" },
		{ id: "system", name: "System activity", key: "island-glance", face: "system" },
		{ id: "storage", name: "Storage", key: "island-storage-categories", face: "storage" },
		{ id: "calculator", name: "Calculator", key: "island-calc" },
		{ id: "network", name: "Connectivity", key: "island-network", face: "netdisk" },
		{ id: "month", name: "Month calendar", key: "island-month", face: "month" },
		{ id: "sun", name: "Sunrise and sunset", key: "island-sun", face: "sun" },
		{ id: "moonphase", name: "Moon phase", key: "island-moon", face: "moonphase" },
		{ id: "screentime", name: "Screen Time", key: "screentime-on", face: "screentime" },
		{ id: "aiusage", name: "AI Usage", key: "aiusage-on", face: "aiusage" },
		{ id: "note", name: "Quick Note", key: "island-notes" },
		{ id: "prompter", name: "Teleprompter", key: "island-prompter" },
		{ id: "photo", name: "Wallpaper", key: "island-photo" },
		{ id: "yearprogress", name: "Time progress", key: "island-yearprogress", face: "yearprogress" },
		{ id: "countdown", name: "Countdown", key: "island-countdown", face: "countdown" },
		{ id: "converter", name: "Unit converter", key: "island-calc" },
		{ id: "recentfiles", name: "Recent files", key: "island-recentfiles" },
		{ id: "recentplayed", name: "Recently played", key: "island-recentplayed" },
		{ id: "memories", name: "Memories", key: "island-memories" },
		{ id: "aiapps", name: "AI apps", key: "island-aiapps" },
		{ id: "liveactivity", name: "Live activity", key: "island-liveactivity" },
		{ id: "multitimer", name: "Timers and laps", key: "island-multitimer" },
		{ id: "shotstrip", name: "Recent screenshots", key: "island-shotstrip" },
		{ id: "controls", name: "Controls", key: "island-controls" },
		{ id: "siri", name: "Siri", key: "island-siri" },
		{ id: "search", name: "Search", key: "island-search" },
		{ id: "watchlist", name: "Watchlist", key: "island-stocks" },
		{ id: "translate", name: "Translate and currency", key: "island-translate" },
		{ id: "quote", name: "Daily quote", key: "island-quote" },
		{ id: "word", name: "Word of the day", key: "island-word" },
		{ id: "tips", name: "Tips", key: "island-tips" },
		{ id: "sports", name: "Sports", key: "island-sports" }
	]
	function cardDef(id) { return cardDefs.find(c => c.id === id) || null }
	readonly property var cardsOff: str("island-cards-off", "").split(",").filter(s => s !== "")
	readonly property var cardOrder: {
		const saved = str("island-card-order", "").split(",").filter(s => s !== ""), out = []
		for (const id of saved) if (cardDef(id) && out.indexOf(id) < 0) out.push(id)
		for (const c of cardDefs) if (out.indexOf(c.id) < 0) out.push(c.id)
		return out
	}
	function cardShown(id) { const d = cardDef(id); return !!d && on(d.key) && cardsOff.indexOf(id) < 0 }
	// The stack: cards that are on, with nothing to say left out (no music: no Now Playing card).
	readonly property var stack: placeFirst(cardOrder.filter(id => cardShown(id) && ((id !== "sports" && id !== "watchlist") || on(cardDef(id).key, false)) && (id !== "media" || (player !== null && !on("island-np-strip"))) && (id !== "activities" || activities.length > 0) && (id !== "recentplayed" || played.length > 0)))
	// Rows under the first stack show their own cards (Settings, Dynamic Island).
	function rowCards(row) {
		if (row === 0) return stack
		const want = str("island-row" + (row + 1), row === 1 ? "rings,tools,system" : "controls,multitimer,weather").split(",")
		return want.filter(id => cardShown(id))
	}
	function placeFirst(list) { return list.indexOf(placeCard) > 0 ? [placeCard].concat(list.filter(id => id !== placeCard)) : list }
	function setCardShown(id, shown) {
		const l = cardsOff.filter(c => c !== id); if (!shown) l.push(id)
		Prefs.setOpt("island-cards-off", l.join(","))
	}
	function moveCard(id, to) {
		const l = cardOrder.filter(c => c !== id); l.splice(Math.max(0, Math.min(l.length, to)), 0, id)
		Prefs.setOpt("island-card-order", l.join(","))
	}
	function resetCards() { Prefs.setOpt("island-card-order", ""); Prefs.setOpt("island-cards-off", undefined) }
	readonly property var tintValues: ({ blue: "#0a84ff", green: "#30d158", orange: "#ff9f0a", pink: "#ff375f", purple: "#bf5af2", teal: "#40c8e0" })
	function cardTint(id) {
		const v = str("island-tint-" + id, str("island-tint", "none"))
		return v === "wallpaper" ? String(Theme.accent) : (tintValues[v] || "")
	}

	// ---------- now playing ----------
	readonly property var player: {
		const all = Mpris.players.values
		for (const p of all) if (p.isPlaying) return p
		return all.length > 0 ? all[0] : null
	}
	readonly property bool playing: player !== null && player.isPlaying
	readonly property string trackKey: player ? (player.trackTitle || "") + "\n" + (player.trackArtist || "") + "\n" + (player.trackAlbum || "") : ""
	property real position: 0                 // seconds, refreshed while something is looking
	readonly property real length: player && player.length > 0 ? player.length : 0
	property int watchers: 0                  // views that need the position
	Timer {
		interval: 250; repeat: true
		running: root.player !== null && (root.watchers > 0 || root.lyricLines.length > 0) && root.playing
		onTriggered: { root.player.positionChanged(); root.position = root.player.position }
	}
	onPlayerChanged: position = player ? player.position : 0
	function playPause() {
		if (player && player.canTogglePlaying) { player.togglePlaying(); return }
		const app = str("island-music-app", "")
		const e = app !== "" ? (Shell.entryFor(app) || DesktopEntries.heuristicLookup(app)) : null
		if (e) e.execute()
	}
	function seekTo(sec) { if (player && player.canSeek) { player.position = sec; position = sec } }
	property var played: []                   // the last three tracks seen, newest first
	onTrackKeyChanged: {
		lyricLines = []; lyricState = ""
		if (player && (player.trackTitle || "") !== "") {
			const t = player.trackArtist ? player.trackTitle + "  ·  " + player.trackArtist : player.trackTitle
			played = [t].concat(played.filter(x => x !== t)).slice(0, 3)
		}
		if (player === null || (player.trackTitle || "") === "") return
		if (!startup && playing && on("island-pop-track") && on("island-media") && !open)
			showPop({ kind: "track", icon: "music", art: player.trackArtUrl, title: player.trackTitle, sub: player.trackArtist || player.identity || "" }, 3200)
		lyricTimer.restart()
	}

	// ---------- lyrics (lrclib.net; only with internet features on) ----------
	property var lyricLines: []               // [{ t: seconds, text }]
	property string lyricState: ""            // "", loading, none, plain, synced, error
	property var lyricCache: ({})
	readonly property bool lyricsWanted: net && (on("island-lyrics") || on("island-lyrics-pill"))
	onLyricsWantedChanged: lyricTimer.restart()
	Timer { id: lyricTimer; interval: 700; onTriggered: root.fetchLyrics() }
	readonly property int lyricIndex: {
		const l = lyricLines; if (l.length === 0 || lyricState !== "synced") return -1
		const p = position + 0.25; let lo = 0, hi = l.length - 1, at = -1
		while (lo <= hi) { const m = (lo + hi) >> 1; if (l[m].t <= p) { at = m; lo = m + 1 } else hi = m - 1 }
		return at
	}
	readonly property string lyricLine: lyricIndex >= 0 ? lyricLines[lyricIndex].text : ""
	function fetchLyrics() {
		if (!lyricsWanted || player === null || !player.trackTitle) return
		const key = trackKey, hit = lyricCache[key]
		if (hit && (hit.state !== "error" || Date.now() - hit.at < 60000)) { lyricLines = hit.lines; lyricState = hit.state; return }
		lyricState = "loading"
		const q = "track_name=" + encodeURIComponent(player.trackTitle) + "&artist_name=" + encodeURIComponent(player.trackArtist || "")
			+ (player.trackAlbum ? "&album_name=" + encodeURIComponent(player.trackAlbum) : "") + (length > 0 ? "&duration=" + Math.round(length) : "")
		const x = new XMLHttpRequest()
		x.onreadystatechange = () => {
			if (x.readyState !== XMLHttpRequest.DONE) return
			let got = { lines: [], state: x.status === 404 ? "none" : "error", at: Date.now() }
			if (x.status === 200) {
				try {
					const j = JSON.parse(x.responseText)
					if (j.syncedLyrics) got = { lines: Lrc.parse(j.syncedLyrics), state: "synced", at: Date.now() }
					else if (j.plainLyrics) got = { lines: j.plainLyrics.split("\n").map(s => ({ t: -1, text: s })), state: "plain", at: Date.now() }
					else got.state = "none"
				} catch (e) { got.state = "error" }
			}
			const c = Object.keys(lyricCache).length > 40 ? {} : lyricCache
			c[key] = got; lyricCache = c
			if (key === root.trackKey) { lyricLines = got.lines; lyricState = got.state }
		}
		x.open("GET", "https://lrclib.net/api/get?" + q)
		x.setRequestHeader("User-Agent", "WacOS Island")
		x.send()
	}

	// ---------- Focus modes: what each one still lets through ----------
	readonly property var focusKinds: ({ audio: "system", volume: "system", brightness: "system", mic: "system", lock: "system", layout: "system", wifi: "system", vpn: "system", airplane: "system", load: "system",
		usb: "device", drive: "device", bt: "device", power: "power", copy: "copy", shot: "activity", rec: "activity", download: "activity", track: "activity", timer: "reminder", water: "reminder", stand: "reminder" })
	function allows(kind) {
		const mode = str("island-focus-mode", "off")
		if (mode === "off") return true
		const usual = mode === "work" ? ["reminder", "activity", "system", "power"] : mode === "sleep" ? ["reminder"] : ["notif", "reminder", "activity", "system", "device", "power", "copy"]
		return on("island-focus-" + mode + "-" + kind, usual.indexOf(kind) >= 0)
	}

	// ---------- a card for each place: "Office=calendar, Home=media" puts that card in front on that Wi-Fi ----------
	property string wifiName: ""
	readonly property string placeCard: {
		for (const rule of str("island-places", "").split(",")) {
			const at = rule.indexOf("=")
			if (at > 0 && wifiName !== "" && rule.slice(0, at).trim().toLowerCase() === wifiName.toLowerCase()) return rule.slice(at + 1).trim().toLowerCase()
		}
		return ""
	}
	Process {
		id: wifiAsk
		command: ["nmcli", "-t", "-f", "active,ssid", "dev", "wifi"]
		stdout: StdioCollector { onStreamFinished: { const l = text.split("\n").find(s => s.indexOf("yes:") === 0); root.wifiName = l ? l.slice(4) : "" } }
	}

	// ---------- pop-ups ----------
	Timer { id: popTimer; onTriggered: root.pop = null }
	function holdPop(hold) { if (hold) popTimer.stop(); else if (pop) popTimer.restart() }
	function showPop(p, ms) {
		if (startup || Shell.locked || !Prefs.showIsland) return
		if (open && p.kind !== "volume" && p.kind !== "brightness") return
		if (!allows(focusKinds[p.kind] || "system")) return
		pop = p; toast = null
		popTimer.interval = ms || 1800; popTimer.restart()
		if (on("island-sounds", false) && p.sound !== false) sound("pop")
	}
	function sound(name) { Quickshell.execDetached(["pw-play", "--volume", "0.6", Qt.resolvedUrl("assets/sounds/" + name + ".wav").toString().replace("file://", "")]) }

	// volume, mute, microphone, output device
	PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var source: Pipewire.defaultAudioSource
	readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
	readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
	readonly property bool micMuted: source && source.audio ? source.audio.muted : false
	property bool ownVolume: false            // the change came from the Island's own slider
	function setVolume(v) { if (sink && sink.audio) { ownVolume = true; sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); ownVolume = false } }
	function volumePop() { if (on("island-volume") && !ownVolume) showPop({ kind: "volume", icon: muted || volume < 0.005 ? "mute" : "vol", title: "Volume", level: muted ? 0 : volume, sound: false }, 1600) }
	onVolumeChanged: volumePop()
	onMutedChanged: volumePop()
	onMicMutedChanged: {
		meetingCheck()   // the meeting's button and line say which way it is
		if (on("island-pop-micmute")) showPop({ kind: "mic", icon: micMuted ? "micoff" : "mic", title: micMuted ? "Microphone Muted" : "Microphone On", tint: micMuted ? "#ff453a" : "#30d158" })
	}
	property string sinkName: ""
	onSinkChanged: {
		const n = sink ? (sink.description || sink.nickname || sink.name || "") : ""
		if (sinkName !== "" && n !== "" && n !== sinkName && on("island-devpop-audio")) showPop({ kind: "audio", icon: "headphones", title: n, sub: "Sound output" }, 2400)
		sinkName = n
	}

	// brightness: read from the backlight; the Island's own slider writes it
	property real brightness: -1
	function setBrightness(v) { brightness = Math.max(0.02, Math.min(1, v)); Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(brightness * 100) + "%"]) }

	// Do Not Disturb
	Connections { target: Shell; function onDoNotDisturbChanged() { if (root.on("island-dndpop")) root.showPop({ kind: "dnd", icon: "moon", title: "Do Not Disturb", sub: Shell.doNotDisturb ? "On" : "Off", tint: "#7d7aff" }) } }

	// power
	readonly property var battery: UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? UPower.displayDevice : null
	readonly property real batteryLevel: battery ? battery.percentage : 0
	readonly property bool charging: battery !== null && !UPower.onBattery
	property bool lowShown: false
	property bool veryLowShown: false
	property bool fullShown: false
	onChargingChanged: {
		if (battery === null) return
		lowShown = false; veryLowShown = false
		if (on("island-power")) showPop({ kind: "power", icon: "bolt", title: charging ? "Charging" : "On Battery", sub: Math.round(batteryLevel * 100) + "%", tint: charging ? "#30d158" : "#ffffff", level: batteryLevel, fx: charging ? str("island-charge-fx", "particles") : "off" }, 3000)
		if (!charging) { fullShown = false; endActivity("charging") }
	}
	onBatteryLevelChanged: {
		if (battery === null) return
		const p = Math.round(batteryLevel * 100)
		if (charging) {
			if (p >= 100 && !fullShown && on("island-pop-full")) { fullShown = true; showPop({ kind: "power", icon: "batt", title: "Fully Charged", sub: "100%", tint: "#30d158", level: 1 }, 3000) }
			return
		}
		if (p <= 10 && !veryLowShown && on("island-battery-10")) { veryLowShown = true; showPop({ kind: "power", icon: "batt", title: "Low Battery", sub: p + "%", tint: "#ff453a", level: batteryLevel }, 4000) }
		else if (p <= 20 && !lowShown && on("island-lowbattery")) { lowShown = true; showPop({ kind: "power", icon: "batt", title: "Low Battery", sub: p + "%", tint: "#ff9f0a", level: batteryLevel }, 4000) }
	}

	// ---------- what the watcher reports (usr/libexec/wacos-islandd) ----------
	property var uses: []                     // [{ kind: mic|camera|screen, app }]
	property var clips: []                    // newest first: { text, pinned }
	property var shots: []                    // recent screenshot paths
	property bool recording: false
	property bool capsLock: false
	property var netState: ({})
	Process {
		id: watcher
		command: ["/usr/libexec/wacos-islandd"]
		running: Prefs.showIsland
		stdout: SplitParser { onRead: line => { try { root.event(JSON.parse(line)) } catch (e) { console.warn("islandd:", line) } } }
		onExited: watcherRestart.start()
	}
	Timer { id: watcherRestart; interval: 3000; onTriggered: if (Prefs.showIsland) watcher.running = true }
	function event(e) {
		switch (e.e) {
		case "brightness":
			if (brightness >= 0 && Math.abs(e.v - brightness) > 0.004 && on("island-brightness")) showPop({ kind: "brightness", icon: "sun", title: "Brightness", level: e.v, sound: false }, 1600)
			brightness = e.v; break
		case "lockstate": capsLock = e.caps; break
		case "lock":
			if (e.k === "caps") capsLock = e.on
			if (on("island-locks")) showPop({ kind: "lock", icon: e.on ? "capson" : "capsoff", title: (e.k === "caps" ? "Caps Lock" : "Num Lock"), sub: e.on ? "On" : "Off", tint: e.on ? "#30d158" : "#ffffff" })
			break
		case "net":
			if (e.k === "wifi") wifiName = e.on ? (e.name || "") : ""
			if (e.k === "wifi" && on("island-pop-wifi")) showPop({ kind: "wifi", icon: e.on ? "wifi" : "wifioff", title: e.on ? (e.name || "Wi-Fi") : "Wi-Fi", sub: e.on ? "Connected" : "Disconnected", tint: e.on ? "#0a84ff" : "#ffffff" }, 2400)
			if (e.k === "vpn" && on("island-pop-vpn")) showPop({ kind: "vpn", icon: "shield", title: e.name || "VPN", sub: e.on ? "Connected" : "Disconnected", tint: e.on ? "#30d158" : "#ffffff" }, 2400)
			if (e.k === "airplane" && on("island-pop-airplane")) showPop({ kind: "airplane", icon: "airplane", title: "Airplane Mode", sub: e.on ? "On" : "Off", tint: e.on ? "#ff9f0a" : "#ffffff" }, 2400)
			break
		case "usb": if (on("island-pop-usb")) showPop({ kind: "usb", icon: "usb", title: e.name || "USB device", sub: e.on ? "Connected" : "Removed" }, 2400); break
		case "drive": if (on("island-pop-drive")) showPop({ kind: "drive", icon: "disk", title: e.name || "External storage", sub: e.on ? "Connected" : "Removed" }, 2600); break
		case "bt": if (on("island-devpop-bt")) showPop({ kind: "bt", icon: "bt", title: e.name || "Bluetooth device", sub: e.on ? (e.battery >= 0 ? "Connected, " + e.battery + "%" : "Connected") : "Disconnected", tint: "#0a84ff" }, 2600); break
		case "btlow": if (on("island-devpop-battery")) showPop({ kind: "bt", icon: "batt", title: e.name || "Bluetooth device", sub: "Battery " + e.battery + "%", tint: "#ff9f0a" }, 3000); break
		case "layout": if (on("island-pop-layout")) showPop({ kind: "layout", icon: "keyboard", title: e.name, sub: "Keyboard layout" }); break
		case "clip":
			if (on("island-clipboard", false) && !on("island-clipboard-paused", false) && e.text) addClip(e.text)
			if (on("island-copypop") && !ownCopy) showPop({ kind: "copy", icon: "clip", title: "Copied", sub: (e.text || e.kind || "").replace(/\s+/g, " ").slice(0, 60) })
			ownCopy = false; break
		case "shot":
			shots = [e.path].concat(shots.filter(p => p !== e.path)).slice(0, 12)
			if (e.fresh && on("island-pop-screenshot")) showPop({ kind: "shot", icon: "image", art: Paths.url(e.path), title: "Screenshot Saved", sub: e.path.split("/").pop() }, 3000)
			break
		case "rec":
			recording = e.on
			if (on("island-pop-recording")) showPop({ kind: "rec", icon: "record", title: e.on ? "Recording Started" : "Recording Saved", tint: "#ff453a" }, 2400)
			if (e.on && on("island-capture")) setActivity({ id: "recording", icon: "record", tint: "#ff453a", title: "Screen Recording", clock: Date.now(), actions: [{ label: "Stop", run: ["wacos-capture", "stop"] }] })
			else endActivity("recording")
			break
		case "privacy": uses = e.uses; meetingCheck(); break
		case "download":
			if (!on("island-downloads")) break
			if (e.end) { endActivity("dl-" + e.id); if (e.ok) showPop({ kind: "download", icon: "down", title: "Download Finished", sub: e.name }, 2800) }
			else setActivity({ id: "dl-" + e.id, icon: "down", tint: "#0a84ff", title: e.name, sub: human(e.done) + (e.rate > 0 ? ", " + human(e.rate) + "/s" : ""), progress: e.total > 0 ? e.done / e.total : -1 })
			break
		case "copy":
			if (!on("island-copyprogress")) break
			if (e.end) { endActivity("cp-" + e.id); break }
			setActivity({ id: "cp-" + e.id, icon: "copy", tint: "#0a84ff", title: "Copying " + e.name, sub: human(e.done) + " of " + human(e.total), progress: e.total > 0 ? e.done / e.total : -1 })
			break
		case "load": if (on("island-load-alert")) showPop({ kind: "load", icon: "cpu", title: "High Processor Load", sub: e.app ? e.app + " is busy" : e.v + "%", tint: "#ff9f0a" }, 3200); break
		}
	}
	function human(b) { const u = ["B", "KB", "MB", "GB"]; let i = 0; while (b >= 1000 && i < 3) { b /= 1000; i++ } return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i] }

	// ---------- live activities ----------
	// { id, icon, tint, title, sub, progress (0..1, or -1 for unknown), clock (ms it began), until (ms it ends), actions: [{ label, run | act }] }
	property var activities: []
	function setActivity(a) {
		if (!on("island-activities")) return
		const l = activities.filter(x => x.id !== a.id)
		const at = activities.findIndex(x => x.id === a.id)
		if (at >= 0) l.splice(at, 0, a); else l.unshift(a)
		activities = l
	}
	function endActivity(id) { if (activities.some(a => a.id === id)) activities = activities.filter(a => a.id !== id) }
	function activityAct(a, action) {
		if (action.run) Quickshell.execDetached(action.run)
		else if (action.act === "timer-toggle") Shell.timerToggle()
		else if (action.act === "timer-stop") Shell.timerReset()
		else if (action.act === "mic") { if (source && source.audio) source.audio.muted = !source.audio.muted }
		else if (action.act === "end") endActivity(a.id)
		else if (action.act === "bt-yes" || action.act === "bt-no") Extra.btAnswer(action.act === "bt-yes")
		else if (action.act === "pomo-toggle") pomoToggle()
	}
	// The timer shared with the desktop widget and Control Centre is a live activity while it runs.
	readonly property bool timerLive: Shell.timerRunning && on("island-timer")
	readonly property int timerSecs: Shell.timerSecs
	onTimerLiveChanged: if (!timerLive) { endActivity("timer"); if (Shell.timerSecs === 0) timeUp("Timer") }
	onTimerSecsChanged: if (timerLive) setActivity({ id: "timer", icon: "timer", tint: "#ff9f0a", title: "Timer", value: Shell.timerText, actions: [{ label: "Pause", act: "timer-toggle" }, { label: "Cancel", act: "timer-stop" }] })
	function timeUp(what) {
		showPop({ kind: "timer", icon: "timer", title: what, sub: "Time is up", tint: "#ff9f0a", sound: false }, 5000)
		if (on("island-mac-sounds")) sound("chime")
	}
	// A meeting: the microphone is held by a calling app.
	function meetingCheck() {
		const mic = uses.find(u => u.kind === "mic" && /zoom|teams|meet|discord|slack|skype|webex|jitsi|signal|telegram|whatsapp|firefox|chrom|web/i.test(u.app || ""))
		if (mic && on("island-meeting")) setActivity({ id: "meeting", icon: "mic", tint: "#30d158", title: mic.app, sub: micMuted ? "Microphone muted" : "Microphone on", clock: meetingStart || (meetingStart = Date.now()), actions: [{ label: micMuted ? "Unmute" : "Mute", act: "mic" }] })
		else { meetingStart = 0; endActivity("meeting") }
	}
	property real meetingStart: 0
	// The manual live activity (a title and a count the person sets).
	function manualActivity(title, minutes) {
		if (title === "") { endActivity("manual"); return }
		setActivity({ id: "manual", icon: "flag", tint: "#bf5af2", title: title, until: minutes > 0 ? Date.now() + minutes * 60000 : 0, clock: Date.now(), actions: [{ label: "End", act: "end" }] })
	}
	// What the closed pill shows: the most pressing activity, else the music.
	readonly property var headline: activities.length > 0 ? activities[0] : null

	// ---------- alerts ----------
	property var seen: ({})
	property var times: ({})                   // notification id -> when it arrived
	function timeOf(n) { const t = n ? times[n.id] : undefined; return t ? Qt.formatTime(t, Qt.locale().timeFormat(Locale.ShortFormat)) : "" }
	property var snoozed: ({})                 // app name -> time the snooze ends
	readonly property var notes: Shell.notifications.slice().reverse()
	// Groups: [{ app, icon, items: [notification] }]
	readonly property var noteGroups: {
		if (!on("island-notifs-group")) return notes.map(n => ({ app: n.appName, items: [n] }))
		const out = [], by = {}
		for (const n of notes) { const k = n.appName || "?"; if (!by[k]) { by[k] = { app: k, items: [] }; out.push(by[k]) } by[k].items.push(n) }
		return out
	}
	Connections {
		target: Shell
		function onNotificationsChanged() {
			const now = {}; let fresh = null
			const times = Object.assign({}, root.times)
			for (const n of Shell.notifications) { now[n.id] = true; if (!root.seen[n.id]) { fresh = n; times[n.id] = new Date() } }
			root.times = times
			root.seen = now
			if (fresh === null || root.startup || Shell.doNotDisturb || !root.allows("notif") || !root.on("island-notifs") || root.str("notif-style", "island") === "banner") return
			if ((root.snoozed[fresh.appName] || 0) > Date.now()) return
			// The same choices that keep a banner away: notifications off, this app off, or a game in full screen.
			if (Prefs.opt("notif-on", true) === false || ((Prefs.opt("notif-apps", {}) || {})[fresh.appName] || {}).show === false) return
			if (Prefs.opt("game-quiet", true) !== false && !!Shell.activeWindow && Shell.activeWindow.fullscreen) return
			if (root.open) return
			root.pop = null; root.toast = fresh
			toastTimer.interval = Math.max(2500, 1000 * root.num("notif-time", 5.5)); toastTimer.restart()
		}
	}
	Timer { id: toastTimer; onTriggered: root.toast = null }
	function holdToast(hold) { if (hold) toastTimer.stop(); else if (toast) toastTimer.restart() }
	function snooze(app, ms) { const s = Object.assign({}, snoozed); s[app] = Date.now() + (ms || 3600000); snoozed = s; for (const n of Shell.notifications.slice()) if (n.appName === app) n.dismiss() }
	function openNote(n) {
		const act = n.actions.find(a => a.identifier === "default")
		if (act) act.invoke()
		else { const e = Shell.entryFor(n.desktopEntry) || Shell.entryFor(n.appName); if (e) e.execute() }
		n.dismiss()
	}
	function muteToday(app) { const d = new Date(); d.setHours(24, 0, 0, 0); snooze(app, d.getTime() - Date.now()) }
	function initials(name) {
		const w = String(name || "").replace(/[^\p{L}\p{N} ]/gu, "").trim().split(/\s+/).filter(s => s !== "")
		return w.length === 0 ? "" : (w[0][0] + (w.length > 1 ? w[w.length - 1][0] : "")).toUpperCase()
	}

	// ---------- clipboard and shelf ----------
	property bool ownCopy: false
	property var pins: { try { return JSON.parse(str("island-clip-pins", "[]")) } catch (e) { return [] } }
	function addClip(text) {
		const t = String(text); if (t.trim() === "") return
		clips = [{ text: t }].concat(clips.filter(c => c.text !== t)).slice(0, 30)
	}
	function copy(text) { ownCopy = true; Quickshell.execDetached(["wl-copy", "--", text]) }
	function pinClip(text, pin) { const l = pins.filter(p => p !== text); if (pin) l.unshift(text); Prefs.setOpt("island-clip-pins", JSON.stringify(l.slice(0, 20))) }
	property var shelf: []                    // file paths dropped on the Island
	function shelve(urls) {
		const l = shelf.slice()
		for (const u of urls) { const p = decodeURIComponent(String(u).replace(/^file:\/\//, "")); if (p !== "" && l.indexOf(p) < 0) l.push(p) }
		shelf = l
	}
	function unshelve(p) { shelf = shelf.filter(x => x !== p) }
	function dropAction(name) {
		if (shelf.length === 0) return
		if (name === "zip") Quickshell.execDetached(["sh", "-c", 'cd "$(dirname "$1")" && out="$HOME/Desktop/Archive $(date +%H%M%S).zip" && zip -qrj "$out" "$@" && notify-send -a Files "Archive created" "$out"', "sh"].concat(shelf))
		else if (name === "path") copy(shelf.join("\n"))
		else if (name === "open") for (const p of shelf) Quickshell.execDetached(["wacos-open", p])
		else if (name === "reveal") Quickshell.execDetached(["wacos-app", "files", shelf[0].replace(/\/[^/]*$/, "")])
		else if (name === "trash") { Quickshell.execDetached(["wacos-fileop", "trash"].concat(shelf)); shelf = [] }
		else if (name === "share") Quickshell.execDetached(["wacos-app", "fileshare"].concat(shelf))
		else if (name === "clear") shelf = []
	}

	// ---------- focus: Pomodoro, water, standing up, rings ----------
	property bool pomoRunning: false
	property bool pomoBreak: false
	property int pomoLeft: num("island-pomo-focus", 25) * 60
	readonly property int pomoTotal: (pomoBreak ? num("island-pomo-break", 5) : num("island-pomo-focus", 25)) * 60
	onPomoTotalChanged: if (!pomoRunning) pomoLeft = pomoTotal
	function pomoToggle() { pomoRunning = !pomoRunning }
	function pomoReset() { pomoRunning = false; pomoBreak = false; pomoLeft = num("island-pomo-focus", 25) * 60; endActivity("pomodoro") }
	function mmss(s) { s = Math.max(0, Math.round(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") }
	// Today's counts, kept across restarts: { day, water, stand, focus (minutes) }
	property string today: Qt.formatDate(new Date(), "yyyyMMdd")   // moved on by the minute timer, so the counts start over after midnight
	readonly property var day: {
		let d = {}; try { d = JSON.parse(str("island-day", "{}")) } catch (e) {}
		return d.day === today ? d : { day: today, water: 0, stand: 0, focus: 0 }
	}
	function dayAdd(what, by) { const d = Object.assign({}, day); d[what] = Math.max(0, (d[what] || 0) + by); Prefs.setOpt("island-day", JSON.stringify(d)) }
	property real lastWater: Date.now()
	property real lastStand: Date.now()
	Timer {
		interval: 1000; repeat: true
		running: root.pomoRunning || root.stopwatchOn || root.timers.some(t => t.running)
		onTriggered: {
			if (root.pomoRunning) {
				root.pomoLeft -= 1
				if (root.on("island-pomodoro")) root.setActivity({ id: "pomodoro", icon: "focus", tint: root.pomoBreak ? "#30d158" : "#ff453a", title: root.pomoBreak ? "Break" : "Focus", value: root.mmss(root.pomoLeft), progress: 1 - root.pomoLeft / root.pomoTotal, actions: [{ label: "Pause", act: "pomo-toggle" }] })
				if (root.pomoLeft <= 0) {
					if (!root.pomoBreak) root.dayAdd("focus", root.num("island-pomo-focus", 25))
					root.timeUp(root.pomoBreak ? "Break over" : "Focus done")
					root.pomoBreak = !root.pomoBreak; root.pomoLeft = root.pomoTotal
				}
			} else root.endActivity("pomodoro")
			root.tickTimers()
		}
	}
	Timer {
		interval: 60000; repeat: true; running: Prefs.showIsland
		onTriggered: {
			const now = Date.now()
			root.today = Qt.formatDate(new Date(), "yyyyMMdd")
			if (root.on("island-water") && now - root.lastWater >= root.num("island-water-every", 60) * 60000 && root.day.water < root.num("island-water-goal", 8)) {
				root.lastWater = now; root.showPop({ kind: "water", icon: "drop", title: "Time for Water", sub: root.day.water + " of " + root.num("island-water-goal", 8) + " glasses", tint: "#40c8e0" }, 5000)
			}
			if (root.on("island-stand") && now - root.lastStand >= root.num("island-stand-every", 45) * 60000) {
				root.lastStand = now; root.showPop({ kind: "stand", icon: "stand", title: "Time to Stand", sub: "Move for a minute", tint: "#30d158" }, 5000)
			}
		}
	}

	// ---------- timers and the stopwatch ----------
	property var timers: []                   // { id, label, total, left, running }
	property int timerSeq: 0
	function addTimer(minutes, label) { timerSeq += 1; timers = timers.concat([{ id: timerSeq, label: label || (minutes + " min"), total: minutes * 60, left: minutes * 60, running: true }]) }
	function toggleTimer(id) { timers = timers.map(t => t.id === id ? Object.assign({}, t, { running: !t.running }) : t) }
	function removeTimer(id) { timers = timers.filter(t => t.id !== id); endActivity("mt-" + id) }
	function tickTimers() {
		if (stopwatchOn) stopwatch = (Date.now() - stopwatchFrom) / 1000
		if (!timers.some(t => t.running)) return
		const out = []
		for (const t of timers) {
			if (!t.running) { out.push(t); continue }
			const n = Object.assign({}, t, { left: t.left - 1 })
			if (n.left <= 0) { timeUp(t.label); endActivity("mt-" + t.id); continue }
			setActivity({ id: "mt-" + t.id, icon: "timer", tint: "#ff9f0a", title: t.label, value: mmss(n.left), progress: 1 - n.left / t.total })
			out.push(n)
		}
		timers = out
	}
	property bool stopwatchOn: false
	property real stopwatch: 0
	property real stopwatchFrom: 0
	property var laps: []
	function stopwatchToggle() { if (stopwatchOn) stopwatchOn = false; else { stopwatchFrom = Date.now() - stopwatch * 1000; stopwatchOn = true } }
	function stopwatchReset() { stopwatchOn = false; stopwatch = 0; laps = [] }
	function lap() { laps = [stopwatch].concat(laps).slice(0, 20) }

	// ---------- cards dragged out onto the desktop ----------
	property var pinned: { try { return JSON.parse(str("island-pinned-cards", "[]")) } catch (e) { return [] } }
	function pin(id, x, y) { Prefs.setOpt("island-pinned-cards", JSON.stringify(pinned.filter(p => p.id !== id).concat([{ id: id, x: Math.max(0, Math.round(x)), y: Math.max(0, Math.round(y)) }]))) }
	function movePinned(id, x, y) { pin(id, x, y) }
	function unpin(id) { Prefs.setOpt("island-pinned-cards", JSON.stringify(pinned.filter(p => p.id !== id))) }
	property real winLeft: 0                  // where the Island's window starts on the screen

	// "14:30 ist in pst", "9 am london to tokyo": hours from UTC, standard time.
	readonly property var zoneHours: ({ utc: 0, gmt: 0, london: 0, cet: 1, paris: 1, berlin: 1, dubai: 4, ist: 5.5, india: 5.5, delhi: 5.5, mumbai: 5.5,
		singapore: 8, hkt: 8, beijing: 8, jst: 9, tokyo: 9, aest: 10, sydney: 10, est: -5, "new york": -5, cst: -6, chicago: -6, mst: -7, pst: -8, "los angeles": -8 })
	function zoneCalc(e) {
		const m = /^(\d{1,2})(?::(\d\d))?\s*(am|pm)?\s+([a-z ]+?)\s+(?:in|to)\s+([a-z ]+)$/.exec(e)
		if (!m || !(m[4] in zoneHours) || !(m[5] in zoneHours)) return ""
		let h = Number(m[1]) % (m[3] ? 12 : 24); if (m[3] === "pm") h += 12
		const t = ((h * 60 + Number(m[2] || 0) + (zoneHours[m[5]] - zoneHours[m[4]]) * 60) % 1440 + 1440) % 1440
		return String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0")
	}

	// ---------- quick note ----------
	property string note: str("island-note-text", "")
	onNoteChanged: noteSave.restart()
	Timer { id: noteSave; interval: 900; onTriggered: if (root.note !== root.str("island-note-text", "")) Prefs.setOpt("island-note-text", root.note) }

	// ---------- shared bits the cards use ----------
	property string query: ""                 // what is typed in the Island's search
	property int wantNet: 0                   // cards that need the network speed sampled
	property bool keepAwake: false            // "Awake": hold the screen on
	Process { running: root.keepAwake; command: ["systemd-inhibit", "--what=idle:sleep", "--who=WacOS", "--why=Keep awake", "sleep", "infinity"] }
	property Component faceProbe: Qt.createComponent("widgets/Face.qml")
	readonly property bool hasFaces: faceProbe.status === Component.Ready
	function showToastLine(text) { showPop({ kind: "info", icon: "check", title: text, sound: false }, 1400) }

	// Weather for the Island's cards (Open-Meteo, as the desktop widget), fetched when a card first asks, then every half hour while open.
	property var weather: null                // { temp, code, hi, lo, sunrise, sunset, city, hourly: [{ t, temp, code }] }
	property string weatherState: ""
	property real weatherAt: 0
	property string zone: ""
	Process { id: zoneProc; command: ["readlink", "-f", "/etc/localtime"]; stdout: StdioCollector { onStreamFinished: { root.zone = text.trim(); root.fetchWeather() } } }
	function wantWeather() { if (Date.now() - weatherAt > 30 * 60000) { weatherAt = Date.now(); if (zone === "") zoneProc.running = true; else fetchWeather() } }
	function getJson(url, done) {
		const r = new XMLHttpRequest()
		r.onreadystatechange = () => { if (r.readyState === XMLHttpRequest.DONE) { try { done(r.status === 200 ? JSON.parse(r.responseText) : null) } catch (e) { done(null) } } }
		r.open("GET", url); r.send()
	}
	function fetchWeather() {
		const name = Prefs.weatherCity !== "" ? Prefs.weatherCity : (zone.split("/").pop() || "").replace(/_/g, " ")
		if (name === "") { weatherState = "error"; return }
		weatherState = "loading"
		getJson("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name), g => {
			if (!g || !g.results || g.results.length === 0) { weatherState = "error"; weatherAt = 0; return }
			const p = g.results[0]
			getJson("https://api.open-meteo.com/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude + "&current=temperature_2m,weather_code&hourly=temperature_2m,weather_code&forecast_hours=5&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=1&timezone=auto", f => {
				if (!f || !f.current) { weatherState = "error"; weatherAt = 0; return }
				weather = { temp: f.current.temperature_2m, code: f.current.weather_code, hi: f.daily.temperature_2m_max[0], lo: f.daily.temperature_2m_min[0],
					sunrise: String(f.daily.sunrise[0]).slice(11, 16), sunset: String(f.daily.sunset[0]).slice(11, 16), city: p.name,
					hourly: f.hourly ? f.hourly.time.map((t, i) => ({ t: String(t).slice(11, 13), temp: f.hourly.temperature_2m[i], code: f.hourly.weather_code[i] })) : [] }
				weatherState = "ok"
			})
		})
	}
	Connections { target: Prefs; function onWeatherCityChanged() { root.weatherAt = 0; root.weather = null } }
	function weatherWord(c) { return ({ 0: "Clear", 1: "Mostly Clear", 2: "Partly Cloudy", 3: "Cloudy", 45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle", 61: "Rain", 63: "Rain", 65: "Heavy Rain", 71: "Snow", 73: "Snow", 75: "Heavy Snow", 80: "Showers", 81: "Showers", 82: "Showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm" })[c] || "Weather" }
	function weatherIcon(c) { return c <= 1 ? "sun" : c >= 51 && c < 70 || c >= 80 && c < 90 ? "drop" : c >= 95 ? "bolt" : "cloud" }

	// Sums and unit changes for the calculator card and the search: "12*(3+4)", "sqrt(2)", "5 km in mi". Empty when it is not a sum.
	readonly property var unitTable: ({ km: ["len", 1000], m: ["len", 1], cm: ["len", 0.01], mm: ["len", 0.001], mi: ["len", 1609.344], ft: ["len", 0.3048], "in": ["len", 0.0254], yd: ["len", 0.9144],
		kg: ["mass", 1], g: ["mass", 0.001], lb: ["mass", 0.45359237], oz: ["mass", 0.028349523], l: ["vol", 1], ml: ["vol", 0.001], gal: ["vol", 3.785411784],
		kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12], s: ["time", 1], min: ["time", 60], h: ["time", 3600], d: ["time", 86400] })
	function tidy(n) { if (!isFinite(n)) return ""; const r = Math.abs(n) >= 1e15 || (Math.abs(n) < 1e-6 && n !== 0) ? n.toExponential(6) : String(Number(n.toPrecision(12))); return r }
	function calc(expr) {
		let e = String(expr || "").trim().toLowerCase(); if (e === "") return ""
		if (on("island-timezones")) { const z = zoneCalc(e); if (z !== "") return z }
		const u = /^(-?[\d.]+)\s*°?([a-z]+)\s+(?:in|to)\s+°?([a-z]+)$/.exec(e)
		if (u) {
			const v = Number(u[1]), a = u[2], b = u[3]; if (isNaN(v)) return ""
			if (a === "c" && b === "f") return tidy(v * 9 / 5 + 32) + " °F"
			if (a === "f" && b === "c") return tidy((v - 32) * 5 / 9) + " °C"
			const ua = unitTable[a], ub = unitTable[b]
			return ua && ub && ua[0] === ub[0] ? tidy(v * ua[1] / ub[1]) + " " + b : ""
		}
		if (!/[\d)]/.test(e) || /^[\d.\s]+$/.test(e)) return ""
		e = e.replace(/×/g, "*").replace(/÷/g, "/").replace(/\^/g, "**").replace(/(\d)\s*%/g, "$1/100").replace(/\bpi\b/g, "PI").replace(/\bln\b/g, "log").replace(/\blog\b(?!\()/g, "log")
		const words = e.match(/[a-zA-Z_]+/g) || []
		for (const w of words) if (["sqrt", "sin", "cos", "tan", "abs", "log", "round", "floor", "ceil", "PI", "e", "pow", "min", "max"].indexOf(w) < 0) return ""
		if (!/^[\d\s+\-*/().,a-zA-Z]+$/.test(e)) return ""
		try { const r = Function("with (Math) { return (" + e.replace(/\be\b/g, "E") + ") }")(); return typeof r === "number" ? tidy(r) : "" } catch (x) { return "" }
	}

	// ---------- Siri ----------
	property var siriHistory: []              // this conversation: [{ role, content }]
	property real siriAt: 0                   // when it was last used
	property bool siriListen: false           // start listening as Siri opens
	property string siriAsk: ""               // a question handed in from outside
	function askSiri(listen) { if (!on("island-siri")) return; open = false; siriListen = listen === true; view = "siri" }
	Connections { target: Speech; function onWoke() { if (root.view !== "siri" && !Shell.locked) root.askSiri(true) } }

	// ---------- downloads started from Settings ----------
	// Speech parts show as live activities while they arrive; the model for this computer too.
	property var shownParts: ({})
	Connections {
		target: Speech
		function onDownloadsChanged() {
			const now = Speech.downloads
			for (const k in now) root.setActivity({ id: "get-" + k, icon: "down", tint: "#0a84ff", title: "Downloading speech", progress: now[k].total > 0 ? now[k].done / now[k].total : -1 })
			for (const k in root.shownParts) if (!now[k]) { root.endActivity("get-" + k); if (Speech.downloadError === "") root.showToastLine("Download finished") }
			root.shownParts = Object.assign({}, now)
		}
		function onDownloadErrorChanged() { if (Speech.downloadError !== "") root.showPop({ kind: "download", icon: "warn", title: "Download Failed", sub: Speech.downloadError, tint: "#ff9f0a" }, 5000) }
	}
	function getModel(name) {
		if (modelGet.running) return
		modelGet.command = ["wacos-siri", "device", "get", name]
		setActivity({ id: "get-model", icon: "down", tint: "#0a84ff", title: "Downloading Siri's model", progress: -1 })
		modelGet.running = true
	}
	Process {
		id: modelGet
		stdout: SplitParser {
			onRead: line => {
				let e; try { e = JSON.parse(line) } catch (x) { return }
				if (e.e === "download") root.setActivity({ id: "get-model", icon: "down", tint: "#0a84ff", title: "Downloading Siri's model", progress: e.total > 0 ? e.done / e.total : -1 })
				else if (e.e === "downloaded") root.showToastLine("Siri's model is ready")
				else if (e.e === "error") root.showPop({ kind: "download", icon: "warn", title: "Download Failed", sub: e.msg, tint: "#ff9f0a" }, 5000)
			}
		}
		onExited: root.endActivity("get-model")
	}
	property bool wantKey: false              // open Siri asking for the service's API key

	Process {
		id: siriSpaceProc
		command: ["sh", "-c", "d=$(wacos-siri device dir); du -sh \"$d\" 2>/dev/null | cut -f1; df -h --output=avail \"$(dirname \"$d\")\" 2>/dev/null | tail -1"]
		stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); root.showPop({ kind: "info", icon: "disk", title: "Models: " + (l.length > 1 ? l[0] : "0"), sub: (l[l.length - 1] || "").trim() + " free" }, 4000) } }
	}

	readonly property bool extras: Extra.holdKey !== ""   // keeps the extras loaded from the start

	// ---------- commands from outside: `qs ipc call island ...` (keyboard shortcuts and other parts of the system) ----------
	IpcHandler {
		target: "island"
		function toggle(): void { root.toggle() }
		function tap(): void { root.tap() }
		function pull(): void { root.pull() }
		function open(tab: string): void { root.show(tab) }
		function close(): void { root.close() }
		function note(): void { if (root.open && root.tab === "note") root.close(); else root.show("note") }
		function calc(): void { if (root.open && root.view === "calc") root.close(); else { root.show("controls"); root.view = "calc" } }
		function search(): void { root.show("alerts"); root.view = "search" }
		function siri(): void { if (root.view === "siri") root.close(); else root.askSiri(true) }
		function ask(text: string): void { root.siriAsk = text; if (root.view !== "siri") root.askSiri(false) }
		function siriKey(): void { root.wantKey = true; root.askSiri(false) }
		function siriModel(): void { root.getModel(root.str("siri-model", "qwen")) }
		function siriVoice(): void { const v = root.str("siri-voice", "amy"); Speech.downloadAll(v === "amy" || v === "ryan" || v === "alba" ? ["lib", "voice-" + v] : ["lib"]) }
		function siriSample(): void { Speech.speak("Hi, I am Siri. This is how I sound.", root.str("siri-voice", "amy"), root.num("siri-voice-speed", 1), root.num("siri-voice-pitch", 1)) }
		function siriModelDelete(): void { Quickshell.execDetached(["wacos-siri", "device", "delete", root.str("siri-model", "qwen")]); root.showToastLine("Model deleted") }
		function speechDelete(): void { for (const p of ["zipformer", "whisper-en", "whisper", "whisper-small", "vad", "kws", "voice-amy", "voice-ryan", "voice-alba"]) Speech.remove(p); root.showToastLine("Speech models deleted") }
		function dictationModels(): void { const s = root.str("dictation-speed", "fast"); const w = s === "best" ? "whisper-small" : s !== "careful" && root.str("dictation-language", "en") === "en" ? "whisper-en" : "whisper"; Speech.downloadAll(["lib", "zipformer", "vad", w]) }
		function siriSpace(): void { siriSpaceProc.running = true }
		function prompter(): void { if (root.view === "prompter") root.close(); else { root.show("note"); root.view = "prompter" } }
		function pickColour(): void { Extra.pickColour() }
		function dnd(minutes: int): void { Extra.dnd(minutes) }
		function dictate(): void { if (!root.on("dictation")) return; Extra.holding = false; root.view = root.view === "dictation" ? "" : "dictation" }
		function pop(kind: string, title: string, sub: string, icon: string): void { root.showPop({ kind: kind, icon: icon || "info", title: title, sub: sub }, 2600) }
		function level(kind: string, title: string, value: real, icon: string): void { root.showPop({ kind: kind, icon: icon || "info", title: title, level: value }, 1600) }
		// A live activity from any program: JSON with id, title and optionally sub, progress, icon, tint.
		function activity(json: string): void { try { root.setActivity(JSON.parse(json)) } catch (e) { console.warn("island activity:", e) } }
		function end(id: string): void { root.endActivity(id) }
		function event(json: string): void { try { root.startup = false; root.event(JSON.parse(json)) } catch (e) { console.warn("island event:", e) } }
		function shelve(path: string): void { root.shelve([path]); root.show("files") }
		function state(): string { return JSON.stringify({ open: root.open, tab: root.tab, view: root.view, live: root.live, reach: [Math.round(root.reachLeft), Math.round(root.reachRight)], pop: root.pop ? root.pop.kind : "", toast: root.toast !== null, activities: root.activities.map(a => a.id), stack: root.stack, lyrics: root.lyricState, playing: root.playing }) }
	}
}
