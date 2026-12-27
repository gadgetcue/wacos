import QtQuick
import ".."
import "../controls"

// A button for something that cannot be undone: the first press asks, the second does it.
Row {
	id: ask
	property string text: "Delete…"
	property string sure: "Delete"
	property bool asking: false
	signal confirmed()
	spacing: 8
	anchors.verticalCenter: parent ? parent.verticalCenter : undefined
	WButton { visible: !ask.asking; text: ask.text; destructive: true; onClicked: ask.asking = true }
	WButton { visible: ask.asking; text: "Cancel"; onClicked: ask.asking = false }
	WButton { visible: ask.asking; text: ask.sure; destructive: true; onClicked: { ask.asking = false; ask.confirmed() } }
	Timer { interval: 8000; running: ask.asking; onTriggered: ask.asking = false }
}
