import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import ".."
import "../controls"

// Screenshots: the folder they are saved in.
ColumnLayout {
	id: cp
	property var win
	spacing: 0
	readonly property string folder: Prefs.opt("shot-folder", "")
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Save pictures in"
			value: cp.folder === "" ? "Pictures" : cp.folder.split("/").pop()
			WButton { text: "Show in Finder"; onClicked: Shell.run(["wacos-app", "files", cp.folder === "" ? Quickshell.env("HOME") + "/Pictures" : cp.folder]) }
			WButton { visible: cp.folder !== ""; text: "Use Pictures"; onClicked: Prefs.setOpt("shot-folder", "") }
			WButton { text: "Choose…"; onClicked: pick.open() }
		}
	}
	FolderDialog {
		id: pick
		title: "Choose a folder for screenshots"
		onAccepted: Prefs.setOpt("shot-folder", decodeURIComponent(String(selectedFolder).replace("file://", "")))
	}
}
