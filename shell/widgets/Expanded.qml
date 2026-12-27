import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".."
import "../lib/Widgets.js" as W

// A widget's large view, after MacDock's DeskExpand: the tile grows on a soft spring into a 520x560 glass panel,
// its content follows, a shadow lifts and settles; a click anywhere else or Esc runs it back to the same place.
PanelWindow {
	id: win
	readonly property bool open: WidgetStore.expanded !== ""
	property string wid: ""
	property rect from: Qt.rect(0, 0, 164, 164)
	property rect to: Qt.rect(0, 0, 520, 560)
	property real t: 0
	readonly property var item: WidgetStore.byId(wid)
	readonly property var card: WidgetStore.face(item)
	visible: open || t > 0.001
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-widget-expanded"
	WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: Region { item: panel; radius: panel.radius }

	onOpenChanged: {
		if (open) {
			wid = WidgetStore.expanded; from = WidgetStore.expandFrom
			// It opens around the tile, kept inside the screen.
			// (the window has no size of its own until it is first shown, so the screen's is used)
			const sw = screen ? screen.width : 1440, sh = screen ? screen.height : 900
			const s = Math.min(1, (sh - Theme.barHeight - 40) / 560, (sw - 40) / 520), w = 520 * s, h = 560 * s
			to = Qt.rect(Math.max(20, Math.min(sw - w - 20, from.x + from.width / 2 - w / 2)), Math.max(Theme.barHeight + 12, Math.min(sh - h - 24, from.y + from.height / 2 - h / 2)), w, h)
			shut.stop()
			if (Theme.motion) grow.restart(); else t = 1
			keys.forceActiveFocus()
		} else { grow.stop(); if (Theme.motion) shut.restart(); else t = 0 }
	}
	SpringAnimation { id: grow; target: win; property: "t"; to: 1; spring: 2.6; damping: 0.36; epsilon: 0.0008 }
	NumberAnimation { id: shut; target: win; property: "t"; to: 0; duration: 240; easing.type: Easing.OutCubic }
	onItemChanged: if (open && !item) WidgetStore.collapse()

	Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.16 * Math.min(1, win.t) }
	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: WidgetStore.collapse() }
	Item { id: keys; focus: true; Keys.onEscapePressed: WidgetStore.collapse() }

	Item {
		id: panel
		readonly property real k: win.t
		Keys.onEscapePressed: WidgetStore.collapse()   // also when a text field inside has the keyboard
		readonly property real radius: WidgetStore.radius + (WidgetStore.panelRadius - WidgetStore.radius) * Math.min(1, k)
		x: win.from.x + (win.to.x - win.from.x) * k
		y: win.from.y + (win.to.y - win.from.y) * k
		width: Math.max(40, win.from.width + (win.to.width - win.from.width) * k)
		height: Math.max(40, win.from.height + (win.to.height - win.from.height) * k)
		RectangularShadow { anchors.fill: parent; radius: panel.radius; blur: 48; offset.y: 18; color: Qt.rgba(0, 0, 0, 0.38 * Math.min(1, panel.k)) }
		ClippingRectangle {
			anchors.fill: parent
			radius: panel.radius
			color: win.card.type === "islandcard" || WidgetStore.islandLook ? Qt.rgba(0, 0, 0, 0.92) : WidgetStore.panel
			SkyFill { anchors.fill: parent; visible: !!now && win.card.type === "weather" }
			MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
			// The tile's own picture leaves as the large view arrives.
			Face {
				width: win.from.width; height: win.from.height
				type: win.card.type; size: win.item ? win.item.size : 0; conf: win.card.data || ""
				preview: true
				opacity: Math.max(0, 1 - panel.k * 2.2)
				visible: opacity > 0
			}
			Item {
				width: 520; height: 560
				scale: parent.width / 520
				transformOrigin: Item.TopLeft
				opacity: Math.max(0, Math.min(1, panel.k * 1.8 - 0.5))
				Face {
					anchors.fill: parent
					type: win.card.type; size: 2; conf: win.card.data || ""
					detail: true
					enabled: win.open
					onEdited: d => WidgetStore.setData(win.wid, win.card.id, d)
					onCloseRequested: WidgetStore.collapse()
				}
			}
		}
		Loader { anchors.fill: parent; active: Prefs.glassRim; sourceComponent: GlassRim { radius: panel.radius; light: false } }
	}
}
