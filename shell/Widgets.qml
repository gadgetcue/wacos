import QtQuick
import Quickshell
import Quickshell.Wayland
import "widgets"
import "lib/Widgets.js" as W

// Desktop widgets, after MacDock: glass tiles on the wallpaper, below every app window. Drag one to move it (it
// snaps to a grid), drop it onto another of the same size to stack them, right-click to resize or remove, click to
// open its large view. "Edit Widgets..." opens the gallery (widgets/Gallery.qml). The layout is WidgetStore's.
Scope {
	id: scope

	PanelWindow {
		id: win
		visible: WidgetStore.shown
		anchors { top: true; bottom: true; left: true; right: true }
		exclusionMode: ExclusionMode.Ignore
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Bottom
		WlrLayershell.namespace: "wacos-widgets"

		// Only the tiles take clicks; the rest of the desktop stays the wallpaper's. In edit mode, while a widget
		// is held or its menu is open, the whole desktop is ours.
		readonly property bool whole: WidgetStore.editMode || area.holding !== null || WidgetStore.menu !== null
		mask: whole ? null : tileMask
		Region { id: tileMask; regions: area.maskRegions }
		BackgroundEffect.blurRegion: Region { regions: area.blurRegions.concat(menuBox.visible ? [menuBlur] : []) }
		Region { id: menuBlur; item: menuBox; radius: 12 }

		// A click on the empty desktop closes the menu and, as on the Mac, leaves edit mode alone.
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; enabled: win.whole; onPressed: WidgetStore.menu = null }

		Item {
			id: area
			// The room left beside the Dock, on whichever edge it stands.
			readonly property string dockSide: Prefs.opt("dock-position", "bottom")
			readonly property int dockRoom: Prefs.opt("dock-autohide", false) === true || Prefs.opt("dock-show", true) === false ? 10 : Prefs.dockIcon + 30
			x: dockSide === "left" ? dockRoom : 0; y: Theme.barHeight
			width: parent.width - (dockSide === "bottom" ? 0 : dockRoom)
			height: parent.height - Theme.barHeight - (dockSide === "bottom" ? dockRoom : 10)
			onWidthChanged: { WidgetStore.areaW = width; arrangeSoon.restart() }
			onHeightChanged: { WidgetStore.areaH = height; arrangeSoon.restart() }
			Timer { id: arrangeSoon; interval: 400; onTriggered: WidgetStore.arrange() }

			// One tile per widget; a tile lives as long as its widget, whatever else changes.
			ListModel { id: tiles }
			function sync() {
				const ids = WidgetStore.ids
				for (let k = tiles.count - 1; k >= 0; k--) if (ids.indexOf(tiles.get(k).wid) < 0) tiles.remove(k)
				const have = []
				for (let k = 0; k < tiles.count; k++) have.push(tiles.get(k).wid)
				for (const id of ids) if (have.indexOf(id) < 0) tiles.append({ wid: id })
			}
			Connections { target: WidgetStore; function onIdsChanged() { area.sync() } }
			Component.onCompleted: { WidgetStore.areaW = width; WidgetStore.areaH = height; sync() }

			property var maskRegions: []
			property var blurRegions: []
			function regions() {
				const m = [], b = []
				for (let k = 0; k < rep.count; k++) { const t = rep.itemAt(k); if (t) { m.push(t.maskRegion); b.push(t.blurRegion) } }
				maskRegions = m; blurRegions = b
			}

			// Where the held widget would land, and the widget it would stack onto.
			property Item holding: null
			property point slot: Qt.point(0, 0)
			property string onto: ""
			function under(t) {
				// the widget whose middle the held one's middle is over, when the two are the same size
				if (!WidgetStore.stacksOn) return ""
				const cx = t.x + t.width / 2, cy = t.y + t.height / 2
				for (const o of WidgetStore.widgets) {
					if (o.id === t.wid || o.size !== t.size) continue
					const ow = W.w(o.size), oh = W.h(o.size)
					if (Math.abs(cx - (o.x + ow / 2)) < ow * 0.3 && Math.abs(cy - (o.y + oh / 2)) < oh * 0.3) return o.id
				}
				return ""
			}
			function held(t) { holding = t; onto = under(t); slot = WidgetStore.snap(t.item, Math.round(t.x), Math.round(t.y)) }
			function dropped(t) {
				const target = under(t)
				holding = null; onto = ""
				if (target !== "" && WidgetStore.stack(t.wid, target)) return
				WidgetStore.move(t.wid, Math.round(t.x), Math.round(t.y))
			}

			// The snap guide: a quiet shape where the widget will come to rest.
			Rectangle {
				visible: opacity > 0
				opacity: area.holding !== null && area.onto === "" ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: 140 } }
				x: area.slot.x; y: area.slot.y
				width: area.holding ? area.holding.width : 0; height: area.holding ? area.holding.height : 0
				radius: WidgetStore.radius
				color: Qt.rgba(1, 1, 1, 0.10)
				Behavior on x { enabled: Theme.motion; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
				Behavior on y { enabled: Theme.motion; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
			}

			Repeater {
				id: rep
				model: tiles
				onCountChanged: area.regions()
				Tile {
					id: t
					required property var model
					wid: model.wid
					grid: area
					lit: area.onto === wid
					property Region maskRegion: Region { item: t; radius: WidgetStore.radius }
					property Region blurRegion: Region { item: t; radius: WidgetStore.radius }
					onMenuAsked: (mx, my) => scope.tileMenu(t, mx, my)
				}
			}
		}

		// Edit mode with the gallery closed: "+" and "Done" at the top of the screen, as MacDock shows them.
		Row {
			visible: opacity > 0
			opacity: WidgetStore.editMode && !WidgetStore.galleryOpen ? 1 : 0
			Behavior on opacity { NumberAnimation { duration: 160 } }
			anchors.horizontalCenter: parent.horizontalCenter
			y: Theme.barHeight + 12
			spacing: 10
			Pill { width: 44; height: 32; icon: "plus"; tint: Qt.rgba(0.1, 0.1, 0.12, 0.7); onClicked: WidgetStore.openGallery() }
			Pill { width: 76; height: 32; text: "Done"; primary: true; onClicked: WidgetStore.done() }
		}

		// The right-click menu, in the shell's own menu style.
		Glass {
			id: menuBox
			readonly property var m: WidgetStore.menu
			property int blink: -1
			visible: opacity > 0
			opacity: m ? 1 : 0
			scale: m ? 1 : Theme.popScale
			transformOrigin: Item.TopLeft
			Behavior on opacity { NumberAnimation { duration: menuBox.m ? Theme.popOpen : Theme.popClose; easing.type: Easing.OutCubic } }
			Behavior on scale { NumberAnimation { duration: Theme.popOpen; easing.type: Easing.OutCubic } }
			strong: true; radius: 12
			width: 230; height: menuCol.implicitHeight + 12
			property real px: 0
			property real py: 0
			onMChanged: if (m) { px = Math.max(8, Math.min(m.x, win.width - width - 8)); py = Math.max(Theme.barHeight + 4, Math.min(m.y, win.height - height - 8)); items = m.items }
			property var items: []
			x: px; y: py
			MouseArea { anchors.fill: parent }
			SequentialAnimation {
				id: blinker
				property var run: null
				property int row: -1
				ScriptAction { script: menuBox.blink = -2 }
				PauseAnimation { duration: Theme.motion ? 55 : 0 }
				ScriptAction { script: menuBox.blink = blinker.row }
				PauseAnimation { duration: Theme.motion ? 70 : 0 }
				ScriptAction { script: { menuBox.blink = -1; WidgetStore.menu = null; if (blinker.run) blinker.run() } }
			}
			Column {
				id: menuCol
				anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
				Repeater {
					model: menuBox.items
					Item {
						id: mi
						required property var modelData
						required property int index
						readonly property bool plain: !modelData.separator
						readonly property bool on: plain && (menuBox.blink === -1 ? mma.containsMouse : menuBox.blink === index)
						width: menuCol.width; height: modelData.separator ? 11 : 26
						Rectangle { visible: !mi.plain; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
						Rectangle {
							visible: mi.plain; anchors.fill: parent; radius: 7
							color: mi.on ? Theme.accent : "transparent"
							Text { visible: !!mi.modelData.check; x: 8; anchors.verticalCenter: parent.verticalCenter; text: "✓"; color: mi.on ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
							Text { x: 24; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; text: mi.modelData.text || ""; elide: Text.ElideRight; color: mi.on ? Theme.accentText : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							MouseArea { id: mma; anchors.fill: parent; hoverEnabled: true; onClicked: { if (blinker.running) return; blinker.row = mi.index; blinker.run = mi.modelData.action || null; blinker.restart() } }
						}
					}
				}
			}
		}
	}

	// A widget's menu, as in MacDock: sizes, the gallery, hide, the stack's own rows, remove.
	function tileMenu(t, mx, my) {
		const i = t.item; if (!i) return
		const items = []
		const names = ["Small", "Medium", "Large"]
		for (let s = 0; s < 3; s++) { const size = s; if (!(WidgetStore.face(i).type === "islandcard" && s === 0)) items.push({ text: names[s], check: i.size === s, action: () => WidgetStore.resize(i.id, size) }) }
		items.push({ separator: true })
		items.push({ text: "Edit Widgets…", action: () => WidgetStore.openGallery() })
		items.push({ text: "Hide Widgets", action: () => WidgetStore.setHidden(true) })
		items.push({ separator: true })
		if (i.cards) {
			items.push({ text: "Next Widget", action: () => WidgetStore.turn(i.id, (i.front || 0) + 1) })
			items.push({ text: "Smart Stack", check: i.smart === true, action: () => WidgetStore.change(i.id, { smart: !i.smart }) })
			items.push({ text: "Take This Widget Out", action: () => WidgetStore.unstack(i.id, false) })
			items.push({ text: "Unstack All", action: () => WidgetStore.unstack(i.id, true) })
			items.push({ separator: true })
		}
		items.push({ text: i.cards ? "Remove Stack" : "Remove Widget", action: () => t.removeNow() })
		WidgetStore.menu = { x: mx, y: my + Theme.barHeight, items: items }
	}

	Gallery {}
	Expanded {}
}
