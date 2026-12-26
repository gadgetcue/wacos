import QtQuick

// A round button of the Web app's toolbar and panels.
Rectangle {
	id: tool
	property string icon
	property bool dim: false
	property bool on: false
	property bool plain: false       // no fill until the pointer is over it
	property color tint: Theme.text
	property real size: 34
	property real glyph: 17
	property bool spin: false
	property string tip: ""           // what the button does, shown when the pointer rests on it
	signal clicked(var mouse)
	signal held()
	width: size; height: size; radius: size / 2
	color: on ? Theme.accent : tma.pressed && !dim ? Theme.fillStrong : tma.containsMouse && !dim ? Theme.fillStrong : plain ? "transparent" : Theme.fill
	opacity: dim ? 0.35 : 1
	scale: tma.pressed && !dim ? 0.94 : 1
	Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	WIco {
		anchors.centerIn: parent; name: tool.icon; size: tool.glyph; color: tool.on ? "#ffffff" : tool.tint
		RotationAnimation on rotation { running: tool.spin; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
	}
	Timer { id: rest; interval: 700; running: tma.containsMouse && tool.tip !== "" && !tma.pressed }
	Rectangle {
		visible: tool.tip !== "" && tma.containsMouse && !rest.running && !tma.pressed
		anchors { top: parent.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter }
		width: tipText.implicitWidth + 16; height: 22; radius: 11; z: 900
		color: Theme.dark ? Qt.rgba(0.2, 0.205, 0.23, 0.98) : Qt.rgba(0.98, 0.98, 0.99, 0.98); border { width: 1; color: Theme.line }
		Text { id: tipText; anchors.centerIn: parent; text: tool.tip; color: Theme.text; font { family: Theme.font; pixelSize: 11 } }
	}
	MouseArea {
		id: tma; anchors.fill: parent; hoverEnabled: true
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		onClicked: m => { if (!tool.dim) tool.clicked(m) }
		onPressAndHold: if (!tool.dim) tool.held()
	}
}
