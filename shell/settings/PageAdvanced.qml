import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Advanced: the files behind the settings and starting the desktop again.
ColumnLayout {
	property var win
	spacing: 0
	readonly property string config: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/wacos"
	readonly property string data_: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos"
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Settings file"; detail: "settings.json holds every choice made here."; WButton { text: "Show in Finder"; onClicked: Shell.run(["wacos-app", "files", config]) } }
		SetRow { label: "Data folder"; detail: "Notes, reminders and other things the built-in apps keep."; WButton { text: "Show in Finder"; onClicked: Shell.run(["wacos-app", "files", data_]) } }
	}
	SetGroup {
		SetRow { first: true; label: "Restart the desktop"; detail: "Starts the Dock, menu bar and panels again. Your open apps stay open."; SetAsk { text: "Restart Desktop…"; sure: "Restart"; onConfirmed: Quickshell.reload(true) } }
		SetRow { label: "Force an app to quit"; detail: "Click the button, then the window that is stuck."; WButton { text: "Force Quit…"; onClicked: Shell.run(["wacos-forcequit"]) } }
	}
}
