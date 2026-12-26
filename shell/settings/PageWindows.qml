import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Windows Apps.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Windows app layer"; value: win.facts.wine || "Not installed" }
		SetRow { label: "Install an app"; detail: "Open a .exe or .msi file. It is installed and added to Applications."; }
		SetRow { label: "Windows settings"; WButton { text: "Open"; onClicked: Shell.run(["winecfg"]) } }
	}
}
