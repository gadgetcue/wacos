import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import ".."
import "../controls"

// Lock Screen: its own picture, or the desktop's.
ColumnLayout {
	id: lp
	property var win
	spacing: 0
	readonly property string picture: Prefs.opt("lock-picture", "")
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Picture"
			value: lp.picture === "" ? "Same as the desktop" : lp.picture.split("/").pop()
			WButton { visible: lp.picture !== ""; text: "Use the Desktop's"; onClicked: Prefs.setOpt("lock-picture", "") }
			WButton { text: "Choose…"; onClicked: pick.open() }
		}
	}
	FileDialog {
		id: pick
		title: "Choose a picture for the lock screen"; nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp *.bmp)"]
		onAccepted: Prefs.setOpt("lock-picture", decodeURIComponent(String(selectedFile).replace("file://", "")))
	}
}
