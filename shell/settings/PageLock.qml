import QtQuick
import QtQuick.Layouts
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
			WButton { text: "Choose…"; onClicked: lp.win.files.open(["jpg", "jpeg", "png", "webp", "bmp"], path => Prefs.setOpt("lock-picture", path)) }
		}
	}
}
