import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Mac Apps.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Mac app layer"; value: win.facts.darling ? "Installed (" + win.facts.darling + ")" : "Not installed" }
		SetRow { label: "Install an app"; detail: "Open a .dmg file and drag the app to Applications, as on a Mac. It then appears in Applications and Spotlight."; WButton { text: "Open Applications Folder"; onClicked: Shell.run(["wacos-open", "--mac-applications"]) } }
		SetRow { label: "Refresh the list of installed Mac apps"; WButton { text: "Refresh"; onClicked: Shell.run(["wacos-mac", "sync"]) } }
		SetRow { label: "Keep Mac apps ready"; detail: "Starts the Mac app layer quietly after you sign in, so the first Mac app opens faster. Uses some memory while no Mac app is open."; WSwitch { on: Prefs.opt("mac-keep-ready", true); onToggled: v => { Prefs.setOpt("mac-keep-ready", v); if (v) Shell.run(["wacos-mac", "warm"]) } } }
	}
	SetNote { text: "Apps made for Intel Macs run directly. Apps made only for Apple silicon are translated, which is slower. Some apps do not run yet." }
}
