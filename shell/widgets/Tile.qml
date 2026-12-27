import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import ".."
import "../lib/Widgets.js" as W

// One widget on the desktop: a dark glass tile that can be dragged (it snaps to the grid), dropped onto another of
// the same size to make a stack, paged with the wheel when it is a stack, resized or removed from its menu, and
// clicked to open its large view. Motion after MacDock: a soft light under the pointer, a small press, a spring
// when it settles.
Item {
	id: tile
	required property string wid
	property Item grid: parent                 // the work area the grid lives in
	readonly property var item: WidgetStore.byId(wid)
	readonly property bool stack: !!(item && item.cards && item.cards.length > 0)
	readonly property var card: WidgetStore.face(item)
	readonly property int size: item ? item.size : 0
	readonly property bool edit: WidgetStore.editMode
	property bool dragging: false
	property bool leaving: false
	property bool lit: false                   // another widget is held over this one: they would become a stack
	readonly property bool lifted: dragging
	readonly property alias box: box
	signal menuAsked(real x, real y)

	x: item ? item.x : 0
	y: item ? item.y : 0
	width: W.w(size); height: W.h(size)
	z: dragging ? 10 : 0
	// It glides to its slot when dropped or moved by a resize; while held it follows the pointer exactly.
	Behavior on x { enabled: !tile.dragging && Theme.motion; SpringAnimation { spring: 3.2; damping: 0.36; epsilon: 0.25 } }
	Behavior on y { enabled: !tile.dragging && Theme.motion; SpringAnimation { spring: 3.2; damping: 0.36; epsilon: 0.25 } }
	Behavior on width { enabled: Theme.motion; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
	Behavior on height { enabled: Theme.motion; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

	// Arriving and leaving: a short fade and grow, never from nothing.
	property real shownK: 1
	opacity: shownK
	Component.onCompleted: if (WidgetStore.justAdded === wid && Theme.motion) { shownK = 0; arrive.start() }
	NumberAnimation { id: arrive; target: tile; property: "shownK"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
	SequentialAnimation {
		id: leave
		NumberAnimation { target: tile; property: "shownK"; to: 0; duration: Theme.motion ? 160 : 0; easing.type: Easing.OutCubic }
		ScriptAction { script: WidgetStore.remove(tile.wid) }
	}
	function removeNow() { if (leaving) return; leaving = true; leave.start() }

	// The large view grows out of this tile, so it steps aside while that is open.
	readonly property bool away: WidgetStore.expanded === wid

	Item {
		id: box
		anchors.fill: parent
		opacity: tile.away ? 0 : 1
		Behavior on opacity { NumberAnimation { duration: 120 } }
		scale: (0.9 + 0.1 * tile.shownK) * (tile.lifted ? 1.04 : press.pressed && !tile.edit && WidgetStore.pressMotion ? 0.975 : tile.lit ? 1.05 : 1)
		Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 4.5; damping: 0.4; epsilon: 0.001 } }

		// A soft shadow lifts under a held widget.
		Loader {
			anchors.fill: parent
			active: tile.lifted
			sourceComponent: RectangularShadow { radius: WidgetStore.radius; blur: 36; spread: 0; offset.y: 14; color: Qt.rgba(0, 0, 0, 0.42) }
		}
		ClippingRectangle {
			id: glass
			anchors.fill: parent
			radius: WidgetStore.radius
			// Clear while an app window is in front, when that is chosen in Settings.
			color: tile.card.type === "islandcard" ? "#000000" : Qt.alpha(WidgetStore.tile, WidgetStore.tile.a * (WidgetStore.focusClear && Shell.activeWindow !== null ? 0.35 : 1))
			Behavior on color { ColorAnimation { duration: 220 } }

			SkyFill { anchors.fill: parent; visible: !!now && page.type === "weather"; opacity: 200 / 255 }

			// The widget itself. A stack pages iOS style: the old card leaves upward or downward, the next follows.
			Item {
				id: page
				width: parent.width; height: parent.height
				property string shownCard: tile.card.id || tile.wid
				property string type: tile.card.type
				property string cardData: tile.card.data || ""
				property int dir: 1
				Face {
					id: face
					anchors.fill: parent
					type: page.type; size: tile.size; conf: page.cardData
					enabled: !tile.edit && !tile.dragging
					onEdited: d => WidgetStore.setData(tile.wid, tile.card.id, d)
					onOpenRequested: tile.open()
				}
			}
			Connections {
				target: tile
				function onCardChanged() {
					const id = tile.card.id || tile.wid
					if (id === page.shownCard || !Theme.motion) { page.shownCard = id; page.type = tile.card.type; page.cardData = tile.card.data || ""; return }
					turn.restart()
				}
			}
			SequentialAnimation {
				id: turn
				ParallelAnimation {
					NumberAnimation { target: page; property: "y"; to: -page.dir * tile.height * 0.5; duration: 140; easing.type: Easing.InCubic }
					NumberAnimation { target: page; property: "opacity"; to: 0; duration: 140 }
				}
				ScriptAction { script: { page.shownCard = tile.card.id || tile.wid; page.type = tile.card.type; page.cardData = tile.card.data || ""; page.y = page.dir * tile.height * 0.5 } }
				ParallelAnimation {
					NumberAnimation { target: page; property: "y"; to: 0; duration: 260; easing.type: Easing.OutCubic }
					NumberAnimation { target: page; property: "opacity"; to: 1; duration: 200 }
				}
			}

			// The light under the pointer.
			Image {
				visible: WidgetStore.pressMotion && !tile.edit
				width: 260; height: 260; source: "glow.svg"; sourceSize: Qt.size(260, 260)
				x: hover.point.position.x - 130; y: hover.point.position.y - 130
				opacity: hover.hovered && !tile.dragging ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: 180 } }
			}
			// The widget another one is held over lights up.
			Rectangle { anchors.fill: parent; color: "#ffffff"; opacity: tile.lit ? 0.16 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
		}
		Loader { anchors.fill: parent; active: Prefs.glassRim; sourceComponent: GlassRim { radius: WidgetStore.radius; light: false } }

		// A stack's dots, on the right, while it moves or the pointer is on it.
		Column {
			visible: tile.stack
			anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
			spacing: 4
			opacity: turn.running || dotsHold.running || (hover.hovered && tile.stack) ? 1 : 0
			Behavior on opacity { NumberAnimation { duration: 200 } }
			Repeater {
				model: tile.stack ? tile.item.cards.length : 0
				Rectangle { required property int index; width: 5; height: 5; radius: 2.5; color: "#ffffff"; opacity: index === (tile.item.front || 0) ? 0.95 : 0.35 }
			}
		}
		Timer { id: dotsHold; interval: 1200 }
	}

	HoverHandler { id: hover; enabled: !tile.edit }

	// Below the widget's own buttons: press, drag, click to open, right-click for the menu.
	MouseArea {
		id: press
		anchors.fill: parent
		z: -1
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		property real px: 0
		property real py: 0
		property bool moved: false
		onPressed: e => { px = e.x; py = e.y; moved = false }
		onPositionChanged: e => {
			if (!(pressedButtons & Qt.LeftButton)) return
			if (!tile.dragging && Math.abs(e.x - px) + Math.abs(e.y - py) > 5) { tile.dragging = true; moved = true; WidgetStore.menu = null }
			if (tile.dragging) {
				tile.x = Math.max(-tile.width / 2, Math.min(tile.grid.width - tile.width / 2, tile.x + e.x - px))
				tile.y = Math.max(0, Math.min(tile.grid.height - tile.height / 2, tile.y + e.y - py))
				tile.grid.held(tile)
			}
		}
		onReleased: e => {
			if (tile.dragging) { tile.grid.dropped(tile); tile.dragging = false; tile.x = Qt.binding(() => tile.item ? tile.item.x : 0); tile.y = Qt.binding(() => tile.item ? tile.item.y : 0); return }
			if (e.button === Qt.RightButton) { tile.menuAsked(tile.x + e.x, tile.y + e.y); return }
			if (!moved && !tile.edit) tile.open()
		}
		onCanceled: if (tile.dragging) { tile.dragging = false; tile.x = Qt.binding(() => tile.item ? tile.item.x : 0); tile.y = Qt.binding(() => tile.item ? tile.item.y : 0) }
		onWheel: e => {
			if (!tile.stack || turn.running) { e.accepted = tile.stack; return }
			const d = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x
			if (d === 0) return
			page.dir = d < 0 ? 1 : -1
			dotsHold.restart()
			WidgetStore.turn(tile.wid, (tile.item.front || 0) + page.dir)
		}
	}
	// In edit mode the whole tile is a handle: nothing on it reacts except moving it.
	function open() {
		if (!WidgetStore.expandOn) return
		const p = tile.mapToItem(null, 0, 0)
		WidgetStore.expand(tile.wid, Qt.rect(p.x, p.y, tile.width, tile.height))
	}

	// Edit mode: the "−" badge.
	Rectangle {
		id: badge
		visible: opacity > 0
		opacity: tile.edit && !tile.dragging ? 1 : 0
		scale: tile.edit ? (bma.pressed ? 0.9 : 1) : 0.6
		Behavior on opacity { NumberAnimation { duration: 160 } }
		Behavior on scale { enabled: Theme.motion; SpringAnimation { spring: 5; damping: 0.45; epsilon: 0.002 } }
		x: -8; y: -8; width: 24; height: 24; radius: 12
		color: Qt.rgba(0.82, 0.82, 0.85, 0.96)
		Rectangle { anchors.centerIn: parent; width: 11; height: 2.2; radius: 1.1; color: "#1c1c1e" }
		MouseArea { id: bma; anchors.fill: parent; anchors.margins: -5; onClicked: tile.removeNow() }
	}
}
