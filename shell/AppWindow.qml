import QtQuick
import Quickshell
import Quickshell.Wayland

// The window every built-in app uses: dark or light glass with the desktop blurred behind it.
FloatingWindow {
	id: win
	default property alias content: body.data
	// As in MacDock: how solid an app window is follows the Clear - Tinted level; "off" makes it solid.
	readonly property real solid: Prefs.appGlass === "off" ? 1 : Prefs.appGlass === "frosted" ? 0.90 : 0.72 + 0.22 * Prefs.glassLevel / 100
	readonly property color bg: Theme.dark ? Qt.rgba(0.11, 0.115, 0.135, solid) : Qt.rgba(0.95, 0.955, 0.965, solid)
	readonly property color side: Theme.dark ? Qt.rgba(1, 1, 1, 0.045) : Qt.rgba(0, 0, 0, 0.04)
	readonly property color card: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.8)
	readonly property color sep: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.09)
	color: "transparent"
	visible: true
	onClosed: Qt.quit()
	BackgroundEffect.blurRegion: Region { item: body }
	Rectangle { id: body; anchors.fill: parent; color: win.bg }
}
