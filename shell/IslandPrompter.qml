import QtQuick

// The script rolls up slowly under the camera, for reading while looking ahead.
Column {
	id: p
	spacing: 8
	property bool rolling: false
	readonly property int speed: Isle.num("island-prompter-speed", 30)
	Flickable {
		id: f
		width: parent.width; height: 170; clip: true
		contentHeight: script.implicitHeight + 150
		Text {
			id: script
			width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
			text: Isle.str("island-prompter-text", "Copy your script, then press Paste script.")
			color: "#ffffff"; font { family: Theme.font; pixelSize: Isle.num("island-prompter-size", 20); weight: Font.DemiBold }
		}
		FrameAnimation {
			running: p.rolling
			property real at: 0
			onRunningChanged: at = f.contentY
			onTriggered: { at += frameTime * p.speed; f.contentY = at; if (at >= f.contentHeight - f.height) p.rolling = false }
		}
	}
	Row {
		anchors.horizontalCenter: parent.horizontalCenter
		spacing: 6
		IslandButton { size: 28; label: "Top"; onClicked: { p.rolling = false; f.contentY = 0 } }
		IslandButton { size: 28; label: "Slower"; onClicked: Prefs.setOpt("island-prompter-speed", Math.max(10, p.speed - 10)) }
		IslandButton { size: 28; icon: p.rolling ? "pause" : "play"; onClicked: p.rolling = !p.rolling }
		IslandButton { size: 28; label: "Faster"; onClicked: Prefs.setOpt("island-prompter-speed", Math.min(120, p.speed + 10)) }
		IslandButton { size: 28; label: "Paste script"; onClicked: { p.rolling = false; Extra.pasteScript() } }
	}
}
