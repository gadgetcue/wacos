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

	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var bt: Bluetooth.defaultAdapter
	readonly property bool hasWifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
	readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

	// What the compositor should blur: one rounded shape for each tile.
	readonly property Region blur: Region {
		regions: [rPlay, rFiles, rNight, rShot, rDark, rWifi, rBt, rFocus, rDisp, rTimer, rLock, rBright, rSound, rEdit]
	}
	component Spot: Region {
		property Item tile
		x: Math.round(cc.x + tile.x); y: Math.round(cc.y + tile.y)
		width: tile.width; height: tile.height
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
		width: cc.half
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
			x: 12; anchors.verticalCenter: parent.verticalCenter
			width: 40; height: 40; radius: 20
			color: tg.on ? Qt.rgba(1, 1, 1, 245 / 255) : Qt.rgba(1, 1, 1, 40 / 255)
			Behavior on color { ColorAnimation { duration: Theme.normal } }
			Ico { id: badgeIco; anchors.centerIn: parent; name: tg.icon; size: 19; color: tg.on ? tg.accent : "#ffffff"; stroke: 1.9 }
		}
		Column {
			x: 58; anchors.verticalCenter: parent.verticalCenter
			width: tg.width - 66
			spacing: 1
			Text {
				width: parent.width; elide: Text.ElideRight
				text: tg.split ? tg.title.slice(0, tg.space) : tg.title
				color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
				fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
			}
			Text {
				width: parent.width; elide: Text.ElideRight
				visible: text.length > 0
				text: tg.split ? tg.title.slice(tg.space + 1) : tg.sub
				color: "#ffffff"; opacity: 175 / 255; font { family: Theme.font; pixelSize: 12 }
				fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
			}
		}
		MouseArea { id: textPress; anchors { fill: parent; leftMargin: 56 } onClicked: tg.more ? tg.more() : tg.toggled() }
		MouseArea { id: press; width: 56; height: parent.height; onClicked: tg.toggled() }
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
		Text { x: 20; y: 9; text: sl.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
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

	// Now Playing: two units square, at the top of the left column.
	Capsule {
		id: tPlay
		width: cc.half; height: cc.half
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
			Text { width: parent.width; elide: Text.ElideRight; text: cc.player && cc.player.trackTitle ? cc.player.trackTitle : "Not Playing"; color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11 }
			Text { width: parent.width; elide: Text.ElideRight; visible: text.length > 0; text: cc.player && cc.player.trackArtist ? cc.player.trackArtist : ""; color: "#ffffff"; opacity: 150 / 255; font { family: Theme.font; pixelSize: 13 } }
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
		x: cc.half + cc.gap
		icon: cc.hasWifi ? "wifi" : "ethernet"; title: cc.hasWifi ? "Wi-Fi" : "Network"
		on: cc.hasWifi ? Networking.wifiEnabled : Networking.devices.values.some(d => d.connected)
		sub: cc.hasWifi ? (Networking.wifiEnabled ? "On" : "Off") : (on ? "Connected" : "Not connected")
		more: () => Shell.openSettings("network")
		onToggled: { if (cc.hasWifi) Networking.wifiEnabled = !Networking.wifiEnabled; else Shell.openSettings("network") }
	}
	Toggle {
		id: tBt
		x: cc.half + cc.gap; y: cc.step
		icon: "bt"; title: "Bluetooth"
		on: cc.bt ? cc.bt.enabled : false
		sub: cc.bt ? (cc.bt.enabled ? "On" : "Off") : "No adapter"
		more: () => Shell.openSettings("bluetooth")
		onToggled: { if (cc.bt) cc.bt.enabled = !cc.bt.enabled; else Shell.openSettings("bluetooth") }
	}
	Toggle {
		id: tFiles
		y: 2 * cc.step
		icon: "airdrop"; title: "Files"
		onToggled: { Shell.close(); Shell.run(["wacos-app", "files"]) }
	}
	Toggle {
		id: tFocus
		x: cc.half + cc.gap; y: 2 * cc.step
		icon: "moon"; title: "Focus"; accent: "#5e5ce6"
		on: Shell.doNotDisturb; sub: Shell.doNotDisturb ? "On" : "Off"
		onToggled: Shell.doNotDisturb = !Shell.doNotDisturb
	}
	Toggle {
		id: tNight
		y: 3 * cc.step
		icon: "sun"; title: "Night Light"; accent: "#ff9500"
		on: Prefs.nightLight; sub: Prefs.nightLight ? "On" : "Off"
		onToggled: Prefs.nightLight = !Prefs.nightLight
	}
	Toggle {
		id: tDisp
		x: cc.half + cc.gap; y: 3 * cc.step
		icon: "display"; title: "Displays"
		onToggled: Shell.openSettings("displays")
	}
	Toggle {
		id: tShot
		y: 4 * cc.step
		icon: "image"; title: "Screenshot"; sub: "Capture screen"
		onToggled: { Shell.close(); Shell.run(["wacos-screenshot"]) }
	}
	Toggle {
		id: tTimer
		x: cc.half + cc.gap; y: 4 * cc.step
		icon: "clock"; title: "Timer"; accent: "#ff9500"
		on: Shell.timerRunning
		sub: Shell.timerRunning ? Shell.timerText : "Start"
		onToggled: Shell.timerToggle()
	}
	Toggle {
		id: tDark
		y: 5 * cc.step
		icon: "moon"; title: "Dark Mode"; accent: "#1c1c1e"
		on: Theme.dark; sub: Theme.dark ? "On" : "Off"
		onToggled: Prefs.dark = !Prefs.dark
	}
	Toggle {
		id: tLock
		x: cc.half + cc.gap; y: 5 * cc.step
		icon: "lock"; title: "Lock Screen"
		onToggled: { Shell.close(); Shell.locked = true }
	}
	Slide {
		id: bright
		y: 6 * cc.step
		title: "Display"; icon: "sun"; iconEnd: "sun"
		value: 1
		onMoved: v => { bright.value = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) }
	}
	Slide {
		id: sound
		y: 7 * cc.step
		title: "Sound"; icon: "mute"; iconEnd: "vol"
		value: cc.sink && cc.sink.audio ? Math.min(1, cc.sink.audio.volume) : 0
		more: () => Shell.openSettings("sound")
		onMoved: v => { if (cc.sink && cc.sink.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
	}
	Capsule {
		id: tEdit
		x: (cc.width - width) / 2; y: 8 * cc.step
		width: 124; height: 28
		Text { anchors.centerIn: parent; text: "Edit Controls"; color: "#ffffff"; font { family: Theme.font; pixelSize: 12 } }
		MouseArea { anchors.fill: parent; onClicked: Shell.openSettings("general") }
	}
}
