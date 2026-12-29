import QtQuick

// A one-line text field on the Island.
Rectangle {
	id: f
	property alias text: input.text
	property string hint: ""
	property string icon: ""
	property bool secret: false
	signal accepted(string text)
	signal edited(string text)
	function focusNow() { input.forceActiveFocus() }
	implicitHeight: 32
	radius: height / 2
	color: Qt.rgba(1, 1, 1, input.activeFocus ? 0.18 : 0.12)
	Ico { id: ic; visible: f.icon !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; name: f.icon; size: 15; color: Qt.rgba(1, 1, 1, 0.6) }
	IslandText { visible: input.text === ""; anchors.fill: input; verticalAlignment: Text.AlignVCenter; text: f.hint; dim: true }
	TextInput {
		id: input
		anchors { fill: parent; leftMargin: f.icon !== "" ? 32 : 14; rightMargin: 14 }
		verticalAlignment: TextInput.AlignVCenter
		clip: true; selectByMouse: true
		echoMode: f.secret ? TextInput.Password : TextInput.Normal
		color: "#ffffff"; selectionColor: Theme.accent
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
		onAccepted: f.accepted(text)
		onTextEdited: f.edited(text)
	}
}
