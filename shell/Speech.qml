pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The shell's side of /usr/libexec/wacos-speechd: dictation, Siri's ears and voice, the wake phrase.
// The helper runs only while something needs it and is stopped after five quiet minutes.
Singleton {
	id: root
	property var have: ({})                   // part -> installed
	property var sizes: ({})                  // part -> download size in MB
	property bool systemVoice: false
	property string state: "idle"             // idle, loading, listening, need, error
	property var need: []                     // parts to download before it can listen
	property string message: ""
	property real level: 0
	property string partial: ""
	property bool speaking: false
	property var downloads: ({})              // part -> { done, total, unpacking } while it downloads
	property string downloadError: ""
	property bool wakeSet: false
	property string user: ""                  // who is listening: "dictation" or "siri"
	signal heard(string text)                 // a finished phrase
	signal finished()                         // listening has ended
	signal woke()                             // the wake phrase was said
	signal spoke()

	readonly property bool wakeWanted: Isle.on("island-siri") && Isle.on("siri-wake", false)
	readonly property bool busy: state === "loading" || state === "listening" || speaking || Object.keys(downloads).length > 0

	function send(o) { if (!helper.running) helper.running = true; helper.write(JSON.stringify(o) + "\n"); idle.restart() }
	function listen(who, engine, lang, correct, again, careful) {
		user = who; partial = ""; level = 0; message = ""; state = "loading"
		send({ cmd: "listen", engine: engine || "zipformer", lang: lang || "en", correct: correct !== false, again: again === true, careful: careful === true })
	}
	function stop() { if (helper.running) send({ cmd: "stop" }) }
	function cancel() { if (helper.running) send({ cmd: "cancel" }); state = "idle"; partial = "" }
	function download(what) { downloadError = ""; const d = Object.assign({}, downloads); d[what] = { done: 0, total: 0 }; downloads = d; send({ cmd: "download", what: what }) }
	function downloadAll(list) { for (const w of list) if (!have[w]) download(w) }
	function speak(text, voice, speed, pitch) { speaking = true; send({ cmd: "speak", text: text, voice: voice || "system", speed: speed || 1, pitch: pitch || 1 }) }
	function remove(what) { send({ cmd: "remove", what: what }) }
	function shutup() { if (helper.running) send({ cmd: "shutup" }); speaking = false }
	function refresh() { send({ cmd: "status" }) }
	function megabytes(list) { let n = 0; for (const w of list) if (!have[w]) n += sizes[w] || 0; return n }
	// Share of a set of downloads that is done, 0..1.
	function progress(list) {
		let done = 0, total = 0
		for (const w of list) { const d = downloads[w]; if (have[w]) { done += 1; total += 1 } else if (d && d.total > 0) { done += d.done / d.total; total += 1 } else total += 1 }
		return total > 0 ? done / total : 0
	}
	function setWake() { if (wakeWanted) send({ cmd: "wake", on: true, phrase: Isle.str("siri-wake-phrase", "hey siri") }); else if (helper.running) send({ cmd: "wake", on: false }) }
	onWakeWantedChanged: setWake()
	Component.onCompleted: if (wakeWanted) setWake()
	Connections { target: Prefs; function onOptsChanged() { if (root.wakeWanted && Isle.str("siri-wake-phrase", "hey siri") !== root.phrase) { root.phrase = Isle.str("siri-wake-phrase", "hey siri"); root.setWake() } } }
	property string phrase: Isle.str("siri-wake-phrase", "hey siri")

	Timer { id: idle; interval: 300000; onTriggered: { if (root.busy || root.wakeWanted) restart(); else helper.running = false } }
	Process {
		id: helper
		command: ["/usr/libexec/wacos-speechd"]
		stdinEnabled: true
		stdout: SplitParser { onRead: line => { try { root.event(JSON.parse(line)) } catch (e) { console.warn("speechd:", line) } } }
		onExited: { root.state = "idle"; root.speaking = false; root.downloads = ({}) }
	}
	function event(e) {
		switch (e.e) {
		case "status": have = e.have; sizes = e.sizes; systemVoice = e.system_voice; if (wakeWanted && have["kws"] && have["tokens"] && wakeSet !== true) { wakeSet = true; setWake() } break
		case "download": { const d = Object.assign({}, downloads); d[e.what] = { done: e.done, total: e.total, unpacking: e.unpacking === true }; downloads = d; break }
		case "downloaded": { const d = Object.assign({}, downloads); delete d[e.what]; downloads = d; if (!e.ok) downloadError = e.msg; break }
		case "state": if (e.msg === "wake" && e.s === "need") { downloadAll(e.what); break } state = e.s; need = e.what || []; message = e.msg || ""; if (e.s === "error" && speaking) speaking = false; break
		case "level": level = e.v; break
		case "partial": partial = e.text; break
		case "final": heard(e.text); break
		case "done": if (state !== "need" && state !== "error") state = "idle"; level = 0; finished(); break
		case "speaking": speaking = true; break
		case "spoke": speaking = false; spoke(); break
		case "wake": woke(); break
		}
	}
}
