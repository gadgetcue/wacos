import QtQuick
import Quickshell

// A pop-up: an icon in a round well, then either a level bar (volume, brightness) or a title with a short
// value at the right (Caps Lock On, Charging 80%). Layout after MacDock: 16 inset, 32 well, 10 gap.
IslandFace {
	id: pop
	// The last pop-up stays drawn while the face fades out.
	property var p: ({})
	Connections { target: Isle; function onPopChanged() { if (Isle.pop !== null) pop.p = Isle.pop } }
	readonly property bool leveled: p.level !== undefined && p.kind !== "power"
	readonly property color tint: p.tint || "#ffffff"
	naturalHeight: 56
	naturalWidth: leveled ? 300 : Math.max(210, Math.min(430, 16 + 32 + 12 + title.implicitWidth + (sub.text !== "" ? 22 + Math.min(180, sub.implicitWidth) : 0) + 18))

	Rectangle {
		id: well
		x: 16; anchors.verticalCenter: parent.verticalCenter
		width: 32; height: 32; radius: pop.p.art ? 8 : 16
		color: pop.p.art ? "#2b2d36" : Qt.alpha(pop.tint, 0.16)
		clip: true
		Ico { anchors.centerIn: parent; visible: !art.visible || art.status !== Image.Ready; name: pop.p.icon || "info"; size: 18; color: pop.tint }
		Image { id: art; anchors.fill: parent; visible: !!pop.p.art; source: pop.p.art || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(96, 96) }
	}
	// Charging: the chosen animation plays around the well.
	Loader {
		anchors.centerIn: well
		active: pop.lit && pop.p.kind === "power" && !!pop.p.fx && pop.p.fx !== "off" && Theme.motion
		sourceComponent: IslandChargeFx { fx: pop.p.fx; color: pop.tint }
	}

	Text {
		id: title
		anchors { left: well.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
		width: pop.leveled ? 0 : Math.min(implicitWidth, pop.naturalWidth - 78 - (sub.text !== "" ? Math.min(180, sub.implicitWidth) + 22 : 0))
		visible: !pop.leveled
		text: pop.p.title || ""
		elide: Text.ElideRight
		color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
	}
	Text {
		id: sub
		visible: !pop.leveled
		anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
		width: Math.min(180, implicitWidth)
		text: pop.p.sub || ""
		elide: Text.ElideRight; horizontalAlignment: Text.AlignRight
		color: pop.p.tint && pop.p.tint !== "#ffffff" ? pop.tint : Qt.rgba(1, 1, 1, 0.6); font { family: Theme.font; pixelSize: 14; weight: Font.Medium }
	}

	// The level: drag or scroll on it to change the volume or brightness right here.
	Item {
		id: level
		visible: pop.leveled
		anchors { left: well.right; leftMargin: 12; right: pct.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
		height: 22
		readonly property real shownValue: Math.max(0, Math.min(1, pop.p.kind === "volume" ? (Isle.muted ? 0 : Isle.volume) : pop.p.kind === "brightness" && Isle.brightness >= 0 ? Isle.brightness : (pop.p.level || 0)))
		Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 7; radius: 3.5; color: Qt.rgba(1, 1, 1, 0.2) }
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: Math.max(7, parent.width * fill); height: 7; radius: 3.5; color: "#ffffff"
			property real fill: level.shownValue
			Behavior on fill { enabled: !drag.pressed; NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		}
		MouseArea {
			id: drag
			anchors.fill: parent
			function set(x) { const v = Math.max(0, Math.min(1, x / width)); if (pop.p.kind === "volume") Isle.setVolume(v); else if (pop.p.kind === "brightness") Isle.setBrightness(v); Isle.showPop(pop.p, 1600) }
			onPressed: e => set(e.x)
			onPositionChanged: e => { if (pressed) set(e.x) }
		}
	}
	Text {
		id: pct
		visible: pop.leveled
		anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
		width: 30; horizontalAlignment: Text.AlignRight
		text: Math.round(level.shownValue * 100)
		color: Qt.rgba(1, 1, 1, 0.7); font { family: Theme.font; pixelSize: 13; weight: Font.Medium; features: { "tnum": 1 } }
	}
}
