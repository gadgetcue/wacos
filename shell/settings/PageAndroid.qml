import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Android Apps.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Android app layer"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
		SetRow {
			label: "Android system"; value: win.facts.waydroidInit === "yes" ? "Ready" : "Not downloaded yet"
			detail: win.facts.waydroidInit === "yes" ? "" : "The Android system is about 1 GB and is downloaded once."
			WButton { visible: win.facts.waydroidInit !== "yes"; text: "Set Up…"; onClicked: Shell.run(["wacos-android", "setup"]) }
		}
		SetRow { label: "Install an app"; detail: "Open an .apk file. It is installed and added to Applications."; }
	}
}
