import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".."
import "../lib/Widgets.js" as W

// "Edit Widgets": the gallery, the way macOS 27 adds widgets. Search and the list of widgets on the left; the chosen
// widget in its three sizes on the right. Click a size to put it in the first free place, or drag it out onto the
// desktop where you want it. While the gallery is open the desktop is in edit mode: widgets carry a "−" badge.
PanelWindow {
	id: win
	readonly property bool open: WidgetStore.galleryOpen
	property real t: 0
	property string picked: "clock"
	property string query: ""
	readonly property var info: W.info(picked) || W.types[0]
	readonly property var shownTypes: {
		const q = query.trim().toLowerCase()
		return q === "" ? W.types : W.types.filter(x => x[1].toLowerCase().indexOf(q) >= 0 || x[2].toLowerCase().indexOf(q) >= 0 || x[4].toLowerCase().indexOf(q) >= 0)
	}
	// Rows of the list: a heading for each group, then its widgets.
	readonly property var rows: {
		const out = []
		for (const g of W.groups) {
			const l = shownTypes.filter(x => x[4] === g).sort((a, b) => a[1].localeCompare(b[1]))
			if (l.length === 0) continue
			out.push({ head: g })
			for (const x of l) out.push({ type: x[0], name: x[1] })
		}
		return out
	}
	visible: open || t > 0.001
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-widget-gallery"
	WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
	// Only the panel takes clicks, so widgets on the desktop can still be moved and removed behind it.
	mask: ghost.visible ? null : panelMask
	Region { id: panelMask; item: panel }
	BackgroundEffect.blurRegion: Region { item: panel; radius: WidgetStore.panelRadius }

	onOpenChanged: { if (open) { query = ""; search.text = ""; WidgetData.previewType = picked } else WidgetData.previewType = "" }
	onPickedChanged: if (open) WidgetData.previewType = picked
	Behavior on t { NumberAnimation { duration: win.open ? 340 : 220; easing.type: Easing.OutCubic } }
	Binding { target: win; property: "t"; value: win.open ? 1 : 0 }

	Item {
		id: panel
		readonly property real k: Math.min(1, (win.width - 48) / 1040, (win.height - Theme.barHeight - 60) / 640)
		width: 1040 * k; height: 640 * k
		anchors.horizontalCenter: parent.horizontalCenter
		y: win.height - height - Math.max(24, Prefs.dockIcon + 44) + (Theme.motion ? 30 * (1 - win.t) : 0)
		opacity: win.t
		scale: Theme.motion ? 0.96 + 0.04 * win.t : 1
		transformOrigin: Item.Bottom
		RectangularShadow { anchors.fill: parent; radius: WidgetStore.panelRadius; blur: 60; offset.y: 22; color: Qt.rgba(0, 0, 0, 0.35) }
		Rectangle { anchors.fill: parent; radius: WidgetStore.panelRadius; color: WidgetStore.panel }
		Loader { anchors.fill: parent; active: Prefs.glassRim; sourceComponent: GlassRim { radius: WidgetStore.panelRadius; light: false } }
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
		Item { focus: true; Keys.onEscapePressed: WidgetStore.done() }

		// Everything is laid out at 1040x640 and scaled to the screen.
		Item {
			id: body
			width: 1040; height: 640
			scale: panel.k; transformOrigin: Item.TopLeft

			// ---- left: search and the list ----
			Rectangle { x: 12; y: 12; width: 256; height: 616; radius: 22; color: Qt.rgba(1, 1, 1, 0.06) }
			Rectangle {
				x: 24; y: 24; width: 232; height: 32; radius: 16; color: Qt.rgba(1, 1, 1, 0.10)
				Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15; color: WidgetStore.dim }
				TextInput {
					id: search
					x: 32; width: parent.width - 44; height: parent.height
					verticalAlignment: TextInput.AlignVCenter
					color: WidgetStore.ink; selectionColor: Theme.accent; clip: true
					font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					onTextChanged: { win.query = text; if (win.shownTypes.length > 0 && !win.shownTypes.some(x => x[0] === win.picked)) win.picked = win.shownTypes[0][0] }
					Keys.onEscapePressed: { if (text !== "") text = ""; else WidgetStore.done() }
					Keys.onDownPressed: win.step(1)
					Keys.onUpPressed: win.step(-1)
					Keys.onReturnPressed: WidgetStore.add(win.picked, 0)
					T { visible: search.text === ""; anchors.fill: parent; px: 13; color: WidgetStore.dim; text: "Search Widgets" }
				}
			}
			ListView {
				id: list
				x: 20; y: 66; width: 240; height: 552
				clip: true
				model: win.rows
				boundsBehavior: Flickable.StopAtBounds
				delegate: Item {
					id: row
					required property var modelData
					readonly property bool on: !!modelData.type && modelData.type === win.picked
					width: list.width; height: modelData.head ? 30 : 30
					T { visible: !!row.modelData.head; x: 10; y: 8; width: parent.width - 20; height: 20; px: 11; bold: true; color: WidgetStore.dim; text: row.modelData.head || "" }
					Rectangle {
						visible: !!row.modelData.type
						anchors { fill: parent; topMargin: 1; bottomMargin: 1 }
						radius: 9
						color: row.on ? Theme.accent : rma.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
						T { x: 12; width: parent.width - 20; height: parent.height; px: 13.5; bold: row.on; text: row.modelData.name || "" }
						MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; onClicked: win.picked = row.modelData.type }
					}
				}
			}
			T { visible: win.rows.length === 0; x: 20; y: 300; width: 240; height: 20; px: 13; align: 1; color: WidgetStore.dim; text: "No widgets found" }

			// ---- right: the chosen widget ----
			T { x: 300; y: 24; width: 500; height: 30; px: 22; bold: true; text: win.info[1] }
			T { x: 300; y: 56; width: 700; height: 20; px: 13; color: WidgetStore.dim; text: win.info[2] }
			T { x: 300; y: 76; width: 700; height: 18; px: 11.5; bold: true; color: WidgetStore.dim; text: win.info[5] === "net" ? "Uses the internet. " + (win.info[0] === "weather" ? "On unless turned off in Settings." : "Off until you turn it on.") : "Works without the internet." }

			component Preview: Item {
				id: pv
				property int size: 0
				readonly property bool can: !(win.picked === "islandcard" && size === 0)
				width: W.w(size) * 0.72; height: W.h(size) * 0.72 + 30
				opacity: can ? 1 : 0.35
				Item {
					id: lift
					width: parent.width; height: W.h(pv.size) * 0.72
					scale: pma.pressed ? 0.97 : pma.containsMouse && pv.can ? 1.03 : 1
					Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
					ClippingRectangle {
						width: W.w(pv.size); height: W.h(pv.size)
						scale: 0.72; transformOrigin: Item.TopLeft
						radius: WidgetStore.radius
						color: win.picked === "islandcard" ? "#000000" : Qt.rgba(1, 1, 1, 0.09)
						Face { anchors.fill: parent; type: win.picked; size: pv.size; preview: true }
					}
				}
				T { y: lift.height + 8; width: parent.width; height: 20; px: 12.5; bold: true; align: 1; text: "+ " + ["Small", "Medium", "Large"][pv.size] }
				MouseArea {
					id: pma
					anchors.fill: parent; hoverEnabled: true; enabled: pv.can
					property real sx: 0
					property real sy: 0
					onPressed: e => { sx = e.x; sy = e.y }
					onPositionChanged: e => {
						if (!pressed) return
						const p = mapToItem(null, e.x, e.y)
						if (!ghost.visible && Math.abs(e.x - sx) + Math.abs(e.y - sy) > 8) { ghost.size = pv.size; ghost.type = win.picked; ghost.visible = true }
						if (ghost.visible) { ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2 }
					}
					onReleased: e => {
						if (!ghost.visible) { WidgetStore.add(win.picked, pv.size); return }
						ghost.visible = false
						const p = mapToItem(null, e.x, e.y)
						// Let go over the gallery itself: nothing is added.
						if (p.x > panel.x && p.x < panel.x + panel.width && p.y > panel.y && p.y < panel.y + panel.height) return
						WidgetStore.add(ghost.type, ghost.size, Math.round(ghost.x), Math.round(ghost.y - Theme.barHeight))
					}
					onCanceled: ghost.visible = false
				}
			}
			Preview { x: 300; y: 112; size: 0 }
			Preview { x: 300 + 118 + 24; y: 112; size: 1 }
			Preview { x: 300 + 118 + 24 + 248 + 24; y: 112; size: 2 }

			T { x: 300; y: 414; width: 400; height: 20; px: 12.5; color: WidgetStore.dim; text: "Click a size to add it, or drag it onto the desktop." }
			T { x: 300; y: 436; width: 400; height: 20; px: 12.5; color: WidgetStore.dim; text: "Drag widgets to move them. Drop one on another to stack them." }
			T { x: 300; y: 458; width: 400; height: 20; px: 12.5; color: WidgetStore.dim; text: "Right-click a widget to resize or remove it." }

			// Turn an online widget on right here.
			Row {
				visible: win.info[5] === "net" && win.info[0] !== "weather"
				x: 300; y: 498; spacing: 12
				readonly property var feed: WidgetData.feed(win.picked)
				T { width: 250; height: 30; px: 13; text: parent.feed ? parent.feed.title + " from " + parent.feed.source : "" }
				Pill { width: 96; height: 30; px: 12.5; primary: !(parent.feed && parent.feed.on); text: parent.feed && parent.feed.on ? "Turn off" : "Turn on"; onClicked: { if (parent.feed.on) parent.feed.turnOff(); else parent.feed.turnOn() } }
			}

			Pill { x: 1040 - 118; y: 640 - 56; width: 94; height: 34; px: 14; text: "Done"; primary: true; onClicked: WidgetStore.done() }
			Pill { x: 1040 - 118 - 164; y: 640 - 56; width: 152; height: 34; px: 13.5; text: "Hide Widgets"; onClicked: { WidgetStore.done(); WidgetStore.setHidden(true) } }
		}
	}
	function step(by) {
		const l = rows.filter(r => !!r.type)
		const at = l.findIndex(r => r.type === picked)
		if (l.length > 0) picked = l[Math.max(0, Math.min(l.length - 1, at + by))].type
	}

	// The widget being carried from the gallery to the desktop.
	Item {
		id: ghost
		property int size: 0
		property string type: "clock"
		visible: false
		width: W.w(size); height: W.h(size)
		scale: 1.04
		RectangularShadow { anchors.fill: parent; radius: WidgetStore.radius; blur: 36; offset.y: 14; color: Qt.rgba(0, 0, 0, 0.42) }
		ClippingRectangle {
			anchors.fill: parent; radius: WidgetStore.radius
			color: ghost.type === "islandcard" ? "#000000" : Qt.rgba(0.07, 0.075, 0.09, 0.8)
			Loader { anchors.fill: parent; active: ghost.visible; sourceComponent: Face { type: ghost.type; size: ghost.size; preview: true } }
		}
	}
}
