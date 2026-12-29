import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Widgets

// An application icon in the WacOS style: every app sits on a rounded tile of the same shape.
// - Apps that come with WacOS get their own tile (colour + outline symbol).
// - Mac apps already bring a tile-shaped icon, so theirs is shown as it is.
// - Any other app's icon is placed on a neutral tile.
Item {
	id: root
	property string icon: ""
	property real size: 48
	// Size the drawing is prepared at. Give the largest size when "size" is animated (Dock magnification), so the
	// picture is prepared once instead of on every frame.
	property real renderSize: size
	implicitWidth: size
	implicitHeight: size

	// icon name -> drawing in assets/icons
	readonly property var own: ({
		"org.kde.dolphin": "files", "wacos-files": "files", "system-file-manager": "files",
		"org.gnome.Epiphany": "web", "web-browser": "web", "wacos-web": "web",
		"preferences-system": "settings", "utilities-terminal": "term",
		"kwrite": "pen", "kate": "code", "gwenview": "photos", "ark": "archive",
		"waydroid": "android", "winetricks": "win", "wine": "win",
		"system-software-install": "store", "calamares": "down",
		"wacos-app-textedit": "pen", "wacos-app-chess": "games", "wacos-app-windows": "win",
		"wacos-apps": "apps", "wacos-down": "down", "wacos-settings": "settings", "wacos-trash": "trash", "user-trash": "trash",
		"wacos-notes": "notes", "wacos-calc": "calc", "wacos-cal": "cal", "wacos-remind": "remind",
		"wacos-activity": "activity", "wacos-clock": "clock", "wacos-music": "music",
		"wacos-textedit": "textedit", "wacos-preview": "preview", "wacos-voicememos": "voicememos", "wacos-terminal": "terminal", "wacos-pcmanager": "pcmanager", "wacos-sheets": "sheets", "wacos-stickies": "stickies", "wacos-emoji": "emoji", "wacos-teleprompter": "teleprompter", "wacos-fileshare": "fileshare", "wacos-phone": "phone", "wacos-weather": "weather"
	})
	readonly property bool tileShaped: icon.startsWith("wacos-mac-") || icon.startsWith("/")
	// Every other "wacos-name" has its drawing under the same name.
	// Settings > Desktop & Dock > App Icons can keep other apps' own icons.
	readonly property bool original: !!own[icon] && !icon.startsWith("wacos-") && Prefs.opt("original-icons", false) === true
	readonly property string mine: original ? "" : own[icon] || (!tileShaped && icon.startsWith("wacos-") ? icon.slice(6) : "")
	readonly property real inset: size * 0.06
	// The person's own picture for this app, if they gave one; it brings its own shape and shadow.
	readonly property string theirs: tileShaped ? "" : IconFiles.find(mine)

	// Soft shadow under the tile.
	Rectangle {
		visible: !root.tileShaped && !root.theirs && !root.original
		x: root.inset; y: root.inset + root.size * 0.035
		width: root.size - 2 * root.inset; height: width
		radius: width * 0.26
		color: Qt.rgba(0, 0, 0, 0.22)
	}

	// Our own drawing, or a neutral tile under icons that are not tile-shaped.
	Image {
		visible: !root.tileShaped && !root.original
		// Mac icon pictures leave a tenth of their width empty all round, so they are drawn a little larger.
		anchors { fill: parent; margins: root.theirs ? -root.size * 0.04 : root.inset }
		source: root.theirs || Qt.resolvedUrl("assets/icons/wacos-" + (root.mine || "plain") + ".svg")
		sourceSize: Qt.size(Math.max(64, Math.round(root.renderSize * 2)), Math.max(64, Math.round(root.renderSize * 2)))
		smooth: true; mipmap: true; asynchronous: false
	}

	IconImage {
		visible: root.mine === "" && !root.theirs
		anchors.centerIn: parent
		implicitSize: root.tileShaped ? root.size : root.original ? root.size * 0.86 : root.size * 0.62
		source: root.icon.startsWith("/") ? Paths.url(root.icon)
			: Quickshell.iconPath(root.icon || "application-x-executable", "application-x-executable")
		asynchronous: true
		mipmap: true
	}
}
