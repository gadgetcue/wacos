import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth

// One full-screen layer that hosts whichever panel is open:
// menus, Applications, Spotlight or Control Centre. Clicking outside closes it.
PanelWindow {
	id: win
	visible: Shell.panel !== ""
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-overlay"
	WlrLayershell.keyboardFocus: (Shell.panel === "launchpad" || Shell.panel === "spotlight") ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
	BackgroundEffect.blurRegion: Region {
		item: Shell.panel === "launchpad" ? pad : Shell.panel === "spotlight" ? spot : Shell.panel === "cc" ? cc : Shell.panel === "menu" ? menu : null
		radius: Theme.radius
	}

	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Shell.close() }
	Shortcut { sequence: "Escape"; onActivated: Shell.close() }

	PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

	function matches(e, q) {
		q = q.toLowerCase()
		return e.name.toLowerCase().includes(q) || (e.genericName || "").toLowerCase().includes(q) || (e.keywords || []).some(k => k.toLowerCase().includes(q))
	}

	// ---------------- menu ----------------
	Glass {
		id: menu
		visible: Shell.panel === "menu"
		strong: true
		radius: 12
		x: Shell.menu ? Math.min(Shell.menu.x, win.width - width - 8) : 0
		y: Theme.barHeight + 2
		width: 250
		height: menuCol.implicitHeight + 12
		MouseArea { anchors.fill: parent }
		Column {
			id: menuCol
			anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
			Repeater {
				model: Shell.menu ? Shell.menu.items : []
				Item {
					id: mi
					required property var modelData
					width: menuCol.width
					height: modelData.separator ? 11 : 26
					Rectangle { visible: !!mi.modelData.separator; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
					Rectangle {
						visible: !mi.modelData.separator
						anchors.fill: parent; radius: 7
						color: mma.containsMouse ? Theme.accent : "transparent"
						Text {
							anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 10 }
							text: mi.modelData.text || ""
							color: mma.containsMouse ? Theme.accentText : Theme.text
							font { family: Theme.font; pixelSize: 13 }
						}
						MouseArea { id: mma; anchors.fill: parent; hoverEnabled: true; onClicked: { Shell.close(); mi.modelData.action() } }
					}
				}
			}
		}
	}

	// ---------------- Applications ----------------
	Glass {
		id: pad
		visible: Shell.panel === "launchpad"
		anchors.centerIn: parent
		width: Math.min(980, win.width - 120)
		height: Math.min(640, win.height - 200)
		radius: 28
		scale: visible ? 1 : 0.96
		opacity: visible ? 1 : 0
		Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		Behavior on opacity { NumberAnimation { duration: Theme.fast } }
		MouseArea { anchors.fill: parent }
		onVisibleChanged: if (visible) { padSearch.text = ""; padSearch.forceActiveFocus(); pad.category = "All Apps" }

		property string category: "All Apps"
		readonly property var categories: ({
			"All Apps": null,
			"Productivity": ["Office", "TextEditor", "Calendar", "Finance"],
			"Internet": ["Network", "WebBrowser", "Email", "Chat"],
			"Creativity": ["Graphics", "AudioVideo", "Audio", "Video", "Photography"],
			"Games": ["Game"],
			"Developer": ["Development", "IDE"],
			"Utilities": ["Utility", "System", "Settings", "FileManager", "TerminalEmulator", "Archiving"]
		})
		readonly property var shown: Shell.apps.filter(e => {
			if (padSearch.text && !win.matches(e, padSearch.text)) return false
			const want = categories[category]
			if (!want) return true
			return (e.categories || []).some(c => want.includes(c))
		})

		ColumnLayout {
			anchors { fill: parent; margins: 26 }
			spacing: 16
			RowLayout {
				Layout.fillWidth: true
				Text { text: "Applications"; color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.Bold } }
				Item { Layout.fillWidth: true }
				Rectangle {
					Layout.preferredWidth: 260; Layout.preferredHeight: 34; radius: 17
					color: Theme.fill
					Ico { id: sIco; name: "search"; size: 15; color: Theme.text2; anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } }
					TextInput {
						id: padSearch
						anchors { left: sIco.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
						color: Theme.text; font { family: Theme.font; pixelSize: 14 }
						clip: true
						Keys.onReturnPressed: if (pad.shown.length > 0) Shell.launch(pad.shown[0])
						Text { visible: !parent.text; text: "Search"; color: Theme.text2; font: parent.font }
					}
				}
			}
			Row {
				spacing: 8
				Repeater {
					model: Object.keys(pad.categories)
					Rectangle {
						id: pill
						required property string modelData
						readonly property bool on: pad.category === modelData
						width: pt.implicitWidth + 28; height: 30; radius: 15
						color: on ? Theme.accent : (pma.containsMouse ? Theme.fillStrong : Theme.fill)
						Text { id: pt; anchors.centerIn: parent; text: pill.modelData; color: pill.on ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Medium } }
						MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: pad.category = pill.modelData }
					}
				}
			}
			GridView {
				id: grid
				Layout.fillWidth: true; Layout.fillHeight: true
				clip: true
				cellWidth: Math.floor(width / 7); cellHeight: 124
				model: pad.shown
				boundsBehavior: Flickable.StopAtBounds
				delegate: Item {
					id: cell
					required property var modelData
					width: grid.cellWidth; height: grid.cellHeight
					Rectangle { anchors { fill: parent; margins: 4 } radius: 16; color: cma.containsMouse ? Theme.fill : "transparent" }
					Column {
						anchors.centerIn: parent
						spacing: 8
						AppIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 64; icon: cell.modelData.icon; scale: cma.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 90 } } }
						Text {
							width: cell.width - 16; horizontalAlignment: Text.AlignHCenter
							text: cell.modelData.name; elide: Text.ElideRight
							color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
						}
					}
					MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.launch(cell.modelData) }
				}
			}
			Text {
				visible: pad.shown.length === 0
				Layout.alignment: Qt.AlignHCenter
				text: "No apps found"; color: Theme.text2; font { family: Theme.font; pixelSize: 14 }
			}
		}
	}

	// ---------------- Spotlight ----------------
	Glass {
		id: spot
		visible: Shell.panel === "spotlight"
		anchors.horizontalCenter: parent.horizontalCenter
		y: Math.round(win.height * 0.22)
		width: 640
		height: 56 + (results.count > 0 ? results.contentHeight + 14 : 0)
		radius: 28
		strong: true
		MouseArea { anchors.fill: parent }
		onVisibleChanged: if (visible) { spotIn.text = ""; spotIn.forceActiveFocus() }
		readonly property var found: spotIn.text ? Shell.apps.filter(e => win.matches(e, spotIn.text)).slice(0, 7) : []

		Ico { id: spIco; name: "search"; size: 22; color: Theme.text2; x: 20; y: 17 }
		TextInput {
			id: spotIn
			anchors { left: spIco.right; leftMargin: 12; right: parent.right; rightMargin: 20 }
			y: 14; height: 28
			color: Theme.text; font { family: Theme.font; pixelSize: 21 }
			clip: true
			Text { visible: !parent.text; text: "Spotlight Search"; color: Theme.text2; font: parent.font }
			onTextChanged: results.currentIndex = 0
			Keys.onDownPressed: results.incrementCurrentIndex()
			Keys.onUpPressed: results.decrementCurrentIndex()
			Keys.onReturnPressed: if (results.currentItem) Shell.launch(spot.found[results.currentIndex])
		}
		ListView {
			id: results
			anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 56; margins: 8 }
			height: contentHeight
			interactive: false
			model: spot.found
			delegate: Rectangle {
				id: r
				required property var modelData
				required property int index
				width: results.width; height: 44; radius: 12
				color: ListView.isCurrentItem ? Theme.accent : "transparent"
				AppIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: r.modelData.icon }
				Text { x: 52; anchors.verticalCenter: parent.verticalCenter; text: r.modelData.name; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 15 } }
				Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: "Application"; color: r.ListView.isCurrentItem ? Theme.accentText : Theme.text2; font { family: Theme.font; pixelSize: 12 } }
				MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: results.currentIndex = r.index; onClicked: Shell.launch(r.modelData) }
			}
		}
	}

	// ---------------- Control Centre ----------------
	Item {
		id: cc
		visible: Shell.panel === "cc"
		anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: Theme.barHeight + 6 }
		width: 340
		height: ccCol.implicitHeight
		MouseArea { anchors.fill: parent }
		readonly property var sink: Pipewire.defaultAudioSink
		readonly property var bt: Bluetooth.defaultAdapter

		component Tile: Glass {
			radius: Theme.tileRadius
			Layout.fillWidth: true
		}
		component Toggle: RowLayout {
			id: tg
			property string icon
			property string title
			property string sub
			property bool on
			signal toggled()
			spacing: 10
			Rectangle {
				width: 34; height: 34; radius: 17
				color: tg.on ? Theme.accent : Theme.fillStrong
				Ico { anchors.centerIn: parent; name: tg.icon; size: 17; color: tg.on ? Theme.accentText : Theme.text }
				MouseArea { anchors.fill: parent; onClicked: tg.toggled() }
			}
			Column {
				Layout.fillWidth: true
				Text { text: tg.title; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
				Text { text: tg.sub; color: Theme.text2; font { family: Theme.font; pixelSize: 11 }
					elide: Text.ElideRight; width: 110 }
			}
		}
		component Slide: Tile {
			id: sl
			property string title
			property string icon
			property real value
			signal moved(real v)
			implicitHeight: 70
			Text { x: 14; y: 10; text: sl.title; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			Rectangle {
				id: track
				x: 14; y: 34; width: parent.width - 28; height: 24; radius: 12
				color: Theme.fill
				clip: true
				Rectangle { width: Math.max(24, parent.width * sl.value); height: parent.height; radius: 12; color: "#ffffff" }
				Ico { x: 6; anchors.verticalCenter: parent.verticalCenter; name: sl.icon; size: 14; color: "#55565e" }
				MouseArea {
					anchors.fill: parent
					function set(e) { sl.moved(Math.max(0, Math.min(1, e.x / width))) }
					onPressed: e => set(e)
					onPositionChanged: e => set(e)
				}
			}
		}

		ColumnLayout {
			id: ccCol
			width: parent.width
			spacing: 10
			RowLayout {
				spacing: 10
				Tile {
					implicitHeight: 150
					ColumnLayout {
						anchors { fill: parent; margins: 12 }
						Toggle {
							icon: "wifi"; title: "Wi-Fi"
							on: Networking.wifiEnabled
							sub: Networking.wifiEnabled ? "On" : "Off"
							onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
						}
						Toggle {
							icon: "bt"; title: "Bluetooth"
							on: cc.bt ? cc.bt.enabled : false
							sub: cc.bt ? (cc.bt.enabled ? "On" : "Off") : "Not available"
							onToggled: if (cc.bt) cc.bt.enabled = !cc.bt.enabled
						}
						Toggle {
							icon: "moon"; title: "Dark Mode"
							on: Theme.dark; sub: Theme.dark ? "On" : "Off"
							onToggled: Prefs.dark = !Prefs.dark
						}
					}
				}
				ColumnLayout {
					spacing: 10
					Tile {
						implicitHeight: 70
						Column {
							anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
							Text { text: "Processor"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
							Text { text: Shell.cpu + "%"; color: Theme.text; font { family: Theme.font; pixelSize: 20; weight: Font.DemiBold } }
						}
					}
					Tile {
						implicitHeight: 70
						Column {
							anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
							Text { text: "Memory"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
							Text { text: Shell.memUsedGb.toFixed(1) + " of " + Shell.memTotalGb.toFixed(1) + " GB"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
						}
					}
				}
			}
			Slide {
				title: "Sound"; icon: "vol"
				value: cc.sink && cc.sink.audio ? Math.min(1, cc.sink.audio.volume) : 0
				onMoved: v => { if (cc.sink && cc.sink.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
			}
			Slide {
				id: bright
				title: "Display"; icon: "sun"
				value: 1
				onMoved: v => { bright.value = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) }
			}
		}
	}
}
