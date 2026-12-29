import QtQuick
import Quickshell

// A notification, shown in the Island for a few seconds, laid out as MacDock's: the app's name over the
// title over the message (up to six lines), beside its icon. Swipe it left to dismiss. A click opens its
// quick look (the whole message with what can be done listed under it), or the app, as chosen in Settings.
IslandFace {
	id: toast
	property var n: null
	property bool full: false
	Connections { target: Isle; function onToastChanged() { if (Isle.toast !== null) { gone.stop(); toast.n = Isle.toast; toast.full = false; slide.snap(0) } } }
	readonly property string app: n ? (n.appName || "Notification") : ""
	readonly property string who: n ? (n.summary || app) : ""
	readonly property string what: n ? String(n.body || "").replace(/<[^>]+>/g, "") : ""
	readonly property var acts: n ? n.actions.filter(a => a.identifier !== "default") : []
	readonly property var rows: !full ? [] : acts.slice(0, 3).map(a => ({ label: a.text, act: () => a.invoke() })).concat([
		{ label: "Open " + app, act: () => Isle.openNote(toast.n) },
		{ label: "Mute for 1 Hour", act: () => { Isle.snooze(toast.app); toast.n.dismiss() } },
		{ label: "Mute for Today", act: () => { Isle.muteToday(toast.app); toast.n.dismiss() } },
		{ label: "Clear", red: true, act: () => toast.n.dismiss() }])
	naturalWidth: 440
	naturalHeight: full ? content.implicitHeight + 24 : Math.max(80, text.implicitHeight + 32)

	MouseArea {
		anchors.fill: parent
		property real from: 0
		property bool moved: false
		onPressed: e => { from = e.x; moved = false }
		onPositionChanged: e => {
			const d = e.x - from
			if (Math.abs(d) > 6) moved = true
			// Rightwards there is nothing: the card only gives a little, as on an iPhone.
			if (moved) { const x = d > 0 ? d / (1 + d / 60) : d; slide.value = x; slide.target = x; slide.velocity = 0 }
		}
		onReleased: e => {
			if (moved && e.x - from < -110) { slide.target = -460; if (toast.n) toast.n.dismiss(); gone.restart() }
			else if (moved) slide.target = 0
			else if (toast.full) return
			else if (!Isle.on("island-quicklook")) { Isle.openNote(toast.n); Isle.toast = null }
			else { toast.full = true; Isle.holdToast(true) }
		}
		onCanceled: slide.target = 0
	}
	Timer { id: gone; interval: 220; onTriggered: Isle.toast = null }
	Spring { id: slide; omega: 24 }

	Column {
		id: content
		x: (toast.full ? 12 : 0) + slide.value
		y: toast.full ? 12 : 0
		width: parent.width - (toast.full ? 24 : 0)
		opacity: 1 - Math.min(1, Math.abs(slide.value) / 300)
		spacing: 12

		// the banner itself
		Rectangle {
			width: parent.width
			height: toast.full ? text.implicitHeight + 28 : toast.naturalHeight
			radius: 22
			color: toast.full ? Qt.rgba(1, 1, 1, 0.09) : "transparent"
			IslandAvatar { x: toast.full ? 14 : 16; y: toast.full ? 14 : 16; size: toast.full ? 40 : 48; note: toast.n }
			Column {
				id: text
				x: toast.full ? 66 : 76
				width: parent.width - x - (toast.full ? 14 : 16)
				anchors.verticalCenter: parent.verticalCenter
				spacing: 2
				IslandText { visible: !toast.full; width: parent.width; text: toast.app.toUpperCase(); size: 11; dim: true }
				Item {
					width: parent.width; height: title.implicitHeight
					IslandText { id: title; width: parent.width - (when.visible ? when.implicitWidth + 8 : 0); text: toast.who; size: 14; bold: true }
					IslandText { id: when; visible: toast.full; anchors.right: parent.right; text: Isle.timeOf(toast.n); size: 11; dim: true }
				}
				Text {
					width: parent.width; visible: text !== ""
					text: toast.what; textFormat: Text.PlainText
					wrapMode: Text.Wrap; maximumLineCount: toast.full ? 14 : 6; elide: Text.ElideRight
					color: Qt.rgba(1, 1, 1, toast.full ? 0.84 : 0.65); font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
				}
			}
		}
		// quick look: what can be done, as one rounded list
		Rectangle {
			visible: toast.full
			width: parent.width; height: list.implicitHeight
			radius: 22; color: Qt.rgba(1, 1, 1, 0.09)
			Column {
				id: list
				width: parent.width
				Repeater {
					model: toast.rows
					Item {
						id: line
						required property var modelData
						required property int index
						width: list.width; height: 40
						Rectangle { visible: line.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.rgba(1, 1, 1, 0.14) }
						IslandText { anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter } text: line.modelData.label; size: 14; color: line.modelData.red ? "#ff453a" : "#ffffff" }
						TapHandler { onTapped: { line.modelData.act(); Isle.toast = null } }
					}
				}
			}
		}
	}
}
