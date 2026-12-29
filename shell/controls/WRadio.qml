import QtQuick
import ".."

// One radio button with an optional label after it. The owner keeps "checked" true on exactly one of a set and
// reacts to chosen().
Item {
	id: rb
	property bool checked: false
	property string text: ""
	signal chosen()
	implicitWidth: dot.width + (label.visible ? 7 + label.implicitWidth : 0)
	implicitHeight: Math.max(18, label.implicitHeight)
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43

	Rectangle {
		id: dot
		width: 16; height: 16; radius: 8
		anchors.verticalCenter: parent.verticalCenter
		color: rb.checked ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.11) : "#ffffff")
		border { width: rb.checked ? 0 : 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(0, 0, 0, 0.24) }
		Behavior on color { ColorAnimation { duration: Theme.fast } }
		Rectangle { anchors.fill: parent; radius: 8; color: Qt.rgba(0, 0, 0, 0.16); visible: ma.pressed }
		Rectangle {
			anchors.centerIn: parent
			width: 6; height: 6; radius: 3; color: "#ffffff"
			scale: rb.checked ? (ma.pressed ? 0.8 : 1) : 0.3
			opacity: rb.checked ? 1 : 0
			Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			Behavior on opacity { NumberAnimation { duration: Theme.fast } }
		}
		Rectangle { visible: rb.activeFocus; anchors { fill: parent; margins: -3 } radius: 11; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, 0.7) } }
	}
	Text {
		id: label
		visible: rb.text.length > 0
		anchors { left: dot.right; leftMargin: 7; verticalCenter: parent.verticalCenter }
		text: rb.text; color: Theme.text
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
	}
	MouseArea { id: ma; anchors { fill: parent; margins: -4 } onClicked: { if (!rb.checked) rb.chosen() } }
	Keys.onSpacePressed: if (!rb.checked) rb.chosen()
}
