import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import ".."
import "../controls"

// Screenshots and recordings: the folders they are saved in.
ColumnLayout {
	id: cp
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		Repeater {
			model: [["shot-folder", "Save pictures in", "Pictures", "/Pictures", "screenshots"], ["rec-folder", "Save recordings in", "Screen Recordings", "/Videos/Screen Recordings", "recordings"]]
			SetRow {
				id: place
				required property var modelData
				required property int index
				readonly property string folder: Prefs.opt(modelData[0], "")
				// The capture toolbar writes folders as ~/Desktop.
				readonly property string path: folder === "" ? Quickshell.env("HOME") + modelData[3] : folder.replace(/^~/, Quickshell.env("HOME"))
				first: index === 0; label: modelData[1]
				value: folder === "" ? modelData[2] : folder.split("/").pop()
				WButton { text: "Show in Finder"; onClicked: Shell.run(["wacos-app", "files", place.path]) }
				WButton { visible: place.folder !== ""; text: "Use " + place.modelData[2]; onClicked: Prefs.setOpt(place.modelData[0], "") }
				WButton { text: "Choose…"; onClicked: { pick.key = place.modelData[0]; pick.title = "Choose a folder for " + place.modelData[4]; pick.open() } }
			}
		}
	}
	FolderDialog {
		id: pick
		property string key: "shot-folder"
		onAccepted: Prefs.setOpt(key, decodeURIComponent(String(selectedFolder).replace("file://", "")))
	}
}
