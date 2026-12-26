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
	property alias glassRim: store.glassRim
	property alias glassLevel: store.glassLevel
	property alias glassBend: store.glassBend
	property alias glassLiquid: store.glassLiquid
	property alias glassGrain: store.glassGrain
	property alias appGlass: store.appGlass
	property alias nightLight: store.nightLight
	property alias weatherCity: store.weatherCity
	property alias reduceMotion: store.reduceMotion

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
			property bool glassRim: true
			property int glassLevel: 20      // 0 clear .. 100 tinted
			property int glassBend: 60       // edge bending, 0..100
			property bool glassLiquid: true  // false = flat frosted glass
			property bool glassGrain: true
			property string appGlass: "liquid" // liquid, frosted or off
			property bool nightLight: false
			property bool reduceMotion: false // true = no movement, changes appear at once
			property string weatherCity: ""   // empty = the city of the time zone
			property list<string> pinned: ["org.wacos.Files", "org.wacos.Web", "org.wacos.Settings", "org.kde.konsole", "org.kde.kwrite", "org.kde.gwenview"]
		}
	}
}
