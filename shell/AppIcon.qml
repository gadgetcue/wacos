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
	implicitWidth: size
	implicitHeight: size

	// icon name -> [symbol, top colour, bottom colour]
	readonly property var own: ({
		"org.kde.dolphin": ["files", "#55b4ff", "#1668e8"], "system-file-manager": ["files", "#55b4ff", "#1668e8"],
		"org.gnome.Epiphany": ["web", "#5ed1ff", "#0a7bf0"], "web-browser": ["web", "#5ed1ff", "#0a7bf0"],
		"preferences-system": ["settings", "#a9aeb9", "#5d6372"],
		"utilities-terminal": ["term", "#454853", "#16171b"],
		"kwrite": ["notes", "#ffe27a", "#ffb100"], "kate": ["code", "#b79cff", "#6b46e5"],
		"gwenview": ["photos", "#ff9f6b", "#ff3d77"], "ark": ["doc", "#d9b78c", "#a8774a"],
		"waydroid": ["android", "#6fe39a", "#17a34a"], "winetricks": ["win", "#6cc4ff", "#1f6fe0"],
		"system-software-install": ["down", "#55b4ff", "#1668e8"], "calamares": ["down", "#55b4ff", "#1668e8"],
		"wacos-app-textedit": ["pen", "#74e3d3", "#12998f"], "wacos-app-chess": ["games", "#8d8f9c", "#3c3e49"],
		"wacos-app-windows": ["win", "#6cc4ff", "#1f6fe0"]
	})
	readonly property var mine: own[icon] || null
	readonly property bool tileShaped: icon.startsWith("wacos-mac-") || icon.startsWith("/")
	readonly property real inset: size * 0.06
	readonly property real corner: (size - 2 * inset) * 0.235

	// Our own tile.
	Rectangle {
		visible: root.mine !== null
		anchors { fill: parent; margins: root.inset }
		radius: root.corner
		gradient: Gradient {
			GradientStop { position: 0; color: root.mine ? root.mine[1] : "#ffffff" }
			GradientStop { position: 1; color: root.mine ? root.mine[2] : "#ffffff" }
		}
		border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.28)
		Ico { anchors.centerIn: parent; name: root.mine ? root.mine[0] : ""; color: "#ffffff"; size: parent.width * 0.56; stroke: 1.6 }
	}

	// Neutral tile under icons that are not tile-shaped.
	Rectangle {
		visible: root.mine === null && !root.tileShaped
		anchors { fill: parent; margins: root.inset }
		radius: root.corner
		gradient: Gradient {
			GradientStop { position: 0; color: "#ffffff" }
			GradientStop { position: 1; color: "#dfe1e8" }
		}
		border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.10)
	}

	IconImage {
		visible: root.mine === null
		anchors.centerIn: parent
		implicitSize: root.tileShaped ? root.size : root.size * 0.62
		source: root.icon.startsWith("/") ? "file://" + root.icon
			: Quickshell.iconPath(root.icon || "application-x-executable", "application-x-executable")
		asynchronous: true
		mipmap: true
	}
}
