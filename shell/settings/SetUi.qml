pragma Singleton
import Quickshell
import QtQuick
import ".."

// Colours and measurements of System Settings. Two looks, as in MacDock: "golden" (macOS 27: a flat, edge-to-edge
// sidebar with a hairline, the default) and "tahoe" (macOS 26: a floating sidebar panel). Chosen in Appearance.
Singleton {
	readonly property bool golden: Prefs.opt("settings-style", "golden") !== "tahoe"
	readonly property bool dark: Theme.dark
	// How solid the window is; the sidebar lets more of the desktop through than the page.
	readonly property bool solid: Prefs.appGlass === "off" || Theme.contrast
	readonly property real pageAlpha: solid ? 1 : 0.94
	readonly property real sideAlpha: solid ? 1 : 0.72
	readonly property color content: dark ? (golden ? Qt.rgba(0.114, 0.114, 0.114, pageAlpha) : Qt.rgba(0.145, 0.145, 0.153, pageAlpha)) : Qt.rgba(0.965, 0.965, 0.970, pageAlpha)
	readonly property color side: dark ? (golden ? Qt.rgba(0.133, 0.133, 0.133, sideAlpha) : Qt.rgba(0.145, 0.145, 0.153, sideAlpha)) : (golden ? Qt.rgba(0.925, 0.925, 0.930, sideAlpha) : Qt.rgba(0.965, 0.965, 0.976, sideAlpha))
	readonly property color bar: dark ? Qt.rgba(1, 1, 1, 0.03) : Qt.rgba(1, 1, 1, 0.5)
	readonly property color card: dark ? Qt.rgba(1, 1, 1, golden ? 0.036 : 0.045) : "#ffffff"
	readonly property color cardLine: Theme.contrast ? Theme.line : dark ? Qt.rgba(1, 1, 1, 0.055) : (golden ? "#e8e8ea" : "#dadae0")
	readonly property color rowLine: Theme.contrast ? Theme.line : dark ? Qt.rgba(1, 1, 1, 0.072) : "#e6e6e8"
	readonly property color divider: Theme.contrast ? Theme.line : dark ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(0, 0, 0, 0.11)
	readonly property color text: Theme.contrast ? Theme.text : dark ? (golden ? "#dedede" : "#ececf0") : "#1e1e20"
	readonly property color dim: Theme.contrast ? Theme.text2 : dark ? "#98989c" : "#6e6e73"
	readonly property color chevron: Theme.contrast ? Theme.text2 : dark ? "#78787a" : "#a0a0aa"
	readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.086) : Qt.rgba(0, 0, 0, 0.055)
	readonly property color searchFill: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.62)

	readonly property int sideW: 285
	readonly property int topH: 60
	readonly property int margin: 20      // left and right of the cards
	readonly property int rowH: 50
	readonly property int radius: 12
	readonly property int gap: 17         // between two cards
	readonly property int sideRow: 43

	readonly property int body: Math.round(14 * Theme.textScale)
	readonly property int second: Math.round(13 * Theme.textScale)
	readonly property int caption: Math.round(12 * Theme.textScale)
	readonly property int heading: Math.round(15 * Theme.textScale)
}
