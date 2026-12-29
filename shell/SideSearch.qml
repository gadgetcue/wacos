import QtQuick
import "settings"

// The search field at the top of a sidebar, the same as in Settings. Place it with y only.
Rectangle {
	id: root
	property alias text: input.text
	property alias input: input
	property string hint: "Search"
	signal edited(string text)
	signal accepted(string text)
	x: SetUi.golden ? 10 : 18; y: 52
	width: parent ? parent.width - 2 * x : 200; height: 34; radius: 17
	color: SetUi.searchFill
	border { width: input.activeFocus ? 2 : 1; color: input.activeFocus ? Qt.alpha(Theme.accent, 0.8) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.07)) }
	Ico { id: lens; name: "search"; size: 16; stroke: 2; color: SetUi.dim; x: 11; anchors.verticalCenter: parent.verticalCenter }
	TextInput {
		id: input
		anchors { left: lens.right; leftMargin: 7; right: clear.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
		color: SetUi.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
		selectionColor: Theme.highlight; selectedTextColor: SetUi.text
		clip: true; selectByMouse: true
		onTextEdited: root.edited(text)
		onAccepted: root.accepted(text)
		Keys.onEscapePressed: { text = ""; root.edited(""); focus = false }
		Text { visible: parent.text === ""; text: root.hint; color: SetUi.dim; font: parent.font }
	}
	Rectangle {
		id: clear
		visible: input.text.length > 0
		anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
		width: 16; height: 16; radius: 8; color: SetUi.chevron
		Ico { anchors.centerIn: parent; name: "x"; size: 9; stroke: 3.6; color: Theme.dark ? "#1d1d1d" : "#ffffff" }
		MouseArea { anchors { fill: parent; margins: -5 } onClicked: { input.text = ""; root.edited("") } }
	}
}
