import QtQuick
import Quickshell
import Quickshell.Wayland

// The Dynamic Island: one black shape at the top centre that grows, on springs, into whatever is going on:
// what is playing (with the lyric line), a live activity, a pop-up, an alert, the open Island with its tabs and
// Smart Stack, Siri, or dictation. Sizes and motion follow MacDock's Island (IslandTheme, IslandSheetMorph).
Scope {
	id: root
	readonly property bool shown: Prefs.showIsland && !Shell.locked
	readonly property real k: Isle.scale

	// Which face the shape wears. Later ones win.
	readonly property string face: {
		if (Isle.view === "siri") return "siri"
		if (Isle.view === "dictation") return "dictation"
		if (Isle.open) return "open"
		if (quick) return "quick"
		if (Isle.toast !== null) return "toast"
		if (Isle.pop !== null) return "pop"
		if (Isle.live !== "") return "live"
		if (peek) return "peek"
		return "idle"
	}
	property bool quick: false                // the long-press quick actions
	property bool peek: false                 // pointer resting on the music pill
	onFaceChanged: { if (face !== "idle" && face !== "peek") peek = false; if (face === "open" || face === "siri") Isle.live = ""; if (face !== "quick" && face !== "idle") quick = false }

	// Clicks beside the open Island close it.
	PanelWindow {
		visible: root.shown && ((Isle.open && !(Isle.hoverOpen && Isle.view === "")) || Isle.view === "siri" || root.quick || Isle.live !== "")
		anchors { top: true; bottom: true; left: true; right: true }
		exclusionMode: ExclusionMode.Ignore
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-island-away"
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { Isle.close(); root.quick = false } }
	}

	IslandPinned {}

	PanelWindow {
		id: win
		visible: root.shown
		// "island-monitor": which display carries the Island (0 is the main one).
		screen: Quickshell.screens[Math.min(Quickshell.screens.length - 1, Isle.num("island-monitor", 0))]
		anchors { top: true }
		margins { top: 0 }
		exclusionMode: ExclusionMode.Ignore
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.namespace: "wacos-island"
		WlrLayershell.keyboardFocus: (Isle.view === "siri" || Isle.view === "search" || Isle.view === "calc" || (Isle.open && Isle.tab === "note")) ? WlrKeyboardFocus.Exclusive
			: Isle.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
		// The window is only as tall as the shape needs, in three steps, so an idle Island holds a small surface.
		readonly property real need: Math.max(hs.target, hs.value) * root.k + 60
		implicitWidth: Math.ceil(540 * root.k)
		implicitHeight: need <= 170 ? 170 : need <= 430 ? 430 : Math.ceil(Math.max(880, need))
		mask: Region { item: shape; Region { item: bubble.visible ? bubble : null } }
		// tell the menu bar what the Island covers
		readonly property real half: !root.shown || shape.opacity === 0 ? 0 : shape.width * press.value * root.k / 2
		Binding { target: Isle; property: "reachLeft"; value: win.half }
		Binding { target: Isle; property: "reachRight"; value: win.half + (bubble.visible ? (bubble.width + 6) * root.k : 0) }
		Binding { target: Isle; property: "winLeft"; value: win.screen ? (win.screen.width - win.width) / 2 : 0 }
		Binding { target: Isle; property: "screenName"; value: win.screen ? win.screen.name : "" }
		BackgroundEffect.blurRegion: Region { item: win.glassOn ? shape : null; radius: shape.radius }
		readonly property bool glassOn: Isle.glass !== "off" && shape.openness > 0.02

		// ---- target size of each face, in design units ----
		readonly property real idleH: Theme.barHeight - 6
		readonly property string idleShape: Isle.str("island-idle-shape", "pill")
		readonly property bool busy: pill.hasContent
		readonly property size want: {
			switch (root.face) {
			case "open": return Qt.size(sheet.item ? sheet.item.naturalWidth : 440, sheet.item ? sheet.item.naturalHeight : 300)
			case "siri": return Qt.size(siri.item ? siri.item.naturalWidth : 80, siri.item ? siri.item.naturalHeight : 80)
			case "dictation": return Qt.size(dictation.item ? dictation.item.naturalWidth : 200, 44)
			case "quick": return Qt.size(quickRow.implicitWidth + 28, 56)
			case "toast": return Qt.size(toast.naturalWidth, toast.naturalHeight)
			case "pop": return Qt.size(pop.naturalWidth, 56)
			case "peek": return Qt.size(380, 136)
			case "live": return Qt.size(380, live.item ? live.item.implicitHeight : 112)
			default:
				if (busy) return Qt.size(pill.naturalWidth, idleH)
				return idleShape === "dot" ? Qt.size(idleH, idleH) : idleShape === "time" ? Qt.size(pill.naturalWidth, idleH) : Qt.size(92, idleH)
			}
		}
		// MacDock's springs: a small iOS bounce that settles at once, never dipping under the closed size.
		readonly property real idleW: busy ? pill.naturalWidth : idleShape === "dot" ? idleH : idleShape === "time" ? pill.naturalWidth : 92
		readonly property bool closing: root.face === "idle"
		Spring { id: ws; omega: 22; zeta: 0.78; floor: Math.min(win.idleW, win.want.width); target: win.want.width; Component.onCompleted: snap(win.want.width) }
		Spring { id: hs; omega: 22; zeta: 0.78; floor: win.idleH; target: win.want.height; Component.onCompleted: snap(win.want.height) }
		Spring { id: press; omega: 30; zeta: 0.6; rest: 0.001; value: 1; target: 1 }

		function hoverOpens() { if (hover.hovered && root.face === "idle") Isle.hoverIn() }
		// (a pop-up that ends under the pointer makes way for the opened Island)
		Connections { target: root; function onFaceChanged() { if (root.face === "idle" && !Isle.mac) Qt.callLater(win.hoverOpens) } }

		Item {
			id: stage
			anchors.horizontalCenter: parent.horizontalCenter
			y: 0
			width: 540; height: win.height / root.k
			scale: root.k
			transformOrigin: Item.Top

			// A soft shadow under the opened shape: thin layers that add up, so it has no edge.
			Repeater {
				model: 4
				Rectangle {
					required property int index
					anchors.horizontalCenter: shape.horizontalCenter
					y: shape.y - index * 3 + 4
					width: shape.width + index * 6; height: shape.height + index * 6
					radius: shape.radius + index * 3
					color: Qt.rgba(0, 0, 0, 0.05 * shape.openness)
					visible: shape.openness > 0.02 && Theme.motion
				}
			}

			// A second Live Activity, in its own bubble beside the Island.
			Rectangle {
				id: bubble
				readonly property var act: Isle.activities.find(a => a.id === Isle.beside) || null
				visible: root.face === "idle" && Isle.beside !== "" && shape.opacity > 0
				x: shape.x + shape.width + 6; y: shape.y
				width: shape.height; height: shape.height; radius: height / 2; color: "#000000"; clip: true
				Image { anchors { fill: parent; margins: 4 } visible: Isle.beside === "media"; source: visible && Isle.player ? Isle.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64) }
				Ico { anchors.centerIn: parent; visible: bubble.act !== null || (Isle.player !== null && String(Isle.player.trackArtUrl) === ""); name: bubble.act ? (bubble.act.icon || "info") : "music"; size: 14; color: bubble.act ? (bubble.act.tint || "#ffffff") : "#ffffff" }
				TapHandler { onTapped: Isle.live = Isle.beside }
			}

			Rectangle {
				id: shape
				anchors.horizontalCenter: parent.horizontalCenter
				// Closed it sits inside the menu bar; opened it hangs a little below the screen edge.
				y: 3 + Math.min(1, openness * 2) * 1
				width: Math.max(8, ws.value); height: Math.max(8, hs.value)
				radius: root.face === "siri" && siri.item && (siri.item.mode === "listening" || siri.item.mode === "thinking") ? height / 2 : Math.min(height / 2, root.face === "toast" ? 44 : 34)
				scale: press.value
				transformOrigin: Item.Top
				// 0 closed .. 1 fully open: drives the glass and the shadow.
				readonly property real openness: Math.max(0, Math.min(1, (height - 60) / 120))
				// Off: solid black. Frosted and Liquid: black that turns into dark glass as it opens.
				color: Isle.glass === "off" ? "#000000" : Qt.rgba(0, 0, 0, 1 - openness * (Isle.glass === "liquid" ? 0.48 : 0.31))
				opacity: win.idleShape === "hidden" && root.face === "idle" && !win.busy && !hover.hovered ? 0 : 1
				Behavior on opacity { NumberAnimation { duration: Theme.normal } }
				clip: true

				// an app you chose sends a notification: the edge breathes in the accent colour
				Rectangle {
					id: glow
					readonly property bool glows: Isle.toast !== null && Isle.str("island-glow-apps", "").toLowerCase().split(",").map(s => s.trim()).indexOf(String(Isle.toast.appName).toLowerCase()) >= 0
					anchors.fill: parent; z: 5; radius: shape.radius; color: "transparent"; visible: glows
					border { width: 2; color: Theme.accent }
					SequentialAnimation on opacity { running: glow.visible && Theme.motion; loops: Animation.Infinite; NumberAnimation { from: 1; to: 0.25; duration: 700 } NumberAnimation { to: 1; duration: 700 } }
				}
				Loader {
					anchors.fill: parent
					active: Isle.glass === "liquid" && Prefs.glassRim && shape.openness > 0.5
					sourceComponent: GlassRim { radius: shape.radius; strength: 0.7 }
				}

				HoverHandler {
					id: hover
					onHoveredChanged: {
						Isle.hovering = hovered; Isle.holdToast(hovered); Isle.holdPop(hovered)
						if (hovered) { if (!Isle.mac) win.hoverOpens(); else peekTimer.restart() }
						else { peekTimer.stop(); leaveTimer.restart() }
					}
				}
				Timer { id: peekTimer; interval: 350; onTriggered: if (root.face === "idle" && Isle.player !== null && Isle.on("island-media") && Isle.headline === null) root.peek = true }
				Timer { id: leaveTimer; interval: 700; onTriggered: if (!hover.hovered) root.peek = false }
				TapHandler {
					enabled: root.face === "idle" || root.face === "pop" || root.face === "peek"
					onPressedChanged: if (pressed && Isle.on("island-tap-pulse")) { press.value = 0.96; press.kick(0.6) }
					onTapped: { root.peek = false; Isle.tap() }
					onLongPressed: if (Isle.on("island-quickbar")) root.quick = true
				}
				// Pull the Island downwards, with the pointer or a finger, to open it (macOS: Search and Siri).
				DragHandler {
					enabled: Isle.mac && Isle.on("island-gestures") && (root.face === "idle" || root.face === "pop" || root.face === "peek" || root.face === "live")
					target: null
					xAxis.enabled: false
					property bool done: false
					onActiveChanged: if (!active) done = false
					onActiveTranslationChanged: if (active && !done && activeTranslation.y > 22) { done = true; root.peek = false; Isle.pull() }
				}
				// Two fingers on the touchpad, or the wheel: down opens, up closes. Content inside takes sideways moves.
				WheelHandler {
					acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
					enabled: Isle.on("island-gestures") && Isle.view === ""
					property real travel: 0
					property real last: 0
					onWheel: e => {
						const now = Date.now(); if (now - last > 250) travel = 0; last = now
						const natural = Isle.str("island-gesture-natural", "system")
						let dy = e.pixelDelta.y !== 0 ? e.pixelDelta.y : e.angleDelta.y / 4
						if (Math.abs(e.pixelDelta.x) > Math.abs(dy) * 1.2 || (e.pixelDelta.y === 0 && Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y))) return
						if (natural === "off") dy = -dy
						travel += dy
						// content follows the fingers: fingers down (dy > 0 with natural scrolling) pulls the Island open
						if (!Isle.open && travel > 24) { travel = 0; root.peek = false; if (Isle.mac) Isle.pull(); else Isle.toggle() }
						else if (Isle.open && travel < -40 && (!sheet.item || sheet.item.atTop)) { travel = 0; Isle.close() }
					}
				}
				PinchHandler {
					enabled: Isle.on("island-pinch") && Isle.view === ""
					target: null
					onActiveScaleChanged: {
						if (activeScale < 0.75 && Isle.open) Isle.close()
						else if (activeScale > 1.3 && !Isle.open) Isle.toggle()
					}
				}
				// Files dragged onto the Island go on the shelf.
				DropArea {
					anchors.fill: parent
					enabled: Isle.on("island-shelf")
					onEntered: d => { if (d.hasUrls && !Isle.open) Isle.show("files") }
					onDropped: d => { if (d.hasUrls) { Isle.shelve(d.urls); Isle.show("files") } }
				}

				// ---- the faces: each drawn once at its full size, scaled to the moving shape and faded ----
				IslandPill { id: pill; lit: root.face === "idle"; shapeW: shape.width; shapeH: shape.height; idleShape: win.idleShape; idleH: win.idleH }
				IslandPop { id: pop; lit: root.face === "pop"; shapeW: shape.width; shapeH: shape.height; idleW: win.idleW; idleH: win.idleH; closing: win.closing }
				IslandToast { id: toast; lit: root.face === "toast"; shapeW: shape.width; shapeH: shape.height; idleW: win.idleW; idleH: win.idleH; closing: win.closing }
				IslandFace {
					id: peekFace
					lit: root.face === "peek"; swell: true; shapeW: shape.width; shapeH: shape.height; idleW: win.idleW; idleH: win.idleH; closing: win.closing
					naturalWidth: 380; naturalHeight: 136
					Loader {
						id: peekLoad
						anchors.horizontalCenter: parent.horizontalCenter
						active: root.peek || peekFace.alive
						width: 380; height: 136
						sourceComponent: IslandMedia { compact: true }
					}
				}
				IslandFace {
					id: liveFace
					lit: root.face === "live"; swell: true; shapeW: shape.width; shapeH: shape.height; idleW: win.idleW; idleH: win.idleH; closing: win.closing
					naturalWidth: 380; naturalHeight: live.item ? live.item.implicitHeight : 112
					Loader {
						id: live
						anchors.horizontalCenter: parent.horizontalCenter
						active: Isle.live !== "" || liveFace.alive
						source: "IslandLive.qml"
					}
				}
				// Long press: quick actions.
				Row {
					id: quickRow
					anchors.centerIn: parent
					spacing: 8
					opacity: root.face === "quick" ? 1 : 0
					visible: opacity > 0
					Behavior on opacity { NumberAnimation { duration: 160 } }
					Repeater {
						model: [
							{ icon: "viewfinder", tip: "Screenshot", run: () => Quickshell.execDetached(["wacos-screenshot"]) },
							{ icon: "pen", tip: "Quick note", run: () => Isle.show("note") },
							{ icon: "timer", tip: "Timer", run: () => Isle.show("stopwatch") },
							{ icon: "calc", tip: "Calculator", run: () => { Isle.show("controls"); Isle.view = "calc" } },
							{ icon: "mic", tip: "Dictation", run: () => { Isle.view = "dictation" } },
							{ icon: "sparkle", tip: "Siri", run: () => { Isle.open = false; Isle.view = "siri" } },
							{ icon: "moon", tip: "Do Not Disturb", run: () => { Shell.doNotDisturb = !Shell.doNotDisturb } }
						].filter(a => Isle.str("island-quick-actions", "").trim() === "" || Isle.str("island-quick-actions", "").toLowerCase().indexOf(a.tip.toLowerCase()) >= 0)
						IslandButton { required property var modelData; icon: modelData.icon; size: 36; onClicked: { root.quick = false; modelData.run() } }
					}
				}
				IslandFace {
					id: sheetFace
					lit: root.face === "open"; swell: false; shapeW: shape.width; shapeH: shape.height; idleW: win.idleW; idleH: win.idleH; closing: win.closing
					naturalWidth: sheet.item ? sheet.item.naturalWidth : 440; naturalHeight: sheet.item ? sheet.item.naturalHeight : 300
					Loader {
						id: sheet
						anchors.horizontalCenter: parent.horizontalCenter
						active: Isle.open || sheetFace.alive
						source: "IslandSheet.qml"
					}
				}
				Loader {
					id: siri
					active: Isle.view === "siri" || opacity > 0
					anchors.horizontalCenter: parent.horizontalCenter
					opacity: root.face === "siri" ? 1 : 0
					scale: item ? Math.min(1, shape.width / item.naturalWidth, shape.height / item.naturalHeight) : 1
					transformOrigin: Item.Top
					Behavior on opacity { NumberAnimation { duration: root.face === "siri" ? 200 : 140; easing.type: Easing.OutQuad } }
					source: "Siri.qml"
				}
				Loader {
					id: dictation
					active: Isle.view === "dictation" || opacity > 0 || (Speech.user === "dictation" && (Speech.state === "listening" || Speech.state === "loading"))
					anchors.horizontalCenter: parent.horizontalCenter
					opacity: root.face === "dictation" ? 1 : 0
					scale: item ? Math.min(1, shape.width / item.naturalWidth, shape.height / 44) : 1
					transformOrigin: Item.Top
					Behavior on opacity { NumberAnimation { duration: root.face === "dictation" ? 200 : 140; easing.type: Easing.OutQuad } }
					source: "Dictation.qml"
				}
			}
		}
		Shortcut { sequences: ["Escape"]; enabled: Isle.open || Isle.view !== "" || Isle.live !== ""; onActivated: Isle.close() }
	}
}
