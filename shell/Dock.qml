import QtQuick
import Quickshell
import Quickshell.Wayland

// The Dock, after macOS 27: a glass shelf 5 px above the screen edge, icons 8 px apart with 8 px of shelf around
// them, magnification that follows the pointer directly, a ball-like launch bounce, name labels with a pointer,
// menus on right-click, dragging to reorder or remove, a Downloads folder, minimised windows and the Trash.
Variants {
	model: Prefs.opt("dock-screens", "all") === "main" ? Quickshell.screens.slice(0, 1) : Quickshell.screens
	PanelWindow {
		id: win
		required property var modelData
		screen: modelData
		// Bottom, or down the left or right edge (Settings > Desktop & Dock). On a side the same layout runs top to
		// bottom: "along" is the direction the icons follow one another, "away" is out from the screen edge.
		readonly property string side: Prefs.opt("dock-position", "bottom")
		readonly property bool vert: side === "left" || side === "right"
		readonly property real alongSize: vert ? height : width
		function along(p) { return vert ? p.y : p.x }
		// Where this window starts on the screen.
		function origin() { return Qt.point(side === "right" ? screen.width - width : 0, screen.height - height) }
		anchors { bottom: true; left: win.side !== "right"; right: win.side !== "left"; top: win.vert }
		readonly property int icon: Theme.dockIcon                 // 32 to 96, Settings > Desktop & Dock > Size
		readonly property int gap: 8                               // between icons
		readonly property int pad: 8                               // shelf around the icons
		readonly property int lift: 5                              // shelf above the screen edge
		readonly property real maxScale: Prefs.magnify ? Number(Prefs.opt("dock-mag", 1.6)) : 1.0
		visible: Prefs.opt("dock-show", true) !== false
		// Hidden always, or only while one of the chosen apps is in front ("Hide Dock While Using …").
		readonly property bool hideForApp: !!Shell.activeEntry && Shell.listHas("dock-hide-apps", Shell.activeEntry.id)
		readonly property bool autoHide: Prefs.opt("dock-autohide", false) === true || hideForApp
		readonly property bool lockAll: Prefs.opt("dock-lock-all", false) === true
		// The app whose windows are shown in the preview card above its icon.
		property var peekItem: null
		property var peekNext: null
		Timer { id: peekOpen; interval: win.peekItem ? 150 : 450; onTriggered: win.peekItem = win.peekNext }
		Timer { id: peekClose; interval: 300; onTriggered: if (!peek.hovered) { win.peekItem = null; win.peekNext = null } }
		function peekAt(item, over) {
			if (over) { peekClose.stop(); peekNext = item; if (peekItem !== item) peekOpen.restart() }
			else { peekOpen.stop(); peekClose.restart() }
		}
		// With auto-hide the Dock slides below the screen edge and comes back when the pointer reaches the edge.
		property bool revealed: false
		readonly property bool busy: dragKey !== "" || Shell.panel === "menu" || Shell.panel === "stack" || peekItem !== null
		readonly property bool wanted: hovering || edge.containsMouse || busy
		onWantedChanged: { if (wanted) { leave.stop(); revealed = true } else leave.restart() }
		Timer { id: leave; interval: 450; onTriggered: win.revealed = false }
		readonly property bool tucked: autoHide && !revealed
		property real drop: tucked ? icon + pad * 2 + lift + 8 : 0
		Behavior on drop { NumberAnimation { duration: Theme.motion ? 240 : 0; easing.type: Easing.OutCubic } }
		implicitHeight: Math.round(icon * maxScale) + 64
		implicitWidth: Math.round(icon * maxScale) + 360      // room for the name labels beside the icons
		exclusiveZone: autoHide ? 0 : icon + pad * 2 + lift + 3
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-dock"
		BackgroundEffect.blurRegion: Region { item: win.drop > win.icon ? null : shelf; radius: shelf.radius }
		mask: Region { item: hit; Region { item: edge } }
		MouseArea {
			id: edge
			x: win.side === "right" ? parent.width - 3 : 0; y: win.vert ? 0 : parent.height - 3
			width: win.vert ? 3 : parent.width; height: win.vert ? parent.height : 3
			 hoverEnabled: true; acceptedButtons: Qt.NoButton }

		// Magnification, as MacDock does it (MacDock.cs): each icon's size is aimed from its distance to the
		// pointer measured where the icon rests, never where it is now, and follows that aim on a nearly
		// critically damped spring. Aiming from the current place would feed the sizes back into themselves,
		// which is what makes a Dock jiggle. The pointer is smoothed over 14 ms so whole-pixel steps don't show.
		property real pointerX: 0         // in window coordinates, which do not move when the shelf grows
		property real smoothX: 0
		property bool hovering: false
		readonly property bool magnifying: hovering && dragKey === "" && maxScale > 1
		onMagnifyingChanged: { if (magnifying) smoothX = pointerX; motion.start() }
		function tiles() {
			const out = []
			for (let i = 0; i < row.children.length; i++) { const c = row.children[i]; if (c.restW !== undefined) out.push(c) }
			return out
		}
		FrameAnimation {
			id: motion
			onTriggered: {
				const dt = Math.min(0.05, frameTime)
				if (!win.magnifying || !Theme.motion || Math.abs(win.smoothX - win.pointerX) > win.icon * 4) win.smoothX = win.pointerX
				else win.smoothX += (win.pointerX - win.smoothX) * (1 - Math.exp(-dt / 0.014))
				if (Math.abs(win.smoothX - win.pointerX) < 0.05) win.smoothX = win.pointerX
				let busy = win.smoothX !== win.pointerX
				for (const t of win.tiles()) if (t.step !== undefined && t.step(dt)) busy = true
				if (!busy) stop()
			}
		}

		// Dragging a pinned icon: sideways to reorder, up and away to remove.
		property string dragKey: ""
		property int dragFrom: -1
		property real dragAlong: 0
		property real dragAway: 0
		readonly property real slotW: icon + gap
		readonly property bool dragOut: dragKey !== "" && dragAway > icon * 1.4
		readonly property int dragTo: dragKey === "" ? -1 : Math.max(0, Math.min(Prefs.pinned.length - 1, dragFrom + Math.round(dragAlong / slotW)))
		function endDrag() {
			if (dragKey === "") return
			const l = []
			for (const i of Prefs.pinned) l.push(i)
			const from = l.indexOf(dragKey)
			if (from >= 0) {
				// Locked icons keep their places; the others fill in around them.
				const held = l.map((id, i) => [id, i]).filter(p => p[0] !== dragKey && Shell.listHas("dock-locked", p[0]))
				l.splice(from, 1)
				if (!dragOut) l.splice(dragTo, 0, dragKey)
				const free = l.filter(id => !held.some(p => p[0] === id))
				for (const p of held) free.splice(Math.min(p[1], free.length), 0, p[0])
				Prefs.pinned = free
			}
			dragKey = ""; dragAlong = 0; dragAway = 0; dragFrom = -1
		}

		// x is the place along the Dock, in screen coordinates.
		function dockMenu(x) {
			Shell.openMenu(x, [
				{ text: autoHide ? "Turn Hiding Off" : "Turn Hiding On", action: () => Prefs.setOpt("dock-autohide", !autoHide) },
				{ text: Prefs.magnify ? "Turn Magnification Off" : "Turn Magnification On", action: () => Prefs.magnify = !Prefs.magnify },
				{ text: lockAll ? "Unlock Icon Positions" : "Lock Icon Positions", action: () => Prefs.setOpt("dock-lock-all", !lockAll) },
				{ separator: true },
				{ text: "Position on Screen: Left", check: side === "left", action: () => Prefs.setOpt("dock-position", "left") },
				{ text: "Position on Screen: Bottom", check: !vert, action: () => Prefs.setOpt("dock-position", "bottom") },
				{ text: "Position on Screen: Right", check: side === "right", action: () => Prefs.setOpt("dock-position", "right") },
				{ separator: true },
				{ text: "Dock Settings…", action: () => Shell.run(["wacos-settings", "dock"]) }
			], true, side)
		}

		// Input area: the shelf plus the room icons grow into.
		Item {
			id: hit
			z: 1
			readonly property bool wide: win.hovering || win.dragKey !== ""
			readonly property real rest: win.icon + win.pad * 2 + win.lift + 3
			width: !win.vert ? shelf.width + 40 : wide ? parent.width : rest
			height: win.vert ? shelf.height + 40 : wide ? parent.height : rest
			x: !win.vert ? (parent.width - width) / 2 : win.side === "left" ? -win.drop : parent.width - width + win.drop
			y: win.vert ? (parent.height - height) / 2 : parent.height - height + win.drop
			HoverHandler {
				id: hover
				onPointChanged: if (hovered) { win.pointerX = win.along(point.scenePosition); motion.start() }
				onHoveredChanged: { if (hovered) win.pointerX = win.along(point.scenePosition); win.hovering = hovered }
			}
			MouseArea {
				anchors.fill: parent; z: -1
				acceptedButtons: Qt.RightButton
				onClicked: e => win.dockMenu(win.along(mapToItem(null, e.x, e.y)) + win.along(win.origin()))
			}
		}

		Glass {
			id: shelf
			readonly property real thick: win.icon + win.pad * 2
			readonly property real run: (win.vert ? row.height : row.width) + win.pad * 2 - win.gap
			width: win.vert ? thick : run
			height: win.vert ? run : thick
			x: !win.vert ? (parent.width - width) / 2 : win.side === "left" ? win.lift - win.drop : parent.width - width - win.lift + win.drop
			y: win.vert ? (parent.height - height) / 2 : parent.height - height - win.lift + win.drop
			// 50 on the Settings slider is the macOS shelf (a little over a third of its height); 100 is a full pill.
			radius: Math.min(thick / 2, Number(Prefs.opt("dock-radius", Math.round(thick * 0.36))))
		}

		Grid {
			id: row
			parent: hit
			columns: win.vert ? 1 : 1000
			verticalItemAlignment: Grid.AlignBottom
			horizontalItemAlignment: win.side === "right" ? Grid.AlignRight : Grid.AlignLeft
			x: !win.vert ? (parent.width - width) / 2 : win.side === "left" ? win.lift + win.pad : parent.width - width - win.lift - win.pad
			y: win.vert ? (parent.height - height) / 2 : parent.height - height - win.lift - win.pad
			spacing: 0

			DockItem { special: "launchpad"; label: "Applications"; visible: Prefs.opt("dock-launchpad", true) !== false }
			Repeater {
				model: Shell.dockApps
				DockItem { required property var modelData; required property int index; app: modelData; slot: index }
			}
			Divider { visible: tail.visible || down.visible || mins.count > 0 || folders.count > 0 }
			DockItem { id: down; special: "downloads"; label: "Downloads"; visible: Prefs.opt("dock-downloads", true) !== false }
			Repeater {
				id: folders
				model: Prefs.opt("dock-stacks", []) || []
				DockItem { required property var modelData; special: "folder"; path: modelData; label: String(modelData).split("/").pop() || "/" }
			}
			Repeater {
				id: mins
				model: Prefs.opt("dock-minimised", true) !== false ? Shell.minimisedWindows.filter(w => Stage.held.indexOf(w.id) < 0) : []
				DockItem { required property var modelData; special: "window"; win_: modelData; label: modelData.title || "Window" }
			}
			DockItem { id: tail; special: "trash"; label: "Trash"; visible: Prefs.opt("dock-trash", true) !== false }
		}

		// The genie effect draws a minimised window into its place here, so the compositor is told where each one sits
		// and where the next one will (just left of the Trash). Sent only when the layout has changed and settled.
		property string genieSent: ""
		function genieTargets() {
			const part = (k, r) => k + "=" + Math.round(r.x) + "," + Math.round(r.y) + "," + Math.round(r.width) + "," + Math.round(r.height)
			const out = []
			for (let i = 0; i < mins.count; i++) { const d = mins.itemAt(i); if (d && d.win_) out.push(part(d.win_.id, d.spot())) }
			const o = win.origin(), p = row.mapToItem(null, win.vert ? 0 : row.width, win.vert ? row.height : 0)
			const end = win.along(p) + win.along(o) - (tail.visible ? win.icon + win.gap : 0) - (win.icon + win.gap) / 2
			out.push(part("next", win.vert ? Qt.rect(p.x + o.x, end, win.icon, win.icon) : Qt.rect(end, p.y + o.y, win.icon, win.icon)))
			// With Stage Manager on, windows leave the stage for their cards at the left instead.
			for (const t of Stage.targets) out.push(part(t.id, t))
			return out.join(";")
		}
		Timer {
			id: genieTimer; interval: 180
			onTriggered: { if (win.hovering) { restart(); return } const t = win.genieTargets(); if (t !== win.genieSent) { win.genieSent = t; Shell.run(["wacos-genie", t]) } }
		}
		Connections { target: row; function onWidthChanged() { genieTimer.restart() } function onXChanged() { genieTimer.restart() } function onHeightChanged() { genieTimer.restart() } function onYChanged() { genieTimer.restart() } }
		Connections { target: mins; function onCountChanged() { genieTimer.restart() } }
		Connections { target: Stage; function onTargetsChanged() { genieTimer.restart() } }
		Connections { target: win; function onIconChanged() { genieTimer.restart() } function onHeightChanged() { genieTimer.restart() } }
		Component.onCompleted: genieTimer.restart()

		DockPeek {
			id: peek
			screen: win.modelData
			item: win.peekItem
			anchorX: win.peekItem ? win.peekItem.restCentre : 0
			dockHeight: win.icon * win.maxScale + win.pad + win.lift + 40
			side: win.side
			onHoveredChanged: if (!hovered) peekClose.restart(); else peekClose.stop()
			onDone: { win.peekItem = null; win.peekNext = null }
		}

		component Divider: Item {
			readonly property real restW: visible ? 9 + win.gap : 0
			width: win.vert ? win.icon : 9 + win.gap; height: win.vert ? 9 + win.gap : win.icon
			Rectangle { anchors.centerIn: parent; width: win.vert ? win.icon - 8 : 1; height: win.vert ? 1 : win.icon - 8; color: Theme.line }
		}

		component DockItem: Item {
			id: it
			property var app: null
			property var win_: null          // a minimised window
			property string special: ""
			property string path: ""         // a folder kept in the Dock
			property int slot: -1
			readonly property string folderPath: special === "downloads" ? Quickshell.env("HOME") + "/Downloads" : path
			readonly property string appId: app && app.entry ? app.entry.id : ""
			readonly property bool locked: isPinned && (win.lockAll || Shell.listHas("dock-locked", appId))
			// A separator the person added after this icon.
			readonly property int sepW: isPinned && Shell.listHas("dock-seps", appId) ? 9 + win.gap : 0
			property string label: app ? (app.entry ? Shell.appName(app.entry) : Shell.prettify(app.appId || "App")) : ""
			readonly property bool running: !!app && app.windows.length > 0
			readonly property bool isPinned: !!app && !!app.entry && Prefs.pinned.indexOf(app.entry.id) >= 0
			readonly property bool dragged: !!app && win.dragKey !== "" && app.key === win.dragKey
			// Where this icon's centre is when nothing is magnified, in window coordinates.
			readonly property real restW: visible ? win.icon + win.gap + sepW : 0
			readonly property real restCentre: {
				let total = 0, before = 0
				for (let i = 0; i < row.children.length; i++) {
					const c = row.children[i]
					if (c.restW === undefined) continue
					if (c === it) before = total
					total += c.restW
				}
				return (win.alongSize - total) / 2 + before + (restW - sepW) / 2
			}
			// Cosine-squared falloff, reaching a little over two icons to each side.
			readonly property real goal: {
				if (!win.magnifying) return 1
				const t = Math.abs(win.smoothX - restCentre) / (win.icon * 2.2)
				if (t >= 1) return 1
				const c = Math.cos(t * Math.PI / 2)
				return 1 + (win.maxScale - 1) * c * c
			}
			property real scaleNow: 1
			property real scaleV: 0
			onGoalChanged: motion.start()
			// One frame of the spring (angular speed 26, damping 0.9). True while it is still moving.
			function step(dt) {
				if (!Theme.motion) { scaleNow = goal; scaleV = 0; return false }
				let x = scaleNow, v = scaleV
				for (let left = dt; left > 0; left -= 1 / 240) {
					const h = Math.min(left, 1 / 240)
					v += (26 * 26 * (goal - x) - 2 * 0.9 * 26 * v) * h
					x += v * h
				}
				const done = Math.abs(goal - x) < 0.001 && Math.abs(v) < 0.01
				scaleNow = done ? goal : x
				scaleV = done ? 0 : v
				return !done
			}
			readonly property real size: win.icon * scaleNow
			width: win.vert ? size : size + win.gap + sepW
			height: win.vert ? size + win.gap + sepW : size

			// Icons glide aside while another one is dragged over them.
			readonly property real shift: {
				if (win.dragKey === "" || dragged || slot < 0 || !isPinned || win.dragOut) return 0
				if (win.dragFrom < slot && slot <= win.dragTo) return -win.slotW
				if (win.dragTo <= slot && slot < win.dragFrom) return win.slotW
				return 0
			}
			property real shiftNow: shift
			Behavior on shiftNow { NumberAnimation { duration: Theme.motion ? 200 : 0; easing.type: Easing.OutCubic } }

			// Launch bounce: a ball thrown 20 px up that keeps 55 % of its speed at each landing, in rounds that
			// repeat until the app's window appears (8 s at most).
			property real hop: 0
			property real hopV: 0
			property bool launching: false
			property real waited: 0
			function launch() {
				if (!Theme.motion || Prefs.opt("dock-bounce", true) === false) return
				launching = true; waited = 0; hopV = 322; ball.start()
			}
			// Bounces while the shell says this app is starting, however it was started (Dock, Applications, Spotlight).
			readonly property bool starting: !!app && !!app.entry && Shell.launching.indexOf(app.entry.id) >= 0 && !running
			onStartingChanged: { if (starting) launch(); else launching = false }
			Component.onCompleted: if (starting) launch()
			onRunningChanged: if (running) { launching = false; if (app && app.entry) Shell.launched(app.entry.id) }
			FrameAnimation {
				id: ball
				onTriggered: {
					const dt = Math.min(0.05, frameTime)
					it.waited += dt
					if (it.waited > 8) it.launching = false
					it.hop += (it.hopV - 0.5 * 2600 * dt) * dt
					it.hopV -= 2600 * dt
					if (it.hop <= 0) {
						const impact = Math.sqrt(Math.max(0, it.hopV * it.hopV + 2 * 2600 * it.hop))
						it.hop = 0
						it.hopV = impact * 0.55
						if (it.hopV < 50) {
							if (it.launching) it.hopV = 322
							else { it.hopV = 0; stop() }
						}
					}
				}
			}

			Item {
				id: face
				width: it.size; height: it.size
				readonly property real slid: it.shiftNow + (it.dragged ? win.dragAlong : 0)
				readonly property real out: it.hop + (it.dragged ? Math.max(0, win.dragAway) : 0)
				x: win.vert ? (win.side === "left" ? out : -out) : (parent.width - it.sepW - width) / 2 + slid
				y: win.vert ? (parent.height - it.sepW - height) / 2 + slid : -out
				z: it.dragged ? 10 : 0
				opacity: it.dragged && win.dragOut ? 0.55 : 1
				scale: ma.pressed && !it.dragged ? 0.88 : dropArea.containsDrag && dropArea.ok ? 1.12 : 1
				Behavior on scale { NumberAnimation { duration: ma.pressed ? 90 : 260; easing.type: Easing.OutCubic } }
				Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				AppIcon {
					anchors.fill: parent
					size: parent.width
					renderSize: Math.round(win.icon * Math.max(1, win.maxScale))   // prepared once at the largest size
					icon: it.special === "launchpad" ? "wacos-apps" : it.special === "trash" ? "wacos-trash" : it.special === "downloads" ? "wacos-down" : it.special === "folder" ? "folder"
						: it.win_ ? ((Shell.entryFor(it.win_.app) || {}).icon || it.win_.icon || "")
						: it.app ? (it.app.entry ? it.app.entry.icon : (it.app.icon || "")) : ""
				}
			}

			Rectangle {
				visible: it.running && Prefs.opt("dock-dots", true) !== false
				x: win.side === "left" ? -width - 2 : win.side === "right" ? it.width + 2 : face.x + (face.width - width) / 2
				y: win.vert ? face.y + (face.height - height) / 2 : it.height + 2
				width: 4; height: 4; radius: 2
				color: Theme.text
				opacity: 0.8
			}

			// Name label above the icon, with a small pointer, as on the Mac.
			Item {
				id: tipBox
				readonly property bool show: win.hovering && ma.containsMouse && it.label.length > 0 && win.dragKey === "" && Shell.panel !== "menu" && Shell.panel !== "stack" && win.peekItem !== it
				visible: opacity > 0.01
				opacity: show ? 1 : 0
				Behavior on opacity { NumberAnimation { duration: tipBox.show ? 0 : Theme.fast; easing.type: Easing.OutCubic } }
				x: win.side === "left" ? it.width + 12 + it.hop : win.side === "right" ? -width - 12 - it.hop : face.x + (face.width - width) / 2
				y: win.vert ? face.y + (face.height - height) / 2 : -height - 12 - it.hop
				width: Math.min(260, tip.implicitWidth + 24); height: 28
				Rectangle {
					width: 11; height: 11; rotation: 45; radius: 2
					x: win.side === "left" ? -width / 2 + 2 : win.side === "right" ? parent.width - width / 2 - 2 : (parent.width - width) / 2
					y: win.vert ? (parent.height - height) / 2 : parent.height - height / 2 - 2
					color: bubble.color
				}
				Rectangle {
					id: bubble
					anchors.fill: parent; radius: 9
					color: Theme.dark ? Qt.rgba(0.16, 0.16, 0.18, 0.92) : Qt.rgba(0.97, 0.97, 0.98, 0.94)
					border.width: 1; border.color: Theme.line
				}
				Text { id: tip; anchors.centerIn: parent; width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: it.label; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			}
			Rectangle {
				visible: it.sepW > 0
				x: win.vert ? (parent.width - width) / 2 : parent.width - it.sepW / 2 - 1
				y: win.vert ? parent.height - it.sepW / 2 - 1 : parent.height - height - 4
				width: win.vert ? win.icon - 8 : 1; height: win.vert ? 1 : win.icon - 8; color: Theme.line
			}

			// Files dropped on an icon: an app opens them, a folder takes them, the Trash throws them away.
			DropArea {
				id: dropArea
				anchors.fill: parent
				keys: ["text/uri-list"]
				readonly property bool ok: (!!it.app && !!it.app.entry) || it.folderPath !== "" || it.special === "trash"
				onDropped: e => {
					if (!e.hasUrls) return
					const files = e.urls.map(u => String(u).startsWith("file://") ? decodeURIComponent(String(u).slice(7)) : String(u))
					if (it.special === "trash") Shell.run(["wacos-fileop", "trash"].concat(files))
					else if (it.folderPath !== "") Shell.run(["wacos-fileop", e.proposedAction === Qt.CopyAction ? "copy" : "move", it.folderPath].concat(files))
					else if (it.app && it.app.entry) Shell.openWith(it.app.entry, files)
					e.accept()
				}
			}

			// "Remove" shown while an icon is held far above the Dock.
			Rectangle {
				visible: it.dragged && win.dragOut
				x: face.x + face.width / 2 - width / 2; y: face.y - 30
				width: rm.implicitWidth + 20; height: 24; radius: 12; color: Qt.rgba(0, 0, 0, 0.6)
				Text { id: rm; anchors.centerIn: parent; text: "Remove"; color: "#fff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			}

			function menuItems() {
				const m = []
				if (special === "trash") return [
					{ text: "Open", action: () => it.open() },
					{ separator: true },
					{ text: "Empty Trash", action: () => Shell.run(["wacos-fileop", "emptytrash"]) }]
				if (special === "downloads" || special === "folder") {
					const style = Prefs.opt("stack-style", "fan")
					const out = [{ head: "View content as" }]
					for (const v of [["fan", "Fan"], ["grid", "Grid"], ["list", "List"]]) out.push({ text: v[1], check: style === v[0], action: () => Prefs.setOpt("stack-style", v[0]) })
					out.push({ separator: true }, { text: "Open “" + it.label + "”", action: () => Shell.run(["wacos-app", "files", it.folderPath]) })
					if (special === "folder") out.push({ text: "Remove from Dock", off: win.lockAll, action: () => Shell.listSet("dock-stacks", it.path, false) })
					return out
				}
				if (special === "launchpad") return [{ text: "Open Applications", action: () => it.open() }]
				if (special === "window") return [
					{ text: "Show Window", action: () => it.open() },
					{ text: "Close", action: () => Shell.wm("close " + it.win_.id) }]
				for (const w of app.windows) {
					const id = w.id
					m.push({ text: w.title || it.label, check: w.active, action: () => Shell.wm("activate " + id) })
				}
				if (app.windows.length) m.push({ separator: true })
				if (app.entry) {
					const id = app.entry.id, e = app.entry
					const atLogin = (Prefs.opt("login-items", []) || []).indexOf(id) >= 0
					m.push({ head: "Options" })
					m.push({ text: "Keep in Dock", check: it.isPinned, off: it.locked, action: () => Shell.pin(id, !it.isPinned) })
					if (it.isPinned) {
						const lock = Shell.listHas("dock-locked", id), sep = Shell.listHas("dock-seps", id)
						m.push({ text: "Lock Position", check: it.locked, off: win.lockAll, action: () => Shell.listSet("dock-locked", id, !lock) })
						m.push({ text: sep ? "Remove Separator" : "Add Separator After", action: () => Shell.listSet("dock-seps", id, !sep) })
					}
					const hides = Shell.listHas("dock-hide-apps", id)
					m.push({ text: "Hide Dock While Using This App", check: hides, action: () => Shell.listSet("dock-hide-apps", id, !hides) })
					m.push({ text: "Open at Login", check: atLogin, action: () => Shell.setOpenAtLogin(e, !atLogin) })
					m.push({ separator: true })
					m.push({ text: running ? "New Window" : "Open", action: () => Shell.start(e) })
				}
				if (running) {
					const ws = app.windows.map(w => w.id)
					m.push({ text: "Hide", action: () => { for (const id of ws) Shell.wm("minimize " + id) } })
					m.push({ separator: true })
					m.push({ text: "Quit", action: () => { for (const id of ws) Shell.wm("close " + id) } })
					m.push({ text: "Force Quit…", action: () => Shell.run(["wacos-forcequit"]) })
				}
				return m
			}
			// This icon's place on the screen.
			function spot() { const p = face.mapToItem(null, 0, 0), o = win.origin(); return Qt.rect(p.x + o.x, p.y + o.y, face.width, face.height) }
			function open() {
				if (special === "launchpad") { Shell.toggle("launchpad"); return }
				if (special === "trash") { Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/.local/share/Trash/files"]); return }
				if (folderPath !== "") { Shell.openStack(folderPath, win.along(face.mapToItem(null, face.width / 2, face.height / 2)) + win.along(win.origin()), win.side); return }
				if (special === "window") { Shell.wm("activate " + win_.id); return }
				if (!running) Shell.start(app.entry, it.spot())
				else Shell.activateApp(app)
			}

			MouseArea {
				id: ma
				anchors.fill: parent
				hoverEnabled: true
				acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
				readonly property bool previews: it.running && Prefs.opt("dock-previews", true) !== false
					&& (Prefs.opt("preview-multi-only", true) === false || it.app.windows.length > 1)
				readonly property bool previewOnClick: Prefs.opt("preview-trigger", "hover") === "click"
				onContainsMouseChanged: {
					if (previews && !previewOnClick) win.peekAt(it, containsMouse)
					else if (previews) { if (!containsMouse) win.peekAt(it, false) }
					else if (containsMouse) win.peekAt(null, true)
					// Folders open on hover when Settings > Desktop & Dock says not to wait for a click.
					if (it.folderPath !== "" && Prefs.opt("fan-click", true) === false) {
						if (containsMouse && Shell.panel !== "stack") rest.restart(); else rest.stop()
					}
				}
				Timer { id: rest; interval: 350; onTriggered: if (ma.containsMouse && !(Shell.panel === "stack" && Shell.stackPath === it.folderPath)) it.open() }
				property real downX: 0
				property real downY: 0
				preventStealing: true
				// (Window coordinates: the row itself moves while the magnified icons shrink back.)
				onPressed: e => { const p = mapToItem(null, e.x, e.y); downX = p.x; downY = p.y }
				onPositionChanged: e => {
					if (!(pressedButtons & Qt.LeftButton) || !it.isPinned) return
					const p = mapToItem(null, e.x, e.y)
					if (it.locked) return
					if (win.dragKey === "" && Math.abs(p.x - downX) + Math.abs(p.y - downY) > 8) { win.dragFrom = Prefs.pinned.indexOf(it.app.entry.id); win.dragKey = it.app.key }
					if (it.dragged) {
						win.dragAlong = win.vert ? p.y - downY : p.x - downX
						win.dragAway = win.side === "left" ? p.x - downX : win.side === "right" ? downX - p.x : downY - p.y
					}
				}
				onReleased: e => { if (win.dragKey !== "") { win.endDrag(); moved = true } }
				onCanceled: win.endDrag()
				property bool moved: false
				onClicked: e => {
					if (moved) { moved = false; return }
					win.peekItem = null; win.peekNext = null; peekOpen.stop()
					if (e.button === Qt.RightButton) { Shell.openMenu(win.along(face.mapToItem(null, face.width / 2, face.height / 2)) + win.along(win.origin()), it.menuItems(), true, win.side); return }
					if (e.button === Qt.MiddleButton && it.app && it.app.entry) { Shell.start(it.app.entry); return }
					rest.stop()
					if (previews && previewOnClick && it.app.windows.length > 1) { win.peekNext = it; win.peekItem = it; return }
					it.open()
				}
			}
		}
	}
}
