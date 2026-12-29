import QtQuick
import Quickshell

// A round button on the Island: an icon, or a short label, on a faint white disc that brightens under the pointer.
Rectangle {
	id: b
	property string icon: ""
	property string label: ""
	property real size: 30
	property color tint: "#ffffff"
	property bool lit: false                 // a switch that is on
	property bool quiet: false               // no disc until hovered
	property bool filled: false
	property color wash: "#ffffff"           // the disc's colour: Start is green, Stop red
	signal clicked()
	implicitWidth: label !== "" ? Math.max(size, text.implicitWidth + 22) : size
	implicitHeight: size
	width: implicitWidth; height: implicitHeight
	radius: height / 2
	color: lit ? Qt.alpha(Theme.accent, area.pressed ? 0.8 : 1) : Qt.alpha(wash, area.pressed ? 0.36 : area.containsMouse ? 0.30 : quiet ? 0 : 0.20)
	scale: area.pressed ? 0.94 : 1
	Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	Ico { visible: b.icon !== ""; anchors.centerIn: parent; name: b.icon; size: Math.round(b.size * 0.56); color: b.tint; filled: b.filled }
	Text { id: text; visible: b.label !== ""; anchors.centerIn: parent; text: b.label; color: b.tint; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
	MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}
