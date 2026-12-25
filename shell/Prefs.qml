pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The person's choices, kept in ~/.config/wacos/settings.json.
Singleton {
	id: root
	property alias dark: store.dark
	property alias accent: store.accent
	property alias dockIcon: store.dockIcon
	property alias magnify: store.magnify
	property alias showWidgets: store.showWidgets
	property alias showIsland: store.showIsland
	property alias wallpaper: store.wallpaper
	property alias glassTint: store.glassTint
	property alias pinned: store.pinned

	FileView {
		path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/wacos/settings.json"
		blockLoading: true
		printErrors: false
		watchChanges: true
		onFileChanged: reload()
		onAdapterUpdated: writeAdapter()
		JsonAdapter {
			id: store
			property bool dark: true
			property string accent: "#3b8dff"
			property int dockIcon: 50
			property bool magnify: true
			property bool showWidgets: true
			property bool showIsland: true
			property string wallpaper: ""
			property real glassTint: 0.62
			property list<string> pinned: ["org.kde.dolphin", "org.gnome.Epiphany", "org.wacos.Settings", "org.kde.konsole", "org.kde.kwrite", "org.kde.gwenview"]
		}
	}
}
