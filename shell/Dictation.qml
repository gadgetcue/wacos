import QtQuick
import Quickshell

// Dictation on the Island: a bubble that breathes with your voice and the words as they are heard.
// Each finished phrase is typed into the app that has the keyboard. Say "period", "comma", "new line".
Item {
	id: dict
	readonly property string engine: Isle.str("dictation-engine", "zipformer")
	readonly property string lang: Isle.str("dictation-language", "en")
	// type everything at the end (always with hold to talk: the held keys would spoil what is typed meanwhile)
	readonly property bool whole: Isle.str("dictation-mode", "realtime") === "accurate" || Extra.holding
	readonly property var careful: Isle.str("dictation-speed", "fast") === "careful" ? true : Isle.str("dictation-speed", "fast") === "best" ? "best" : false
	readonly property bool again: engine === "zipformer" && Isle.on("dictation-whisper-correct", false)
	readonly property string whisperPart: careful === "best" ? "whisper-small" : lang.startsWith("en") && !careful ? "whisper-en" : "whisper"
	readonly property var parts: ["lib"].concat(engine === "whisper" ? ["vad", whisperPart] : ["zipformer"].concat(again ? [whisperPart] : []))
	readonly property bool downloading: parts.some(p => Speech.downloads[p] !== undefined)
	readonly property bool needs: Speech.state === "need" || downloading
	readonly property string shown: Speech.state === "error" ? Speech.message
		: Speech.downloadError !== "" && needs ? Speech.downloadError
		: needs ? (downloading ? "Getting dictation ready" : "Dictation needs a " + Speech.megabytes(parts) + " MB download")
		: Speech.state === "loading" ? "Starting"
		: Isle.on("dictation-live") && (Speech.partial !== "" || said !== "") ? (said + " " + Speech.partial).trim()
		: "Listening"
	property string said: ""                  // phrases already heard (kept to type at the end in Accurate mode)
	property bool closing: false
	readonly property real naturalWidth: Math.max(170, Math.min(430, 50 + Math.ceil(words.advanceWidth) + 14 + (needs && !downloading ? 96 : 34)))
	readonly property real naturalHeight: 44
	width: naturalWidth; height: naturalHeight

	function type(text) {
		const app = Shell.activeWindow ? String(Shell.activeWindow.app || "") : ""
		const term = /konsole|terminal|kitty|foot|alacritty|xterm/i.test(app)
		Quickshell.execDetached(term ? ["wacos-type", "--terminal", text] : ["wacos-type", text])
	}
	function start() { said = ""; closing = false; Speech.listen("dictation", engine, lang, Isle.on("dictation-correct"), again, careful) }
	Component.onCompleted: start()
	Component.onDestruction: if (Speech.user === "dictation" && !closing) Speech.cancel()

	Connections {
		target: Isle
		// Leaving the view (the shortcut again, or a click): finish, type what is left.
		function onViewChanged() { if (Isle.view !== "dictation" && !dict.closing) { dict.closing = true; if (Speech.state === "listening" || Speech.state === "loading") Speech.stop() } }
	}
	Connections {
		target: Speech
		enabled: Speech.user === "dictation"
		function onHeard(text) {
			if (dict.whole) dict.said = (dict.said + " " + text).trim()
			else { dict.type(text + (/\n$/.test(text) ? "" : " ")); dict.said = text }
		}
		function onFinished() {
			if (dict.whole && dict.said !== "") dict.type(dict.said)
			if (Isle.view === "dictation" && Speech.state === "idle") Isle.view = ""
		}
		function onHaveChanged() { if (dict.needs && !dict.downloading && dict.parts.every(p => Speech.have[p]) && Isle.view === "dictation") dict.start() }
	}

	// The width of the whole line: an elided Text reports only what it still shows.
	TextMetrics { id: words; font: label.font; text: dict.shown }

	// the bubble
	Item {
		id: bubble
		x: 8; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28
		Rectangle {
			anchors.centerIn: parent
			width: 28; height: 28; radius: 14
			color: dict.needs || Speech.state === "error" ? Qt.rgba(1, 1, 1, 0.16) : "#ff453a"
			scale: Speech.state === "listening" ? 0.72 + Math.min(0.5, Speech.level * 0.9) : 0.8
			Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
			opacity: Speech.state === "loading" ? 0.5 : 1
		}
		Ico { anchors.centerIn: parent; name: Speech.state === "error" ? "warn" : dict.needs ? "down" : "mic"; size: 14; color: "#ffffff" }
		IslandRing { visible: dict.downloading; anchors.centerIn: parent; size: 28; line: 2.5; value: Speech.progress(dict.parts); color: "#0a84ff" }
	}
	IslandText {
		id: label
		anchors { left: bubble.right; leftMargin: 10; right: tail.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
		text: dict.shown
		// what is being heard keeps its newest words in sight; a message keeps its beginning
		elide: Speech.state === "listening" ? Text.ElideLeft : Text.ElideRight
		horizontalAlignment: implicitWidth > width ? Text.AlignRight : Text.AlignLeft
		dim: Speech.state !== "listening" || (Speech.partial === "" && dict.said === "")
	}
	Row {
		id: tail
		anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
		spacing: 4
		IslandButton { visible: dict.needs && !dict.downloading; size: 26; label: Speech.downloadError !== "" ? "Try again" : "Download"; onClicked: Speech.downloadAll(dict.parts) }
		IslandButton { size: 26; quiet: true; icon: "x"; onClicked: { dict.closing = true; dict.said = ""; Speech.cancel(); Isle.view = "" } }
	}
	// A click on the words finishes.
	MouseArea { anchors.fill: label; onClicked: Isle.view = "" }
}
