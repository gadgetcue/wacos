import QtQuick

// One-line text field in a capsule, with a hint and an optional leading icon.
Rectangle {
	id: root
	property alias text: input.text
	property string hint: ""
	property string icon: ""
	property alias input: input
	signal accepted(string text)
	signal edited(string text)
	implicitHeight: 30; implicitWidth: 200
	radius: height / 2
	color: Theme.fill
	border { width: input.activeFocus ? 2 : 0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.7) }
	Ico { id: lead; visible: root.icon !== ""; name: root.icon; size: 14; color: Theme.text2; x: 10; anchors.verticalCenter: parent.verticalCenter }
	TextInput {
		id: input
		anchors { left: parent.left; right: parent.right; leftMargin: root.icon !== "" ? 30 : 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
		color: Theme.text; selectionColor: Theme.accent; selectedTextColor: "#ffffff"
		clip: true; selectByMouse: true
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
		onAccepted: root.accepted(text)
		onTextEdited: root.edited(text)
		Text { visible: input.text === "" && !input.inputMethodComposing; text: root.hint; color: Theme.text2; opacity: 0.8; font: input.font }
	}
}
