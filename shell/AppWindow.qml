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
	readonly property int lightsWidth: 82
	// Centre line of the three buttons when the app lays out its own top; a toolbar of another height sets it to its own centre.
	property real lightsY: 28
	color: "transparent"
	visible: true
	// Apps that run alone quit on close; windows inside the desktop shell set this false and handle shut().
	property bool quitOnClose: true
	signal shut()
	function closeNow() { if (quitOnClose) Qt.quit(); else shut() }
	onClosed: closeNow()
	BackgroundEffect.blurRegion: Region { item: frame }
	Rectangle {
		id: frame
		anchors.fill: parent
		color: win.bg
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
			font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
		}
		Item { id: body; x: 0; y: win.head; width: parent.width; height: parent.height - win.head }
		Row {
			id: lights
			// Sized as on macOS 27: 14 px buttons, 9 px apart, centred 28 px below the window's top edge.
			x: win.head > 0 ? 14 : 22; y: win.head > 0 ? (win.head - 14) / 2 : win.lightsY - 7
			spacing: 9
			z: 100
			HoverHandler { id: over }
			Repeater {
				model: [["#ff5f57", "x"], ["#febc2e", "minus"], ["#28c840", "zoom"]]
				Rectangle {
					id: dot
					required property var modelData
					required property int index
					width: 14; height: 14; radius: 7
					color: modelData[0]
					border { width: 0.5; color: Qt.rgba(0, 0, 0, 0.18) }
					Ico { visible: over.hovered; anchors.centerIn: parent; name: dot.modelData[1]; size: 9; stroke: dot.index === 2 ? 1 : 3; filled: dot.index === 2; color: Qt.rgba(0, 0, 0, 0.6) }
					MouseArea {
						anchors { fill: parent; margins: -2 }
						onClicked: { if (dot.index === 0) win.closeNow(); else if (dot.index === 1) win.minimized = true; else win.maximized = !win.maximized }
					}
				}
			}
		}
	}
}
