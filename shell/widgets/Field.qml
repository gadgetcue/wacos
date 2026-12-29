import QtQuick
import ".."

// A one-line text field on a widget's large view: a faint capsule with a hint; Return sends the text.
Rectangle {
	id: field
	property string hint: ""
	property alias text: input.text
	property bool keep: false        // keep the text after Return
	signal accepted(string text)
	signal typed(string text)
	height: 36; radius: height / 2
	color: Qt.rgba(1, 1, 1, input.activeFocus ? 0.16 : 0.1)
	function take() { input.forceActiveFocus() }
	T { visible: input.text === ""; x: 14; width: parent.width - 28; height: parent.height; px: 13.5; color: WidgetStore.dim; text: field.hint }
	TextInput {
		id: input
		x: 14; width: parent.width - 28; height: parent.height; clip: true
		verticalAlignment: TextInput.AlignVCenter
		color: WidgetStore.ink; selectionColor: "#0a84ff"; selectedTextColor: "#ffffff"
		font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
		onTextEdited: field.typed(text)
		onAccepted: { field.accepted(text); if (!field.keep) text = "" }
	}
	MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.IBeamCursor }
}
