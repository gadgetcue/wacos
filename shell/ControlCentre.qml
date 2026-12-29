import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Bluetooth

// Control Centre, drawn to MacDock's measurements (CcLayout.cs and Panels.cs): a grid of
// 64 point units with 12 point gaps, clear glass capsules that stay dark in light mode,
// and a white circle with a coloured glyph for a switch that is on.
//
// Every tile is placed by hand, directly inside this item. The blur regions below are built
// from those places: a region that follows a tile nested in layouts goes stale when only a
// parent of the tile moves.
Item {
	id: cc

	readonly property int unit: 64
	readonly property int gap: 12
	readonly property int half: 2 * unit + gap          // two units wide: 140
	readonly property int step: unit + gap
	readonly property color tint: Qt.rgba(30 / 255, 30 / 255, 34 / 255, Theme.tileAlpha)

	width: 2 * half + gap                               // four units: 292
	height: tEdit.y + tEdit.height

	// ---- which controls, in which order and size (Edit Controls, after MacDock's CcLayout) ----
	// On a grid of four columns; each control takes the first free place that holds it, in list order.
	readonly property var catalogue: ({
		play: { name: "Now Playing", icon: "play", sizes: ["2x2"] },
		wifi: { name: "Wi-Fi", icon: "wifi", sizes: ["2x1", "1x1"] },
		bt: { name: "Bluetooth", icon: "bt", sizes: ["2x1", "1x1"] },
		files: { name: "Files", icon: "airdrop", sizes: ["2x1", "1x1"] },
		focus: { name: "Focus", icon: "moon", sizes: ["2x1", "1x1"] },
		night: { name: "Night Light", icon: "sun", sizes: ["2x1", "1x1"] },
		disp: { name: "Displays", icon: "display", sizes: ["2x1", "1x1"] },
		shot: { name: "Screenshot", icon: "image", sizes: ["2x1", "1x1"] },
		timer: { name: "Timer", icon: "clock", sizes: ["2x1", "1x1"] },
		dark: { name: "Dark Mode", icon: "moon", sizes: ["2x1", "1x1"] },
		lock: { name: "Lock Screen", icon: "lock", sizes: ["2x1", "1x1"] },
		stage: { name: "Stage Manager", icon: "grid", sizes: ["2x1", "1x1"] },
		calc: { name: "Calculator", icon: "plus", sizes: ["1x1", "2x1"] },
		settings: { name: "Settings", icon: "gear", sizes: ["1x1", "2x1"] },
		bright: { name: "Display Brightness", icon: "sun", sizes: ["4x1"] },
		sound: { name: "Sound", icon: "vol", sizes: ["4x1"] }
	})
	readonly property var standard: ["play", "wifi", "bt", "files", "focus", "night", "disp", "shot", "timer", "dark", "lock", "bright", "sound"]
	property bool editing: false
	onVisibleChanged: if (!visible) editing = false
	readonly property var layout: {
		const saved = Prefs.opt("cc-layout", null)
		if (!saved) return standard.map(id => ({ id: id, size: catalogue[id].sizes[0] }))
		return saved.filter(i => catalogue[i.id]).map(i => ({ id: i.id, size: catalogue[i.id].sizes.indexOf(i.size) >= 0 ? i.size : catalogue[i.id].sizes[0] }))
	}
	function save(list) { Prefs.setOpt("cc-layout", list) }
	readonly property var places: {
		const out = {}, used = {}
		let rows = 0
		for (const item of layout) {
			const w = Number(item.size[0]), h = Number(item.size[2])
			let found = null
			for (let r = 0; !found; r++) for (let c = 0; c + w <= 4 && !found; c++) {
				let free = true
				for (let y = r; y < r + h; y++) for (let x = c; x < c + w; x++) if (used[x + "," + y]) free = false
				if (free) found = [c, r]
			}
			for (let y = found[1]; y < found[1] + h; y++) for (let x = found[0]; x < found[0] + w; x++) used[x + "," + y] = true
			rows = Math.max(rows, found[1] + h)
			out[item.id] = { x: found[0] * step, y: found[1] * step, w: w * unit + (w - 1) * gap, h: h * unit + (h - 1) * gap }
		}
		out.rows = rows
		return out
	}
	function place(id) { return places[id] || { x: 0, y: 0, w: half, h: unit } }

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var bt: Bluetooth.defaultAdapter
	readonly property bool hasWifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
	readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

	// What the compositor should blur: one rounded shape for each tile.
	readonly property Region blur: Region {
		regions: [rPlay, rFiles, rNight, rShot, rDark, rWifi, rBt, rFocus, rDisp, rTimer, rLock, rStage, rCalc, rSettings, rBright, rSound, rEdit, rAdd]
	}
	component Spot: Region {
		property Item tile
		x: Math.round(cc.x + tile.x); y: Math.round(cc.y + tile.y)
		width: tile.visible ? tile.width : 0; height: tile.visible ? tile.height : 0
		radius: tile.radius
	}
	Spot { id: rPlay; tile: tPlay }
	Spot { id: rFiles; tile: tFiles }
	Spot { id: rNight; tile: tNight }
	Spot { id: rShot; tile: tShot }
	Spot { id: rDark; tile: tDark }
	Spot { id: rWifi; tile: tWifi }
	Spot { id: rBt; tile: tBt }
	Spot { id: rFocus; tile: tFocus }
	Spot { id: rDisp; tile: tDisp }
	Spot { id: rTimer; tile: tTimer }
	Spot { id: rLock; tile: tLock }
	Spot { id: rBright; tile: bright }
	Spot { id: rSound; tile: sound }
	Spot { id: rEdit; tile: tEdit }
	Spot { id: rStage; tile: tStage }
	Spot { id: rCalc; tile: tCalc }
	Spot { id: rSettings; tile: tSettings }
	Spot { id: rAdd; tile: tAdd }

	// While editing, a click in a gap must not close the panel.
	MouseArea { visible: cc.editing; anchors { fill: parent; margins: -8 } }

	component Capsule: Glass {
		color: cc.tint
		radius: height / 2
		MouseArea { anchors.fill: parent }
	}

	// A capsule with a round badge and one or two lines of text. Clicking the badge flips the
	// switch; clicking the text opens its settings where there are any, as in MacDock.
	component Toggle: Capsule {
		id: tg
		property string icon
		property string title
		property string sub: ""
		property bool on
		property color accent: "#0a84ff"
		property var more: null          // a function, when the text has a page of its own
		signal toggled()
		// A two word name with no status sits on two rows.
		readonly property int space: title.indexOf(" ")
		readonly property bool split: sub.length === 0 && space > 0
		readonly property bool small: width < cc.half
		height: cc.unit
		scale: press.pressed || textPress.pressed ? 0.97 : 1
		Behavior on scale { NumberAnimation { duration: press.pressed || textPress.pressed ? 90 : 260; easing.type: Easing.OutCubic } }
		// The badge's icon plays a short pulse when the switch is clicked (550 ms in MacDock).
		SequentialAnimation {
			id: pulse
			NumberAnimation { target: badgeIco; property: "scale"; to: 1.28; duration: Theme.motion ? 180 : 0; easing.type: Easing.OutCubic }
			NumberAnimation { target: badgeIco; property: "scale"; to: 1; duration: Theme.motion ? 370 : 0; easing.type: Easing.OutCubic }
		}
		onToggled: if (Prefs.opt("cc-icon-anim", true) !== false) pulse.restart()
		Rectangle {
			id: badge
			x: tg.small ? (tg.width - width) / 2 : 12; anchors.verticalCenter: parent.verticalCenter
			width: 40; height: 40; radius: 20
			color: tg.on ? Qt.rgba(1, 1, 1, 245 / 255) : Qt.rgba(1, 1, 1, 40 / 255)
			Behavior on color { ColorAnimation { duration: Theme.normal } }
			Ico { id: badgeIco; anchors.centerIn: parent; name: tg.icon; size: 19; color: tg.on ? tg.accent : "#ffffff"; stroke: 1.9 }
		}
		Column {
			visible: !tg.small
			x: 58; anchors.verticalCenter: parent.verticalCenter
			width: tg.width - 66
			spacing: 1
			Text {
				width: parent.width; elide: Text.ElideRight
				text: tg.split ? tg.title.slice(0, tg.space) : tg.title
				color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold }
				fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
			}
			Text {
				width: parent.width; elide: Text.ElideRight
				visible: text.length > 0
				text: tg.split ? tg.title.slice(tg.space + 1) : tg.sub
				color: "#ffffff"; opacity: 175 / 255; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
				fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
			}
		}
		MouseArea { id: textPress; visible: !tg.small; anchors { fill: parent; leftMargin: 56 } onClicked: tg.more ? tg.more() : tg.toggled() }
		MouseArea { id: press; width: tg.small ? parent.width : 56; height: parent.height; onClicked: tg.toggled() }
	}

	// A card with a title and a slider.
	component Slide: Capsule {
		id: sl
		property string title
		property string icon
		property string iconEnd
		property real value
		property var more: null          // the round button at the right end
		signal moved(real v)
		width: cc.width
		height: cc.unit
		radius: 26
		Text { x: 20; y: 9; text: sl.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
		Item {
			id: track
			x: 36; y: 40; height: 6
			width: sl.width - x - (sl.more ? 78 : 38)
			Rectangle { anchors.fill: parent; radius: 3; color: Qt.rgba(1, 1, 1, 56 / 255) }
			Rectangle {
				visible: sl.value > 0
				width: Math.max(height, parent.width * sl.value); height: parent.height; radius: 3
				color: "#ffffff"
			}
			MouseArea {
				anchors { fill: parent; margins: -10 }
				function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 10) / track.width))) }
				onPressed: e => set(e)
				onPositionChanged: e => set(e)
			}
		}
		Ico { x: 13; y: 37; name: sl.icon; size: 12; color: "#ffffff" }
		Ico { x: track.x + track.width + 10; y: 35; name: sl.iconEnd; size: 16; color: "#ffffff" }
		Rectangle {
			visible: !!sl.more
			x: sl.width - 44; y: 28
			width: 30; height: 30; radius: 15
			color: Qt.rgba(1, 1, 1, 40 / 255)
			Ico { anchors.centerIn: parent; name: "display"; size: 15; color: "#ffffff" }
			MouseArea { anchors.fill: parent; onClicked: if (sl.more) sl.more() }
		}
	}

	GlassShadow { tile: tPlay }
	GlassShadow { tile: tWifi }
	GlassShadow { tile: tBt }
	GlassShadow { tile: tFiles }
	GlassShadow { tile: tFocus }
	GlassShadow { tile: tNight }
	GlassShadow { tile: tDisp }
	GlassShadow { tile: tShot }
	GlassShadow { tile: tTimer }
	GlassShadow { tile: tDark }
	GlassShadow { tile: tLock }
	GlassShadow { tile: bright }
	GlassShadow { tile: sound }
	GlassShadow { tile: tEdit }
	GlassShadow { tile: tStage }
	GlassShadow { tile: tCalc }
	GlassShadow { tile: tSettings }
	GlassShadow { tile: tAdd }

	// Now Playing: two units square, at the top of the left column.
	Capsule {
		id: tPlay
		x: cc.place("play").x; y: cc.place("play").y; width: cc.place("play").w; visible: !!cc.places["play"]; height: cc.half
		radius: 26
		Rectangle {
			x: 18; y: 16; width: 44; height: 44; radius: 10
			color: Qt.rgba(1, 1, 1, 52 / 255)
			clip: true
			Image { anchors.fill: parent; source: cc.player && cc.player.trackArtUrl ? cc.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
		}
		Column {
			x: 72; y: 38 - height / 2
			width: tPlay.width - 84
			Text { width: parent.width; elide: Text.ElideRight; text: cc.player && cc.player.trackTitle ? cc.player.trackTitle : "Not Playing"; color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11 }
			Text { width: parent.width; elide: Text.ElideRight; visible: text.length > 0; text: cc.player && cc.player.trackArtist ? cc.player.trackArtist : ""; color: "#ffffff"; opacity: 150 / 255; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		}
		Repeater {
			model: [["rew", -42, () => { if (cc.player) cc.player.previous() }],
				["play", 0, () => { if (cc.player) cc.player.togglePlaying() }],
				["ffwd", 42, () => { if (cc.player) cc.player.next() }]]
			Item {
				id: pb
				required property var modelData
				x: tPlay.width / 2 + modelData[1] - width / 2; y: tPlay.height - 34 - height / 2
				width: 40; height: 36
				Ico {
					anchors.centerIn: parent
					name: pb.modelData[0] === "play" ? (cc.player && cc.player.isPlaying ? "pausefill" : "playfill") : pb.modelData[0]
					size: 22; color: "#ffffff"; stroke: 0.1; filled: true
				}
				MouseArea { anchors.fill: parent; onClicked: pb.modelData[2]() }
			}
		}
	}

	Toggle {
		id: tWifi
		x: cc.place("wifi").x; y: cc.place("wifi").y; width: cc.place("wifi").w; visible: !!cc.places["wifi"]
		icon: cc.hasWifi ? "wifi" : "ethernet"; title: cc.hasWifi ? "Wi-Fi" : "Network"
		on: cc.hasWifi ? Networking.wifiEnabled : Networking.devices.values.some(d => d.connected)
		sub: cc.hasWifi ? (Networking.wifiEnabled ? "On" : "Off") : (on ? "Connected" : "Not connected")
		more: () => Shell.openSettings("network")
		onToggled: { if (cc.hasWifi) Networking.wifiEnabled = !Networking.wifiEnabled; else Shell.openSettings("network") }
	}
	Toggle {
		id: tBt
		x: cc.place("bt").x; y: cc.place("bt").y; width: cc.place("bt").w; visible: !!cc.places["bt"]
		icon: "bt"; title: "Bluetooth"
		on: cc.bt ? cc.bt.enabled : false
		sub: cc.bt ? (cc.bt.enabled ? "On" : "Off") : "No adapter"
		more: () => Shell.openSettings("bluetooth")
		onToggled: { if (cc.bt) cc.bt.enabled = !cc.bt.enabled; else Shell.openSettings("bluetooth") }
	}
	Toggle {
		id: tFiles
		x: cc.place("files").x; y: cc.place("files").y; width: cc.place("files").w; visible: !!cc.places["files"]
		icon: "airdrop"; title: "Files"
		onToggled: { Shell.close(); Shell.run(["wacos-app", "files"]) }
	}
	Toggle {
		id: tFocus
		x: cc.place("focus").x; y: cc.place("focus").y; width: cc.place("focus").w; visible: !!cc.places["focus"]
		icon: "moon"; title: "Focus"; accent: "#5e5ce6"
		on: Shell.doNotDisturb; sub: Shell.doNotDisturb ? "On" : "Off"
		onToggled: Shell.doNotDisturb = !Shell.doNotDisturb
	}
	Toggle {
		id: tNight
		x: cc.place("night").x; y: cc.place("night").y; width: cc.place("night").w; visible: !!cc.places["night"]
		icon: "sun"; title: "Night Light"; accent: "#ff9500"
		on: Prefs.nightLight; sub: Prefs.nightLight ? "On" : "Off"
		onToggled: Prefs.nightLight = !Prefs.nightLight
	}
	Toggle {
		id: tDisp
		x: cc.place("disp").x; y: cc.place("disp").y; width: cc.place("disp").w; visible: !!cc.places["disp"]
		icon: "display"; title: "Displays"
		onToggled: Shell.openSettings("displays")
	}
	Toggle {
		id: tShot
		x: cc.place("shot").x; y: cc.place("shot").y; width: cc.place("shot").w; visible: !!cc.places["shot"]
		icon: "image"; title: "Screenshot"; sub: "Capture screen"
		onToggled: { Shell.close(); Shell.run(["wacos-screenshot"]) }
	}
	Toggle {
		id: tTimer
		x: cc.place("timer").x; y: cc.place("timer").y; width: cc.place("timer").w; visible: !!cc.places["timer"]
		icon: "clock"; title: "Timer"; accent: "#ff9500"
		on: Shell.timerRunning
		sub: Shell.timerRunning ? Shell.timerText : "Start"
		onToggled: Shell.timerToggle()
	}
	Toggle {
		id: tDark
		x: cc.place("dark").x; y: cc.place("dark").y; width: cc.place("dark").w; visible: !!cc.places["dark"]
		icon: "moon"; title: "Dark Mode"; accent: "#1c1c1e"
		on: Theme.dark; sub: Theme.dark ? "On" : "Off"
		onToggled: Prefs.dark = !Prefs.dark
	}
	Toggle {
		id: tLock
		x: cc.place("lock").x; y: cc.place("lock").y; width: cc.place("lock").w; visible: !!cc.places["lock"]
		icon: "lock"; title: "Lock Screen"
		onToggled: { Shell.close(); Shell.locked = true }
	}
	Slide {
		id: bright
		x: cc.place("bright").x; y: cc.place("bright").y; width: cc.place("bright").w; visible: !!cc.places["bright"]
		title: "Display"; icon: "sun"; iconEnd: "sun"
		value: Isle.brightness >= 0 ? Isle.brightness : 1   // the screen's real level, once it has been read
		onMoved: v => Isle.setBrightness(v)
	}
	Slide {
		id: sound
		x: cc.place("sound").x; y: cc.place("sound").y; width: cc.place("sound").w; visible: !!cc.places["sound"]
		title: "Sound"; icon: "mute"; iconEnd: "vol"
		value: cc.sink && cc.sink.audio ? Math.min(1, cc.sink.audio.volume) : 0
		more: () => Shell.openSettings("sound")
		onMoved: v => { if (cc.sink && cc.sink.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
	}
	Toggle {
		id: tStage
		x: cc.place("stage").x; y: cc.place("stage").y; width: cc.place("stage").w; visible: !!cc.places["stage"]
		icon: "grid"; title: "Stage Manager"
		on: Stage.on; sub: Stage.on ? "On" : "Off"
		onToggled: { Shell.close(); Stage.toggle() }
	}
	Toggle {
		id: tCalc
		x: cc.place("calc").x; y: cc.place("calc").y; width: cc.place("calc").w; visible: !!cc.places["calc"]
		icon: "plus"; title: "Calculator"
		onToggled: { Shell.close(); Shell.run(["wacos-app", "calculator"]) }
	}
	Toggle {
		id: tSettings
		x: cc.place("settings").x; y: cc.place("settings").y; width: cc.place("settings").w; visible: !!cc.places["settings"]
		icon: "gear"; title: "Settings"
		onToggled: Shell.openSettings("general")
	}

	// ---- editing: every control can be dragged to another place, made smaller, or removed ----
	Repeater {
		model: cc.editing ? cc.layout : []
		Item {
			id: ed
			required property var modelData
			required property int index
			readonly property var at: cc.place(modelData.id)
			x: at.x; y: at.y; width: at.w; height: at.h
			z: 10
			Rectangle { anchors.fill: parent; radius: Math.min(26, height / 2); color: "transparent"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, drag.pressed ? 0.9 : 0.35) }
			MouseArea {
				id: drag
				anchors.fill: parent
				preventStealing: true
				// Dropped onto another control: it takes that one's place in the list.
				onReleased: e => {
					const p = mapToItem(cc, e.x, e.y)
					const to = cc.layout.findIndex(i => { const q = cc.place(i.id); return p.x >= q.x && p.x < q.x + q.w && p.y >= q.y && p.y < q.y + q.h })
					if (to < 0 || to === ed.index) return
					const list = cc.layout.slice(), one = list.splice(ed.index, 1)[0]
					list.splice(to, 0, one)
					cc.save(list)
				}
			}
			Rectangle {
				x: -5; y: -5; width: 20; height: 20; radius: 10; color: "#d0d0d4"
				Rectangle { anchors.centerIn: parent; width: 9; height: 2; radius: 1; color: "#1c1c1e" }
				MouseArea { anchors { fill: parent; margins: -3 } onClicked: cc.save(cc.layout.filter(i => i.id !== ed.modelData.id)) }
			}
			// the corner handle steps through the sizes this control has
			Rectangle {
				visible: cc.catalogue[ed.modelData.id].sizes.length > 1
				x: parent.width - 15; y: parent.height - 15; width: 20; height: 20; radius: 10; color: "#d0d0d4"
				Text { anchors.centerIn: parent; text: "⤡"; color: "#1c1c1e"; font { pixelSize: 12; weight: Font.ExtraBold } }
				MouseArea {
					anchors { fill: parent; margins: -3 }
					onClicked: {
						const sizes = cc.catalogue[ed.modelData.id].sizes, next = sizes[(sizes.indexOf(ed.modelData.size) + 1) % sizes.length]
						cc.save(cc.layout.map(i => i.id === ed.modelData.id ? { id: i.id, size: next } : i))
					}
				}
			}
		}
	}

	// The controls that are not on the panel.
	Capsule {
		id: tAdd
		readonly property var missing: Object.keys(cc.catalogue).filter(id => !cc.places[id])
		visible: cc.editing
		x: -width - cc.gap
		width: cc.width; height: addFlow.implicitHeight + 72
		radius: 22
		Rectangle {
			x: 10; y: parent.height - 30; width: reset.implicitWidth + 20; height: 22; radius: 11
			color: rm.containsMouse ? Qt.rgba(1, 1, 1, 70 / 255) : Qt.rgba(1, 1, 1, 40 / 255)
			Text { id: reset; anchors.centerIn: parent; text: "Reset to Default"; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
			MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: cc.save(null) }
		}
		Text { x: 14; y: 9; text: tAdd.missing.length ? "Add a Control" : "Every control is on the panel"; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.ExtraBold } }
		Flow {
			id: addFlow
			x: 10; y: 30; width: parent.width - 20; spacing: 6
			Repeater {
				model: tAdd.missing
				Rectangle {
					id: chip
					required property var modelData
					width: ct.implicitWidth + 20; height: 24; radius: 12
					color: cm.containsMouse ? Qt.rgba(1, 1, 1, 70 / 255) : Qt.rgba(1, 1, 1, 40 / 255)
					Text { id: ct; anchors.centerIn: parent; text: "+ " + cc.catalogue[chip.modelData].name; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
					MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: cc.save(cc.layout.concat([{ id: chip.modelData, size: cc.catalogue[chip.modelData].sizes[0] }])) }
				}
			}
		}
	}

	Capsule {
		id: tEdit
		x: (cc.width - width) / 2; y: cc.places.rows * cc.step
		width: 124; height: 28
		Text { anchors.centerIn: parent; text: cc.editing ? "Done" : "Edit Controls"; color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		MouseArea { anchors.fill: parent; onClicked: cc.editing = !cc.editing }
	}
}
