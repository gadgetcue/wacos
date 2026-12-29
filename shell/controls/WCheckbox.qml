import QtQuick
import ".."

// A checkbox with an optional label after it: a rounded square that fills with the accent colour and draws its tick.
// "mixed" shows a dash, for a box that stands for a group of which only some are on.
Item {
	id: cb
	property bool checked: false
	property bool mixed: false
	property string text: ""
	signal toggled(bool value)
	implicitWidth: box.width + (label.visible ? 7 + label.implicitWidth : 0)
	implicitHeight: Math.max(18, label.implicitHeight)
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43
	readonly property bool lit: checked || mixed

	Rectangle {
		id: box
		width: 16; height: 16; radius: 4.5
		anchors.verticalCenter: parent.verticalCenter
		color: cb.lit ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.11) : "#ffffff")
		border { width: cb.lit ? 0 : 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(0, 0, 0, 0.24) }
		scale: ma.pressed ? 0.9 : 1
		Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		Behavior on color { ColorAnimation { duration: Theme.fast } }
		Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.rgba(0, 0, 0, 0.16); visible: ma.pressed }
		Ico {
			anchors.centerIn: parent
			name: cb.mixed && !cb.checked ? "minus" : "check"; size: 13; stroke: 2.6; color: "#ffffff"
			opacity: cb.lit ? 1 : 0
			scale: cb.lit ? 1 : 0.6
			Behavior on opacity { NumberAnimation { duration: Theme.fast } }
			Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		}
		Rectangle { visible: cb.activeFocus; anchors { fill: parent; margins: -3 } radius: 7; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, 0.7) } }
	}
	Text {
		id: label
		visible: cb.text.length > 0
		anchors { left: box.right; leftMargin: 7; verticalCenter: parent.verticalCenter }
		text: cb.text; color: Theme.text
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
	}
	MouseArea { id: ma; anchors { fill: parent; margins: -4 } onClicked: { cb.toggled(!cb.checked) } }
	Keys.onSpacePressed: cb.toggled(!cb.checked)
}
