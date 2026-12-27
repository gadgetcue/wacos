import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Focus.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Do Not Disturb"
			detail: "Notifications are kept but no banners are shown."
			WSwitch { on: Shell.doNotDisturb; onToggled: v => Shell.doNotDisturb = v }
		}
	}
}
