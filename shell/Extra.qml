pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the Island's extra cards and alerts do: screen and picture tools, the teleprompter's script, sports and
// share prices (only with internet features on), timed Do Not Disturb, Bluetooth pairing requests and hold to talk.
Singleton {
	id: root

	// ---------- screen and picture tools ----------
	function pickColour() { Isle.close(); picker.running = true }
	Process {
		id: picker
		command: ["sh", "-c", "sleep 0.4; busctl --user --timeout=60 call org.kde.KWin /ColorPicker org.kde.kwin.ColorPicker pick"]
		stdout: StdioCollector {
			onStreamFinished: {
				const n = Number((text.match(/(\d+)\s*$/) || [])[1])
				if (!isFinite(n) || text === "") return
				const hex = "#" + ((n >>> 0) & 0xffffff).toString(16).padStart(6, "0").toUpperCase()
				Isle.copy(hex)
				Isle.showPop({ kind: "colour", icon: "drop", title: hex, sub: "Colour copied", tint: hex }, 3000)
			}
		}
	}
	function ocr() {
		Isle.close()
		const screen = Quickshell.screens[0]
		Quickshell.execDetached({ command: ["wacos-ocr"], environment: { WACOS_SCALE: String(screen ? screen.devicePixelRatio : 1) } })
	}
	function image(what) {
		const files = Isle.shelf.filter(p => /\.(png|jpe?g|webp|bmp|gif|tiff?)$/i.test(p))
		if (files.length === 0) { Isle.showToastLine("Drag pictures onto the Island first"); return }
		Quickshell.execDetached(["wacos-image", what].concat(files))
	}

	// ---------- the teleprompter's script ----------
	function pasteScript() { paste.running = true }
	Process {
		id: paste
		command: ["wl-paste", "-n", "-t", "text"]
		stdout: StdioCollector { onStreamFinished: { if (text.trim() === "") { Isle.showToastLine("Copy your script first"); return } Prefs.setOpt("island-prompter-text", text.slice(0, 20000)); Isle.view = "prompter" } }
	}

	// ---------- a followed team (ESPN's public scoreboard) ----------
	readonly property var leagues: ({ "soccer/eng.1": "Premier League", "soccer/esp.1": "La Liga", "basketball/nba": "NBA", "football/nfl": "NFL", "hockey/nhl": "NHL", "baseball/mlb": "MLB" })
	readonly property bool sportsOn: Isle.net && Isle.on("island-sports", false)
	readonly property string league: Isle.str("island-sports-league", "soccer/eng.1")
	readonly property string team: Isle.str("island-sports-team", "").trim()
	property string sportsTitle: "Sports"
	property string sportsLine: "Choose a team in Settings, Dynamic Island."
	property string sportsSeen: ""
	Timer { interval: 60000; repeat: true; running: root.sportsOn && root.team !== "" && Prefs.showIsland; triggeredOnStart: true; onTriggered: root.fetchSports() }
	function fetchSports() {
		if (!sportsOn) { sportsLine = "Turn on sports and internet features in Settings."; return }
		if (team === "") { sportsLine = "Choose a team in Settings, Dynamic Island."; return }
		Isle.getJson("https://site.api.espn.com/apis/site/v2/sports/" + league + "/scoreboard", j => {
			sportsTitle = leagues[league] || "Sports"
			if (!j) { sportsLine = "No connection"; return }
			const want = team.toLowerCase()
			const ev = (j.events || []).find(e => (e.competitions[0].competitors || []).some(c => (c.team.displayName + " " + c.team.abbreviation).toLowerCase().indexOf(want) >= 0))
			if (!ev) { sportsLine = "No game today for " + team; return }
			const c = ev.competitions[0].competitors, state = ev.status.type.state
			sportsLine = state === "pre" ? ev.shortName + ", " + ev.status.type.shortDetail
				: c.map(x => x.team.abbreviation + " " + x.score).join("  ·  ") + "  " + ev.status.type.shortDetail
			const seen = ev.id + state + c.map(x => x.score).join("-")
			if (sportsSeen !== "" && seen !== sportsSeen && state !== "pre")
				Isle.showPop({ kind: "sports", icon: "bell", title: sportsLine, sub: state === "post" ? "Final" : sportsTitle }, 5000)
			sportsSeen = seen
		})
	}

	// ---------- share prices (Yahoo Finance's public chart address) ----------
	property var quotes: []
	property string stocksNote: ""
	property real stocksAt: 0
	function fetchStocks() {
		if (!Isle.net) { stocksNote = "Turn on internet features in Settings, Dynamic Island."; return }
		if (Date.now() - stocksAt < 300000 && quotes.length > 0) return
		stocksAt = Date.now(); stocksNote = "Loading"
		const list = Isle.str("island-stock-symbols", "AAPL, MSFT, NVDA").split(",").map(s => s.trim().toUpperCase()).filter(s => s !== "").slice(0, 4)
		const got = {}
		for (const s of list) Isle.getJson("https://query1.finance.yahoo.com/v8/finance/chart/" + encodeURIComponent(s) + "?range=1d&interval=1d", j => {
			const m = j && j.chart && j.chart.result ? j.chart.result[0].meta : null
			if (m && m.chartPreviousClose) got[s] = { symbol: s, price: m.regularMarketPrice, change: (m.regularMarketPrice / m.chartPreviousClose - 1) * 100 }
			quotes = list.filter(x => got[x]).map(x => got[x])
			if (quotes.length === 0) stocksNote = "No prices right now"
		})
	}

	// ---------- Do Not Disturb for a while ----------
	readonly property real dndUntil: Number(Isle.str("island-dnd-until", "0"))
	function dnd(minutes) {
		Shell.doNotDisturb = true
		const until = minutes === 0 ? 0 : minutes > 0 ? Date.now() + minutes * 60000 : new Date(new Date().setHours(32, 0, 0, 0)).getTime()
		Prefs.setOpt("island-dnd-until", String(until))
	}
	Timer {
		interval: 15000; repeat: true; triggeredOnStart: true; running: root.dndUntil > 0
		onTriggered: if (Date.now() >= root.dndUntil) { Shell.doNotDisturb = false; Prefs.setOpt("island-dnd-until", "0") } else Shell.doNotDisturb = true
	}
	Connections { target: Shell; function onDoNotDisturbChanged() { if (!Shell.doNotDisturb && root.dndUntil > 0) Prefs.setOpt("island-dnd-until", "0") } }

	// ---------- hold to talk ----------
	// Its own key, registered with KDE's shortcut service, which reports both the press and the release.
	property bool holding: false              // the dictation on screen was started by holding the key
	readonly property string holdKey: Isle.on("dictation") ? Isle.str("dictation-hold-key", "").trim() : ""
	// "Ctrl+Alt+H" as Qt's key number, 0 when it cannot be read.
	function keyCode(text) {
		const mods = { shift: 0x02000000, ctrl: 0x04000000, control: 0x04000000, alt: 0x08000000, meta: 0x10000000, super: 0x10000000 }
		let code = 0, key = 0
		for (const part of text.split("+").map(s => s.trim().toLowerCase())) {
			if (mods[part]) code |= mods[part]
			else if (part === "space") key = 0x20
			else if (/^f([1-9]|1[0-2])$/.test(part)) key = 0x01000030 + Number(part.slice(1)) - 1
			else if (/^[a-z0-9]$/.test(part)) key = part.toUpperCase().charCodeAt(0)
			else return 0
		}
		return key ? code | key : 0
	}
	onHoldKeyChanged: register()
	Component.onCompleted: register()
	function register() {
		hold.running = false
		const code = keyCode(holdKey)
		if (code === 0 || !Prefs.showIsland) return
		hold.command = ["sh", "-c", 'id="4 wacos_hold hold WacOS Hold-to-talk"; a="org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel"; '
			+ 'busctl --user call $a doRegister as $id >/dev/null && busctl --user call $a setShortcut asaiu $id 1 "$1" 6 >/dev/null && '
			+ 'exec dbus-monitor --session "type=\'signal\',interface=\'org.kde.kglobalaccel.Component\',path=\'/component/wacos_hold\'"', "sh", String(code)]
		hold.running = true
	}
	Process {
		id: hold
		stdout: SplitParser {
			onRead: line => {
				if (line.indexOf("member=globalShortcutPressed") >= 0) { if (Isle.view !== "dictation") { root.holding = true; Isle.view = "dictation" } }
				else if (line.indexOf("member=globalShortcutReleased") >= 0) { if (root.holding && Isle.view === "dictation") Isle.view = "" }
			}
		}
	}

	// ---------- Bluetooth devices asking to pair ----------
	Process {
		id: agent
		command: ["/usr/libexec/wacos-btagent"]
		running: Prefs.showIsland && Isle.on("island-btpair")
		stdinEnabled: true
		stdout: SplitParser {
			onRead: line => {
				let e; try { e = JSON.parse(line) } catch (x) { return }
				if (e.e === "pair") {
					Isle.setActivity({ id: "btpair", icon: "bt", tint: "#0a84ff", title: e.name, sub: e.code ? "Pairing code " + e.code : "Wants to connect",
						actions: [{ label: e.ask ? "Pair" : "OK", act: "bt-yes" }, { label: "Cancel", act: "bt-no" }] })
					Isle.live = "btpair"
				} else if (e.e === "done") Isle.endActivity("btpair")
			}
		}
	}
	function btAnswer(yes) { if (agent.running) agent.write(yes ? "yes\n" : "no\n"); Isle.endActivity("btpair") }
}
