import QtQuick

// Capsule button. kind: "plain" (grey), "accent" (filled accent), "tint" (a colour of your own, see tint), "ghost" (no fill until hovered).
Rectangle {
	id: root
	property string text: ""
	property string icon: ""
	property string kind: "plain"
	property color tint: Theme.accent
	property bool enabled: true
	property int fontSize: 13
	property bool round: false   // a circle around the icon
	signal clicked()
	implicitHeight: 30
	implicitWidth: round ? implicitHeight : Math.max(implicitHeight, row.implicitWidth + 26)
	radius: height / 2
	opacity: enabled ? 1 : 0.4
	readonly property color base: kind === "accent" ? Theme.accent : kind === "tint" ? Qt.rgba(tint.r, tint.g, tint.b, 0.22) : kind === "ghost" ? (ma.containsMouse ? Theme.fill : "transparent") : Theme.fill
	color: ma.pressed && enabled ? Qt.darker(base, 1.18) : ma.containsMouse && kind === "plain" ? Theme.fillStrong : base
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	scale: ma.pressed && enabled ? 0.97 : 1
	Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	readonly property color ink: kind === "accent" ? "#ffffff" : kind === "tint" ? (Theme.dark ? Qt.lighter(tint, 1.25) : Qt.darker(tint, 1.15)) : Theme.text
	Row {
		id: row
		anchors.centerIn: parent
		spacing: 6
		Ico { visible: root.icon !== ""; name: root.icon; size: 15; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
		Text { visible: root.text !== ""; text: root.text; color: root.ink; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; pixelSize: root.fontSize; weight: Font.DemiBold } }
	}
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.enabled) root.clicked() }
}
