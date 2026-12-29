import QtQuick
import Quickshell
import Quickshell.Wayland

// The window every built-in app uses: dark or light glass with the desktop blurred behind it.
// The window has no separate title bar: the three round buttons sit on the content (on the
// sidebar, where there is one), and the top strip of the window drags it.
FloatingWindow {
	id: win
	default property alias content: body.data
	// As in MacDock: how solid an app window is follows the Clear - Tinted level; "off" makes it solid.
	readonly property real solid: Prefs.appGlass === "off" ? 1 : Prefs.appGlass === "frosted" ? 0.90 : 0.72 + 0.22 * Prefs.glassLevel / 100
	readonly property color bg: Theme.dark ? Qt.rgba(0.11, 0.115, 0.135, solid) : Qt.rgba(0.95, 0.955, 0.965, solid)
	readonly property color side: Theme.dark ? Qt.rgba(1, 1, 1, 0.045) : Qt.rgba(0, 0, 0, 0.04)
	readonly property color card: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.8)
	readonly property color sep: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.09)
	// Height of a plain bar with the window's name, for apps without a sidebar. 0 = the app lays out the top itself
	// and keeps the first 40 px of its left edge clear for the buttons.
	property int head: 0
	// Width of a flat sidebar (SidePanel sets it): the window's own colour starts to its right.
	property real sideCut: 0
	readonly property int lightsWidth: 90
	property bool dimWhenInactive: true
	property bool canMinimise: true
	property bool canZoom: true
	color: "transparent"
	visible: true
	// Apps that run alone quit on close; windows inside the desktop shell set this false and handle shut().
	property bool quitOnClose: true
	signal shut()
	function closeNow() { if (quitOnClose) Qt.quit(); else shut() }
	onClosed: closeNow()
	// Shows the window again after the compositor closed it, to ask about unsaved work. Later, not during the close.
	function reopen() { Qt.callLater(() => { visible = false; visible = true }) }
	BackgroundEffect.blurRegion: Region { item: frame }
	Rectangle {
		id: frame
		anchors.fill: parent
		color: "transparent"
		Rectangle { x: win.sideCut; width: parent.width - x; height: parent.height; color: win.bg }
		// Dragging the top strip moves the window; a double click zooms it. Controls above it take their own clicks.
		MouseArea {
			width: parent.width; height: Math.max(40, win.head)
			onPressed: win.startSystemMove()
			onDoubleClicked: win.maximized = !win.maximized
		}
		Text {
			visible: win.head > 0
			anchors.horizontalCenter: parent.horizontalCenter
			y: (win.head - height) / 2
			text: win.title; color: Theme.text; opacity: 0.86
			font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
		}
		Item { id: body; x: 0; y: win.head; width: parent.width; height: parent.height - win.head }
		TrafficLights {
			id: lights
			// 18 px in from the corner, as everywhere; in a plain header bar they sit on its centre line.
			x: 18; y: win.head > 0 ? Math.max(8, (win.head - d) / 2) : 18
			z: 100
			active: win.activeFocusItem !== null || !win.dimWhenInactive
			zoomed: win.maximized
			canMinimise: win.canMinimise; canZoom: win.canZoom
			onCloseClicked: win.closeNow()
			onMinimiseClicked: win.minimized = true
			onZoomClicked: win.maximized = !win.maximized
		}
	}
}
