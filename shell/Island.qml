import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

// The pill at the top centre. It shows what is playing and opens into
// playback controls when the pointer rests on it.
PanelWindow {
	id: win
	readonly property var player: {
		const all = Mpris.players.values
		for (const p of all) if (p.isPlaying) return p
		return all.length > 0 ? all[0] : null
	}
	readonly property bool open: hover.hovered && player !== null
	visible: player !== null && Prefs.showIsland && !Shell.locked
	anchors { top: true }
	margins { top: 3 }
	implicitWidth: 420
	implicitHeight: 150
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-island"
	mask: Region { item: pill }

	Rectangle {
		id: pill
		anchors.horizontalCenter: parent.horizontalCenter
		y: 0
		width: win.open ? 380 : Math.min(300, 76 + title.implicitWidth)
		height: win.open ? 132 : 24
		radius: win.open ? 30 : 12
		color: "#000000"
		clip: true
		Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Behavior on height { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Behavior on radius { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		HoverHandler { id: hover }

		// Closed: small artwork, title, moving bars.
		Item {
			anchors.fill: parent
			opacity: win.open ? 0 : 1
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
	}
}
