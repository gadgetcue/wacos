import QtQuick
import Quickshell
import Quickshell.Io
import "lib/SiriLocal.js" as Local

// Siri on the Island: a drop of light while it listens, circling drops while it thinks, a panel for the answer.
// Everyday commands are done here on the computer; other questions go to the service chosen in Settings.
Item {
	id: siri
	property string mode: "idle"              // idle (type or speak), listening, thinking, answer
	property string question: ""
	property string answer: ""
	property string copyText: ""
	property string need: ""                  // "key", "model" or "voice": what Settings has to provide
	property bool spoken: false               // the question was said, so the answer may be spoken
	property string heardSoFar: ""
	property real clock: 0                    // seconds, for the light
	readonly property string service: Isle.str("siri-service", "device")
	readonly property bool canHear: Speech.have["lib"] === true && Speech.have["zipformer"] === true
	readonly property var suggestions: ["Set a timer for 10 minutes", "What's the weather?", "Turn on dark mode", "Open Files"]

	readonly property real naturalWidth: mode === "listening" ? (heardSoFar === "" ? 112 : 420) : mode === "thinking" ? 200 : 420
	readonly property real naturalHeight: mode === "listening" ? 112 : mode === "thinking" ? 56 : col.implicitHeight + 28
	readonly property bool atTop: true
	width: naturalWidth; height: naturalHeight

	FrameAnimation { running: (siri.mode === "listening" || siri.mode === "thinking") && Theme.motion; onTriggered: siri.clock += frameTime }

	// ---------- listening ----------
	function listen() {
		if (!canHear) { need = "voice"; return }
		need = ""; answer = ""; question = ""; heardSoFar = ""; mode = "listening"; spoken = true; intro.restart()
		Speech.shutup(); voice.running = false
		Speech.listen("siri", "zipformer", "en", true)
		silence.restart()
	}
	Timer { id: silence; interval: 8000; onTriggered: if (siri.mode === "listening" && siri.heardSoFar === "") { Speech.cancel(); siri.mode = "idle" } }
	Connections {
		target: Speech
		enabled: Speech.user === "siri"
		function onPartialChanged() { if (siri.mode === "listening" && Speech.partial !== "") { siri.heardSoFar = Speech.partial; silence.restart() } }
		function onHeard(text) { if (siri.mode === "listening") { Speech.stop(); siri.ask(text) } }
		function onStateChanged() { if (siri.mode === "listening" && (Speech.state === "need" || Speech.state === "error")) { siri.mode = "idle"; siri.need = Speech.state === "need" ? "voice" : ""; siri.answer = Speech.state === "error" ? Speech.message : ""; if (siri.answer !== "") siri.mode = "answer" } }
	}
	Component.onCompleted: {
		Speech.refresh()
		if (Isle.on("siri-continue", true) && Date.now() - Isle.siriAt > Isle.num("siri-idle-min", 5) * 60000) Isle.siriHistory = []
		Qt.callLater(() => field.focusNow())
		if (Isle.siriListen) wakeListen.start()
		takeAsk()
		if (Isle.wantKey) {
			Isle.wantKey = false
			const local = service === "device" || service === "ollama" || service === "lmstudio"
			need = local ? "" : "key"; mode = "answer"
			answer = local ? "That service runs on this computer and needs no key. Pick an online service first." : "Paste your API key for the chosen service. It is kept in a file only you can read."
		}
	}
	// opened by the shortcut or the wake phrase: listen at once, once the helper has said what is installed
	Timer { id: wakeListen; interval: 350; onTriggered: { Isle.siriListen = false; if (siri.canHear) siri.listen() } }
	Component.onDestruction: { if (Speech.user === "siri") Speech.cancel(); Speech.shutup() }

	// ---------- asking ----------
	function takeAsk() { const q = Isle.siriAsk; if (q !== "") { Isle.siriAsk = ""; spoken = false; ask(q) } }
	Connections { target: Isle; function onSiriAskChanged() { siri.takeAsk() } }
	function ask(text) {
		const t = String(text).trim()
		if (t === "") { mode = "idle"; return }
		question = t.charAt(0).toUpperCase() + t.slice(1); heardSoFar = ""; answer = ""; copyText = ""; need = ""
		// an answer still being written for the last question is dropped
		if (brain.running) { brain.replaced = true; brain.running = false }
		const local = Local.handle(t, e => Isle.calc(e))
		if (local !== null) { run(local); return }
		mode = "thinking"
		if (!Isle.on("siri-continue", true)) Isle.siriHistory = []
		const messages = Isle.siriHistory.concat([{ role: "user", content: question }])
		brain.request = JSON.stringify({ service: service, model: service === "device" ? Isle.str("siri-model", "qwen") : Isle.str("siri-cloud-model-" + service, Isle.str("siri-model-name", "")),
			messages: messages, instructions: Isle.str("siri-instructions", ""), web: Isle.on("siri-web", false) })
		brain.stdinEnabled = true
		brain.running = true
	}
	Process {
		id: brain
		property string request: ""
		property bool replaced: false          // being stopped: what it still says belongs to an earlier question
		command: ["wacos-siri", "ask"]
		stdinEnabled: true
		onStarted: { write(request); stdinEnabled = false }
		stdout: SplitParser {
			onRead: line => {
				if (brain.replaced) return
				let e; try { e = JSON.parse(line) } catch (x) { return }
				if (e.e === "delta") { siri.answer += e.text; siri.mode = "answer" }
				else if (e.e === "error") { siri.answer = e.msg; siri.need = e.need || ""; siri.mode = "answer" }
				else if (e.e === "done") siri.finish(siri.answer)
			}
		}
		onExited: {
			if (replaced) { replaced = false; return }
			if (siri.mode === "thinking") { siri.answer = "Siri could not answer."; siri.mode = "answer" }
		}
	}

	function finish(text) {
		Isle.siriHistory = Isle.siriHistory.concat([{ role: "user", content: question }, { role: "assistant", content: text }]).slice(-12)
		Isle.siriAt = Date.now()
		say(text)
	}
	function say(text) {
		const when = Isle.str("siri-speak", "talk")
		if (text === "" || when === "never" || (when === "talk" && !spoken)) return
		const source = Isle.str("siri-voice-source", "device")
		if (source === "device") Speech.speak(text, Isle.str("siri-voice", "amy"), Isle.num("siri-voice-speed", 1), Isle.num("siri-voice-pitch", 1))
		else {
			voice.request = JSON.stringify({ text: text, voice: Isle.str("siri-voice", ""), style: Isle.str("siri-voice-style", ""), speed: Isle.num("siri-voice-speed", 1) })
			voice.command = ["wacos-siri", "voice", source]; voice.stdinEnabled = true; voice.running = false; voice.running = true
		}
	}
	Process { id: voice; property string request: ""; stdinEnabled: true; onStarted: { write(request); stdinEnabled = false } }

	// ---------- things done on this computer ----------
	AppStore { id: reminders; name: "reminders" }
	function reply(text) { answer = text; mode = "answer"; finish(text) }
	function run(c) {
		const a = c.arg
		switch (c.act) {
		case "timer": Isle.addTimer(a / 60, "Timer"); break
		case "timer-stop": Isle.timers = []; Shell.timerReset(); break
		case "timer-pause": if (Isle.timers.length > 0) Isle.toggleTimer(Isle.timers[0].id); else Shell.timerToggle(); break
		case "reminder": reminders.items = reminders.items.concat([{ id: Date.now(), text: a, done: false, flag: false, due: "", list: "Reminders" }]); reminders.save(); break
		case "note": Isle.note = (Isle.note === "" ? "" : Isle.note + "\n") + a; break
		case "volume": Isle.setVolume(a.set !== undefined ? a.set : Isle.volume + a.by); break
		case "mute": if (Isle.sink && Isle.sink.audio) Isle.sink.audio.muted = a; break
		case "brightness": if (Isle.brightness < 0) { reply("This screen's brightness can't be changed."); return } Isle.setBrightness(a.set !== undefined ? a.set : Isle.brightness + a.by); break
		case "dark": Prefs.dark = a; break
		case "dnd": Shell.doNotDisturb = a; break
		case "night": Prefs.nightLight = a; break
		case "screenshot": Quickshell.execDetached(["sh", "-c", "sleep 0.8; exec wacos-screenshot"]); Isle.close(); return
		case "lock": Isle.close(); Shell.locked = true; return
		case "media": {
			const p = Isle.player
			if (p === null) { if (a === "play") { Isle.playPause(); break } reply("Nothing is playing."); return }
			if (a === "play") p.play(); else if (a === "pause") p.pause(); else if (a === "next") p.next(); else p.previous()
			break
		}
		case "weather": mode = "thinking"; Isle.wantWeather(); weatherWait.tries = 0; weatherWait.restart(); return
		case "open": {
			const q = a.toLowerCase()
			const hit = Shell.apps.filter(x => x.name.toLowerCase().indexOf(q) >= 0).sort((x, y) => x.name.toLowerCase().indexOf(q) - y.name.toLowerCase().indexOf(q) || x.name.length - y.name.length)[0]
			if (!hit) { reply("I couldn't find an app called " + a + "."); return }
			Shell.launch(hit); reply("Opening " + hit.name + "."); closeSoon.restart(); return
		}
		case "web": Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(a)]); closeSoon.restart(); break
		case "copyable": copyText = a; break
		}
		reply(c.say)
	}
	Timer { id: closeSoon; interval: 1400; onTriggered: Isle.close() }
	Timer {
		id: weatherWait
		interval: 300; repeat: true
		property int tries: 0
		onTriggered: {
			const w = Isle.weather
			if (w) { stop(); siri.reply("It's " + Math.round(w.temp) + "° and " + Isle.weatherWord(w.code).toLowerCase() + " in " + w.city + ". High " + Math.round(w.hi) + "°, low " + Math.round(w.lo) + "°.") }
			else if (++tries > 40 || Isle.weatherState === "error") { stop(); siri.reply("I couldn't get the weather. Check the internet connection.") }
		}
	}

	// ---------- the light ----------
	property real intro_: 0
	NumberAnimation { id: intro; target: siri; property: "intro_"; from: 0; to: 1; duration: Theme.motion ? 900 : 0; easing.type: Easing.OutCubic }
	ShaderEffect {
		visible: siri.mode === "listening"
		x: 0; y: 0; width: 112; height: 112
		property real time: siri.clock
		property real level: Speech.level
		property real intro: siri.intro_
		property real w: width * Screen.devicePixelRatio
		property real h: height * Screen.devicePixelRatio
		fragmentShader: "shaders/ribbons.frag.qsb"
	}
	IslandText {
		visible: siri.mode === "listening" && siri.heardSoFar !== ""
		x: 120; width: parent.width - 140; anchors.verticalCenter: parent.verticalCenter
		text: siri.heardSoFar; size: 15; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideLeft
	}
	ShaderEffect {
		visible: siri.mode === "thinking"
		anchors.horizontalCenter: parent.horizontalCenter; y: -32; width: 120; height: 120
		property real time: siri.clock
		property real level: 0
		property real intro: 1
		property real w: width
		property real h: height
		fragmentShader: "shaders/dots.frag.qsb"
	}
	MouseArea { visible: siri.mode === "listening"; anchors.fill: parent; onClicked: { if (siri.heardSoFar !== "") { Speech.stop(); siri.ask(siri.heardSoFar) } else { Speech.cancel(); siri.mode = "idle" } } }

	// ---------- the panel ----------
	Column {
		id: col
		x: 14; y: 14; width: 392
		spacing: 10
		visible: siri.mode === "idle" || siri.mode === "answer"

		IslandText { visible: siri.question !== ""; width: parent.width; text: siri.question; dim: true; size: 13; wrapMode: Text.WordWrap; maximumLineCount: 2 }
		Flickable {
			visible: siri.answer !== ""
			width: parent.width; height: Math.min(300, at.implicitHeight); contentHeight: at.implicitHeight; clip: true
			boundsBehavior: Flickable.StopAtBounds
			TextEdit {
				id: at
				width: parent.width; wrapMode: TextEdit.Wrap; readOnly: true; selectByMouse: true
				text: siri.answer; textFormat: TextEdit.PlainText
				color: "#ffffff"; selectionColor: Theme.accent
				font { family: Theme.font; weight: Font.Medium; pixelSize: 15 }
			}
		}
		Row {
			visible: siri.copyText !== "" || siri.need !== ""
			spacing: 8
			IslandButton { visible: siri.copyText !== ""; size: 28; label: "Copy"; onClicked: { Isle.copy(siri.copyText); siri.copyText = "" } }
			IslandButton { visible: siri.need === "key" || siri.need === "model"; size: 28; label: "Open Siri Settings"; onClicked: { Isle.close(); Shell.openSettings("siri") } }
		}
		IslandField {
			id: keyField
			visible: siri.need === "key" && siri.service !== "device"
			width: parent.width; height: 34; hint: "API key, then Return"; icon: "lock"; secret: true
			onAccepted: t => { if (t.trim() === "") return; keySave.key = t.trim(); keySave.stdinEnabled = true; keySave.running = true; text = "" }
		}
		Process {
			id: keySave
			property string key: ""
			command: ["wacos-siri", "setkey", siri.service]
			stdinEnabled: true
			onStarted: { write(key); key = ""; stdinEnabled = false }
			onExited: code => { siri.need = ""; siri.answer = code === 0 ? "Key saved." : "The key could not be saved."; siri.mode = "answer" }
		}
		// voice not installed yet: offer the download
		Column {
			visible: siri.need === "voice"
			width: parent.width; spacing: 6
			readonly property var parts: ["lib", "zipformer"]
			readonly property bool busy: parts.some(p => Speech.downloads[p] !== undefined)
			IslandText { width: parent.width; wrapMode: Text.WordWrap; dim: true; text: Speech.downloadError !== "" ? Speech.downloadError : "Talking to Siri needs a " + Speech.megabytes(parent.parts) + " MB download. Speech stays on this computer." }
			Rectangle { visible: parent.busy; width: parent.width; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.16)
				Rectangle { width: parent.width * Speech.progress(["lib", "zipformer"]); height: 5; radius: 2.5; color: "#0a84ff" } }
			IslandButton { visible: !parent.busy; size: 28; label: "Download"; onClicked: Speech.downloadAll(parent.parts) }
		}
		Flow {
			visible: siri.mode === "idle" && siri.question === "" && siri.need === ""
			width: parent.width; spacing: 6
			Repeater { model: siri.suggestions; IslandButton { required property string modelData; size: 28; label: modelData; onClicked: { siri.spoken = false; siri.ask(modelData) } } }
		}
		Row {
			width: parent.width; spacing: 8
			IslandField {
				id: field
				width: parent.width - 44; height: 36; hint: "Ask Siri"; icon: "sparkle"
				onAccepted: t => { siri.spoken = false; siri.ask(t); text = "" }
			}
			IslandButton { size: 36; icon: "mic"; onClicked: siri.listen() }
		}
	}
}
