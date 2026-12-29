import QtQuick
import ".."

// A text field: a rounded, hairline-bordered box that gets a 2 px accent ring while it has the keyboard.
Rectangle {
	id: f
	property alias text: input.text
	property alias input: input
	property string placeholder: ""
	property bool secret: false
	signal accepted()
	signal edited()        // typing finished (Return, or the field lost the keyboard)
	implicitWidth: 220; implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	radius: 7
	color: Theme.dark ? Qt.rgba(0, 0, 0, 0.22) : "#ffffff"
	border { width: input.activeFocus ? 2 : 1; color: input.activeFocus ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(0, 0, 0, 0.16)) }
	opacity: enabled ? 1 : 0.43
	TextInput {
		id: input
		anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
		verticalAlignment: TextInput.AlignVCenter
		clip: true; selectByMouse: true
		echoMode: f.secret ? TextInput.Password : TextInput.Normal
		color: Theme.text; selectionColor: Theme.highlight; selectedTextColor: Theme.text
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
		onAccepted: f.accepted()
		onEditingFinished: f.edited()
		Text { visible: !parent.text && !parent.preeditText; anchors.verticalCenter: parent.verticalCenter; text: f.placeholder; color: Theme.text2; opacity: 0.7; font: parent.font }
	}
	MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; acceptedButtons: Qt.NoButton }
}
