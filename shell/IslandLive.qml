import QtQuick
import Quickshell

// One Live Activity opened by itself, as macOS does: what it is, its buttons and an arrow that puts it away.
Item {
	id: live
	readonly property var act: Isle.activities.find(a => a.id === Isle.live) || null
	readonly property bool media: Isle.live === "media"
	property var last: null                   // kept while the face fades out
	onActChanged: if (act !== null) last = act
	readonly property var shown: act !== null ? act : last
	implicitWidth: 380
	implicitHeight: media ? 136 : shown && (shown.actions || []).length > 0 ? 112 : 72
	width: implicitWidth; height: implicitHeight
	SystemClock { id: clock; precision: SystemClock.Seconds; enabled: Isle.live !== "" }

	Loader { active: live.media; sourceComponent: IslandMedia { compact: true } }

	Item {
		visible: !live.media && live.shown !== null
		anchors.fill: parent
		Rectangle {
			id: well
			x: 16; y: 16; width: 40; height: 40; radius: 20; color: Qt.alpha(live.shown ? (live.shown.tint || "#ffffff") : "#ffffff", 0.2)
			Ico { anchors.centerIn: parent; name: live.shown ? (live.shown.icon || "info") : "info"; size: 19; color: live.shown ? (live.shown.tint || "#ffffff") : "#ffffff" }
		}
		Column {
			anchors { left: well.right; leftMargin: 12; right: count.left; rightMargin: 10; verticalCenter: well.verticalCenter }
			spacing: 3
			IslandText { width: parent.width; text: live.shown ? (live.shown.title || "") : ""; bold: true; size: 15 }
			IslandText { visible: text !== ""; width: parent.width; size: 12; dim: true; text: live.shown ? (live.shown.sub || "") : "" }
		}
		IslandText {
			id: count
			anchors { right: parent.right; rightMargin: 18; verticalCenter: well.verticalCenter }
			size: 22; color: live.shown ? (live.shown.tint || "#ffffff") : "#ffffff"
			font.features: ({ tnum: 1 })
			text: !live.shown ? "" : live.shown.value ? live.shown.value
				: live.shown.until > 0 ? Isle.mmss((live.shown.until - clock.date.getTime()) / 1000)
				: live.shown.clock ? Isle.mmss((clock.date.getTime() - live.shown.clock) / 1000) : ""
		}
		Row {
			x: 16; y: 68; spacing: 8
			Repeater {
				model: live.shown ? (live.shown.actions || []) : []
				IslandButton { required property var modelData; label: modelData.label; size: 30; onClicked: Isle.activityAct(live.shown, modelData) }
			}
		}
	}
	IslandButton { anchors { right: parent.right; bottom: parent.bottom; margins: 8 } size: 24; quiet: true; icon: "chevup"; onClicked: Isle.live = "" }
}
