import QtQuick
import Quickshell

// A notification, shown in the Island for a few seconds: the sender's picture or the app's icon, who and what.
// Drag it sideways to dismiss; to the right also snoozes the app for an hour. A click shows all of it, with
// its buttons (quick look), or opens the app, as chosen in Settings.
IslandFace {
	id: toast
	property var n: null
	property bool full: false                 // quick look: the whole text and the buttons
	Connections { target: Isle; function onToastChanged() { if (Isle.toast !== null) { toast.n = Isle.toast; toast.full = false; slide.snap(0) } } }
	readonly property string who: n ? (n.summary || n.appName || "") : ""
	readonly property string what: n ? String(n.body || "").replace(/<[^>]+>/g, "") : ""
	readonly property var acts: n ? n.actions.filter(a => a.identifier !== "default") : []
	naturalWidth: 380
	naturalHeight: Math.max(80, column.implicitHeight + 32)

	Spring { id: slide; omega: 24 }
	Item {
		id: row
		width: parent.width; height: parent.height
		x: slide.value
		opacity: 1 - Math.min(1, Math.abs(slide.value) / 220)

		IslandAvatar { id: avatar; x: 16; y: 16; size: 44; note: toast.n }
		Column {
			id: column
			anchors { left: avatar.right; leftMargin: 12; right: parent.right; rightMargin: 18 }
			y: Math.max(16, (toast.naturalHeight - implicitHeight) / 2)
			spacing: 3
			Item {
				width: parent.width; height: title.implicitHeight
				Text { id: title; width: parent.width - app.width - 8; text: toast.who; elide: Text.ElideRight; color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
				Text { id: app; anchors.right: parent.right; anchors.baseline: title.baseline; text: toast.n && toast.n.summary ? (toast.n.appName || "") : "now"; color: Qt.rgba(1, 1, 1, 0.45); font { family: Theme.font; pixelSize: 11 } }
			}
			Text {
				width: parent.width; visible: text !== ""
				text: toast.what; textFormat: Text.PlainText
				wrapMode: Text.Wrap; maximumLineCount: toast.full ? 12 : 2; elide: Text.ElideRight
				color: Qt.rgba(1, 1, 1, 0.72); font { family: Theme.font; pixelSize: 13 }
			}
			Row {
				visible: toast.full
				topPadding: 6; spacing: 8
				Repeater {
					model: toast.full ? toast.acts.slice(0, 3) : []
					IslandButton { required property var modelData; label: modelData.text; size: 28; onClicked: { modelData.invoke(); Isle.toast = null } }
				}
				IslandButton { label: "Open"; size: 28; lit: true; onClicked: { Isle.openNote(toast.n); Isle.toast = null } }
				IslandButton { label: "Dismiss"; size: 28; onClicked: { toast.n.dismiss(); Isle.toast = null } }
			}
		}
	}
	MouseArea {
		anchors.fill: parent
		z: -1
		property real from: 0
		property bool moved: false
		onPressed: e => { from = e.x; moved = false }
		onPositionChanged: e => { const d = e.x - from; if (Math.abs(d) > 6) moved = true; if (moved) { slide.value = d; slide.target = d; slide.velocity = 0 } }
		onReleased: e => {
			const d = e.x - from
			if (moved && Math.abs(d) > 90) {
				slide.target = d > 0 ? 420 : -420
				if (d > 0 && Isle.on("island-snooze") && toast.n) Isle.snooze(toast.n.appName)
				else if (toast.n) toast.n.dismiss()
				gone.restart()
			} else if (moved) slide.target = 0
			else if (toast.full || !Isle.on("island-quicklook")) { Isle.openNote(toast.n); Isle.toast = null }
			else { toast.full = true; Isle.holdToast(true) }
		}
		onCanceled: slide.target = 0
	}
	Timer { id: gone; interval: 220; onTriggered: Isle.toast = null }
}
