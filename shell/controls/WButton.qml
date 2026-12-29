import QtQuick
import ".."

// A push button: a capsule that lights under the pointer, darkens while held and acts on release inside it.
// primary: the accent-coloured default action.   destructive: red text.
Rectangle {
	id: b
	property string text: ""
	property bool primary: false
	property bool destructive: false
	signal clicked()
	implicitWidth: label.implicitWidth + 26
	implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	radius: height / 2
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43
	color: primary ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, ma.containsMouse ? 0.19 : 0.11) : Qt.rgba(0, 0, 0, ma.containsMouse ? 0.14 : 0.086))
	Behavior on color { ColorAnimation { duration: Theme.fast } }
	// the press light every button shares: a plain wash that fades out over 300 ms after release
	Rectangle {
		anchors.fill: parent; radius: parent.radius
		color: Theme.dark || b.primary ? "#ffffff" : "#000000"
		opacity: ma.pressed && ma.containsMouse ? 0.22 : 0
		Behavior on opacity { enabled: !ma.pressed; NumberAnimation { duration: Theme.motion ? 300 : 0; easing.type: Easing.OutQuad } }
	}
	Text {
		id: label
		anchors.centerIn: parent
		text: b.text
		color: b.primary ? Theme.accentText : (b.destructive ? "#ff453a" : Theme.text)
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
	}
	Rectangle { visible: b.activeFocus; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, 0.7) } }
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
	Keys.onSpacePressed: b.clicked()
	Keys.onReturnPressed: b.clicked()
}
