import QtQuick
import Quickshell
import "settings"

// The backdrop of an app's sidebar, the same as in Settings. macOS 27 look: flat, edge to edge, with a hairline.
// macOS 26 look: a floating rounded panel. Put it in the item that holds the sidebar, from the window's top left.
Item {
	id: panel
	anchors.fill: parent
	z: -1
	// The window does not paint under a flat sidebar, so the desktop shows through it as it does in Settings.
	readonly property var window: panel.QsWindow.window
	Binding {
		when: !!panel.window && panel.window.sideCut !== undefined
		target: panel.window; property: "sideCut"
		value: SetUi.golden && panel.visible && panel.parent ? Math.max(0, panel.parent.x + panel.parent.width) : 0
	}
	Rectangle { visible: SetUi.golden; anchors.fill: parent; color: SetUi.side }
	Rectangle { visible: SetUi.golden; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: SetUi.divider }
	Rectangle {
		visible: !SetUi.golden
		anchors { fill: parent; margins: 8 }
		radius: 14
		color: Theme.dark ? Qt.rgba(1, 1, 1, 0.045) : Qt.rgba(1, 1, 1, 0.6)
		border { width: 1; color: Theme.dark ? "#4e4e52" : "#d6d6dc" }
	}
}
