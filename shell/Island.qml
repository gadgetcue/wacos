import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

// The black pill at the top centre, as in MacDock. It shows what is playing, opens into
// playback controls when the pointer rests on it, and a click opens the notification
// list with the time and battery.
PanelWindow {
	id: win
	readonly property var player: {
		const all = Mpris.players.values
		for (const p of all) if (p.isPlaying) return p
		return all.length > 0 ? all[0] : null
	}
	property bool list: false                       // notification list open
	readonly property bool open: !list && hover.hovered && player !== null
	readonly property var notes: Shell.notifications.slice().reverse().slice(0, 5)
	readonly property var battery: UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? UPower.displayDevice : null
	readonly property int listHeight: 96 + (notes.length > 0 ? notes.length * 46 + 42 : 34)
	visible: Prefs.showIsland && !Shell.locked
	onVisibleChanged: list = false
	Connections { target: Shell; function onPanelChanged() { if (Shell.panel !== "") win.list = false }
		function onShowNotes() { win.list = !win.list; closeTimer.stop() } }
	anchors { top: true }
	margins { top: 3 }
	implicitWidth: 440
	implicitHeight: 400
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-island"
	mask: Region { item: pill }

	Rectangle {
		id: pill
		anchors.horizontalCenter: parent.horizontalCenter
		y: 0
		width: win.list ? 420 : win.open ? 380 : (win.player ? Math.min(300, 76 + title.implicitWidth) : 92)
		height: win.list ? win.listHeight : win.open ? 132 : 24
		radius: win.list ? 34 : win.open ? 30 : 12
		color: "#000000"
		clip: true
		Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Behavior on height { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Behavior on radius { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		HoverHandler { id: hover; onHoveredChanged: if (!hovered) closeTimer.restart(); else closeTimer.stop() }
		Timer { id: closeTimer; interval: 900; onTriggered: win.list = false }
		TapHandler { onTapped: win.list = !win.list }

		// Closed: small artwork, title, moving bars.
		Item {
			anchors.fill: parent
			opacity: win.open || win.list || !win.player ? 0 : 1
			Behavior on opacity { NumberAnimation { duration: Theme.fast } }
			Rectangle {
				x: 6; anchors.verticalCenter: parent.verticalCenter
				width: 16; height: 16; radius: 5; color: "#2b2d36"; clip: true
				Image { anchors.fill: parent; source: win.player ? win.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
			}
			Text {
				id: title
				x: 30; anchors.verticalCenter: parent.verticalCenter
				width: Math.min(implicitWidth, 220)
				text: win.player ? (win.player.trackTitle || win.player.identity || "") : ""
				elide: Text.ElideRight
				color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
			}
			Row {
				anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
				spacing: 2
				Repeater {
					model: 4
					Rectangle {
						id: barItem
						required property int index
						width: 2.5; radius: 1.25; color: Theme.accent
						anchors.verticalCenter: parent.verticalCenter
						height: 4
						SequentialAnimation on height {
							running: win.visible && !win.open && win.player !== null && win.player.isPlaying
							loops: Animation.Infinite
							NumberAnimation { to: 12; duration: 320 + barItem.index * 90; easing.type: Easing.InOutSine }
							NumberAnimation { to: 4; duration: 320 + barItem.index * 90; easing.type: Easing.InOutSine }
						}
					}
				}
			}
		}

		// Open: artwork, title, artist and controls.
		Item {
			anchors.fill: parent
			opacity: win.open ? 1 : 0
			visible: opacity > 0
			Behavior on opacity { NumberAnimation { duration: Theme.normal } }
			Rectangle {
				id: art
				x: 18; y: 18; width: 64; height: 64; radius: 14; color: "#2b2d36"; clip: true
				Ico { anchors.centerIn: parent; name: "music"; color: "#8a8d99"; size: 28 }
				Image { anchors.fill: parent; source: win.player ? win.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
			}
			Column {
				anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 18; top: art.top; topMargin: 8 }
				spacing: 3
				Text { width: parent.width; elide: Text.ElideRight; text: win.player ? (win.player.trackTitle || "Not Playing") : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
				Text { width: parent.width; elide: Text.ElideRight; text: win.player ? (win.player.trackArtist || win.player.identity || "") : ""; color: "#a9acb8"; font { family: Theme.font; pixelSize: 13 } }
			}
			Row {
				anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
				spacing: 26
				Repeater {
					model: [
						{ icon: "prev", run: () => win.player.previous(), ok: () => win.player.canGoPrevious },
						{ icon: win.player && win.player.isPlaying ? "pause" : "play", run: () => win.player.togglePlaying(), ok: () => win.player.canTogglePlaying },
						{ icon: "next", run: () => win.player.next(), ok: () => win.player.canGoNext }
					]
					Rectangle {
						id: ctl
						required property var modelData
						width: 34; height: 34; radius: 17
						color: cma.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
						opacity: win.player && modelData.ok() ? 1 : 0.35
						Ico { anchors.centerIn: parent; name: ctl.modelData.icon; color: "#ffffff"; size: 20 }
						MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: if (win.player && ctl.modelData.ok()) ctl.modelData.run() }
					}
				}
			}
		}

		// Clicked: time, date, battery and the latest notifications.
		Item {
			anchors.fill: parent
			opacity: win.list ? 1 : 0
			visible: opacity > 0
			Behavior on opacity { NumberAnimation { duration: Theme.normal } }
			SystemClock { id: now; precision: SystemClock.Minutes }
			Text { x: 24; y: 14; text: Qt.formatDateTime(now.date, "h:mm ap").replace(/ ?[ap]m$/i, ""); color: "#ffffff"; font { family: Theme.font; pixelSize: 38; weight: Font.DemiBold } }
			Text { x: 26; y: 60; text: Qt.formatDateTime(now.date, "ddd, d MMM"); color: "#a9acb8"; font { family: Theme.font; pixelSize: 14 } }
			// Battery ring.
			Item {
				visible: win.battery !== null
				anchors { right: parent.right; rightMargin: 24 }
				y: 18; width: 46; height: 46
				readonly property real level: win.battery ? win.battery.percentage : 0
				Rectangle { anchors.fill: parent; radius: 23; color: "transparent"; border.width: 4; border.color: parent.level > 0.2 ? "#30d158" : "#ff453a" }
				Text { anchors.centerIn: parent; text: Math.round(parent.level * 100); color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
			}
			Column {
				x: 16; y: 90; width: parent.width - 32
				Repeater {
					model: win.notes
					Item {
						id: row
						required property var modelData
						width: parent.width; height: 46
						AppIcon { x: 4; anchors.verticalCenter: parent.verticalCenter; size: 34; icon: row.modelData.appIcon || "preferences-desktop-notification" }
						Text {
							x: 48; y: 4; width: parent.width - 56; elide: Text.ElideRight
							text: row.modelData.summary || row.modelData.appName || ""
							color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
						}
						Text {
							x: 48; y: 24; width: parent.width - 56; elide: Text.ElideRight
							text: (row.modelData.body || "").replace(/\n/g, " ")
							color: "#a9acb8"; font { family: Theme.font; pixelSize: 13 }
						}
						TapHandler { onTapped: row.modelData.dismiss() }
					}
				}
				Text {
					visible: win.notes.length === 0
					width: parent.width; horizontalAlignment: Text.AlignHCenter
					text: "No Notifications"; color: "#a9acb8"; font { family: Theme.font; pixelSize: 14 }
				}
				Item {
					visible: win.notes.length > 0
					width: parent.width; height: 42
					Rectangle {
						anchors.centerIn: parent
						width: 90; height: 26; radius: 13; color: clearArea.containsMouse ? "#4a4c56" : "#33353d"
						Text { anchors.centerIn: parent; text: "Clear"; color: "#ffffff"; font { family: Theme.font; pixelSize: 14 } }
						MouseArea { id: clearArea; anchors.fill: parent; hoverEnabled: true; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
					}
				}
			}
		}
	}
}
