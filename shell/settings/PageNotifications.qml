import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Notifications.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Waiting notifications"; value: String(Shell.notifications.length)
			WButton { text: "Clear All"; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
		}
	}
}
