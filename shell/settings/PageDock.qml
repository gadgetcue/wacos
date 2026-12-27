import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Desktop & Dock: the rows kept in the shell's own settings.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		title: ""
		SetRow { first: true; label: "Dock size"; WSlider { value: (Prefs.dockIcon - 32) / 64; onMoved: v => Prefs.dockIcon = Math.round(32 + v * 64) } }
		SetRow { label: "Magnification"; WSwitch { on: Prefs.magnify; onToggled: v => Prefs.magnify = v } }
	}
	SetGroup {
		title: "Desktop"
		SetRow { first: true; label: "Show widgets on the desktop"; WSwitch { on: Prefs.showWidgets; onToggled: v => Prefs.showWidgets = v } }
		SetRow { label: "Show what is playing at the top of the screen"; WSwitch { on: Prefs.showIsland; onToggled: v => Prefs.showIsland = v } }
	}
}
