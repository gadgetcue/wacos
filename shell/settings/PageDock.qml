import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Desktop & Dock: the rows kept in the shell's own settings.
ColumnLayout {
	property var win
	id: dk
	spacing: 0
	// A website in the Dock is a launcher of its own that opens the page like an app.
	function addSite(address) {
		let url = address.trim()
		if (url === "" || /\s/.test(url)) return
		if (!/^https?:\/\//i.test(url)) url = "https://" + url
		const host = url.replace(/^https?:\/\//i, "").replace(/^www\./, "").split(/[\/?#:]/)[0].replace(/[^A-Za-z0-9.-]/g, "")
		if (!host) return
		const id = "org.wacos.site." + host
		Quickshell.execDetached(["sh", "-c", "d=\"$HOME/.local/share/applications\"; mkdir -p \"$d\"; printf '[Desktop Entry]\\nType=Application\\nName=%s\\nExec=wacos-app web --app \"%s\"\\nIcon=wacos-web\\nStartupWMClass=%s\\n' \"$1\" \"$2\" \"$3\" > \"$d/$3.desktop\"", "sh", host, url.replace(/["'`\\$%]/g, c => encodeURIComponent(c).replace(/%/g, "%%")), id])
		if (Prefs.pinned.indexOf(id) < 0) Prefs.pinned = Array.from(Prefs.pinned).concat([id])
		site.text = ""
	}
	SetGroup {
		atTop: true
		title: ""
		SetRow { first: true; label: "Dock size"; WSlider { value: (Prefs.dockIcon - 32) / 64; onMoved: v => Prefs.dockIcon = Math.round(32 + v * 64) } }
		SetRow { label: "Magnification"; WSwitch { on: Prefs.magnify; onToggled: v => Prefs.magnify = v } }
	}
	SetGroup {
		title: "Add to the Dock"
		note: "To keep an app in the Dock, open it, right-click its icon and choose Keep in Dock. To take a folder or website out, right-click it in the Dock."
		SetRow { first: true; label: "Folder"; WButton { text: "Choose…"; onClicked: dk.win.files.pickFolder(path => Shell.listSet("dock-stacks", path, true)) } }
		SetRow {
			label: "Website"
			WField { id: site; placeholder: "example.com"; onAccepted: dk.addSite(text) }
			WButton { text: "Add"; onClicked: dk.addSite(site.text) }
		}
	}
	SetGroup {
		title: "Desktop"
		SetRow { first: true; label: "Show widgets on the desktop"; WSwitch { on: Prefs.showWidgets; onToggled: v => Prefs.showWidgets = v } }
		SetRow { label: "Dynamic Island at the top of the screen"; WSwitch { on: Prefs.showIsland; onToggled: v => Prefs.showIsland = v } }
	}
}
