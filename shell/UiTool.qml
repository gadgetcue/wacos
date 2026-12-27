// One round toolbar button with an outline icon; sits inside a UiGroup capsule.
import QtQuick

Rectangle {
	id: tb
	property string icon: ""
	property bool on: false
	property bool enabled: true
	signal clicked()
	width: 32; height: 28; radius: 14
	color: on ? Theme.fillStrong : tm.containsMouse && enabled ? Theme.fill : "transparent"
	opacity: enabled ? 1 : 0.35
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	Ico { anchors.centerIn: parent; name: tb.icon; size: 16; color: Theme.text }
	MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: if (tb.enabled) tb.clicked() }
}
