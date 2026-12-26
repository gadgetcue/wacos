import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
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
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
	BackgroundEffect.blurRegion: Shell.panel === "cc" ? ccBlur : Shell.panel === "launchpad" ? padBlur : panelBlur
	Region { id: padBlur; item: pad; radius: 22 }
	Region {
		id: panelBlur
		item: Shell.panel === "spotlight" ? spot : Shell.panel === "menu" ? menu : null
		radius: Shell.panel === "menu" ? 12 : 28
	}
	Region {
		id: ccBlur
		regions: [
			Region { item: tWifi; radius: 29 }, Region { item: tBt; radius: 29 }, Region { item: tFiles; radius: 29 }, Region { item: tNight; radius: 29 }, Region { item: tShot; radius: 29 }, Region { item: tFocus; radius: 29 }, Region { item: tDisp; radius: 29 }, Region { item: tDark; radius: 29 }, Region { item: tTimer; radius: 29 }, Region { item: tLock; radius: 29 },
			Region { item: tPlay; radius: 30 },
			Region { item: bright; radius: 29 }, Region { item: sound; radius: 29 }, Region { item: tEdit; radius: 15 }
		]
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
		anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -10 }
		width: Math.min(760, win.width - 120)
		height: Math.min(520, win.height - 220)
		radius: 22
		scale: visible ? 1 : 0.96
		opacity: visible ? 1 : 0
		Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		Behavior on opacity { NumberAnimation { duration: Theme.fast } }
		MouseArea { anchors.fill: parent }
		onVisibleChanged: if (visible) { padSearch.text = ""; pad.category = "All" }

		property string category: "All"
		readonly property var categories: ({
			"All": null,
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
			anchors { fill: parent; leftMargin: 16; rightMargin: 10; topMargin: 12; bottomMargin: 12 }
			spacing: 10
			// One panel, as in MacDock: the header is a type-to-search field named "Applications".
			RowLayout {
				Layout.fillWidth: true; Layout.rightMargin: 6
				spacing: 10
				Ico { name: "apps"; size: 20; color: Theme.text }
				TextInput {
					id: padSearch
					Layout.fillWidth: true
					focus: Shell.panel === "launchpad"
					color: Theme.text; font { family: Theme.font; pixelSize: 20; weight: Font.Medium }
					clip: true
					Keys.onReturnPressed: if (pad.shown.length > 0) Shell.launch(pad.shown[0])
					Text { visible: !parent.text; text: "Applications"; color: Theme.text; opacity: 0.8; font: parent.font }
				}
				Item {
					Layout.preferredWidth: 30; Layout.preferredHeight: 26
					Rectangle { anchors.fill: parent; radius: 8; color: moreMa.containsMouse ? Theme.fill : "transparent" }
					Row { anchors.centerIn: parent; spacing: 3; Repeater { model: 3; Rectangle { width: 3.5; height: 3.5; radius: 2; color: Theme.text } } }
					MouseArea { id: moreMa; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.openSettings("dock") }
				}
			}
			Rectangle { Layout.fillWidth: true; Layout.rightMargin: 6; Layout.preferredHeight: 1; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.10 : 0); border.width: 0; Rectangle { anchors.fill: parent; visible: !Theme.dark; color: Qt.rgba(0, 0, 0, 0.10) } }
			Row {
				spacing: 6
				Repeater {
					model: Object.keys(pad.categories)
					Rectangle {
						id: pill
						required property string modelData
						readonly property bool on: pad.category === modelData
						width: pt.implicitWidth + 18; height: 24; radius: 7
						color: on ? Theme.fillStrong : (pma.containsMouse ? Theme.fillStrong : Theme.fill)
						border { width: on ? 1 : 0; color: Qt.rgba(1, 1, 1, 0.25) }
						Text { id: pt; anchors.centerIn: parent; text: pill.modelData === "All" ? "All Apps" : pill.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: pad.category = pill.modelData }
					}
				}
			}
			GridView {
				id: grid
				Layout.fillWidth: true; Layout.fillHeight: true
				clip: true
				cellWidth: Math.floor((width - 8) / 7); cellHeight: 100
				ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 6 }
				model: pad.shown
				boundsBehavior: Flickable.StopAtBounds
				delegate: Item {
					id: cell
					required property var modelData
					required property int index
					width: grid.cellWidth; height: grid.cellHeight
					Rectangle { anchors { fill: parent; margins: 4 } radius: 12; color: cma.containsMouse ? Theme.fill : "transparent" }
					Rectangle { visible: cell.index >= 7; width: parent.width; height: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.07) }
					Column {
						anchors.centerIn: parent
						spacing: 6
						AppIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 48; icon: cell.modelData.icon; scale: cma.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 90 } } }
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
		onVisibleChanged: if (visible) spotIn.text = ""
		readonly property var found: spotIn.text ? Shell.apps.filter(e => win.matches(e, spotIn.text)).slice(0, 7) : []

		Ico { id: spIco; name: "search"; size: 22; color: Theme.text2; x: 20; y: 17 }
		TextInput {
			id: spotIn
			focus: Shell.panel === "spotlight"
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
	// Separate glass capsules, as in MacDock: toggles on the left, Now Playing and
	// round buttons on the right, thin sliders below.
	Item {
		id: cc
		visible: Shell.panel === "cc"
		anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: Theme.barHeight + 8 }
		width: 310
		height: ccCol.implicitHeight
		readonly property var sink: Pipewire.defaultAudioSink
		readonly property var bt: Bluetooth.defaultAdapter
		readonly property bool hasWifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
		readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
		readonly property int unit: 58      // height of one capsule
		readonly property int gap: 10

		// Clear Liquid Glass, as in MacDock: the blurred, bent backdrop shows through a light tint.
		component Capsule: Glass {
			color: Theme.dark ? Qt.rgba(0.08, 0.09, 0.11, 0.26) : Qt.rgba(1, 1, 1, 0.34)
			radius: height / 2
			MouseArea { anchors.fill: parent }
		}
		// A capsule with a round badge and two lines of text.
		component Toggle: Capsule {
			id: tg
			property string icon
			property string title
			property string sub: ""
			property bool on
			property color tint: "#0a84ff"
			property bool more: false
			signal toggled()
			implicitHeight: cc.unit
			scale: tma.pressed ? 0.97 : 1
			Behavior on scale { NumberAnimation { duration: 90 } }
			Rectangle {
				id: badge
				x: 11; anchors.verticalCenter: parent.verticalCenter
				width: 36; height: 36; radius: 18
				color: tg.on ? tg.tint : Qt.rgba(1, 1, 1, 0.24)
				Ico { anchors.centerIn: parent; name: tg.icon; size: 18; color: "#ffffff"; stroke: 1.9 }
			}
			Column {
				anchors { left: badge.right; leftMargin: 9; right: parent.right; rightMargin: tg.more ? 22 : 10; verticalCenter: parent.verticalCenter }
				spacing: 1
				Text { width: parent.width; elide: Text.ElideRight; text: tg.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
				Text { visible: tg.sub.length > 0; text: tg.sub; color: "#ffffff"; opacity: 0.62; font { family: Theme.font; pixelSize: 11 }
					elide: Text.ElideRight; width: parent.width }
			}
			Ico { visible: tg.more; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } name: "chevron"; size: 12; color: "#ffffff"; opacity: 0.7 }
			MouseArea { id: tma; anchors.fill: parent; onClicked: tg.toggled() }
		}
		// A capsule with a title and a thin line slider.
		component Slide: Capsule {
			id: sl
			property string title
			property string icon
			property string iconEnd
			property real value
			signal moved(real v)
			implicitHeight: cc.unit
			Text { x: 16; y: 8; text: sl.title; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			Ico { x: 14; y: 33; name: sl.icon; size: 12; color: "#ffffff" }
			Ico { anchors { right: parent.right; rightMargin: 14 } y: 30; name: sl.iconEnd; size: 17; color: "#ffffff" }
			Item {
				id: track
				x: 34; y: 29; width: parent.width - 74; height: 20
				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 1.5; color: Qt.rgba(1, 1, 1, 0.28) }
				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * sl.value; height: 3; radius: 1.5; color: "#ffffff" }
				MouseArea {
					anchors { fill: parent; margins: -6 }
					function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 6) / track.width))) }
					onPressed: e => set(e)
					onPositionChanged: e => set(e)
				}
			}
		}

		Column {
			id: ccCol
			width: parent.width
			spacing: cc.gap
			Row {
				spacing: cc.gap
				// Left column, as in MacDock: Now Playing on top.
				Column {
					id: leftCol
					width: (cc.width - cc.gap) / 2
					spacing: cc.gap
					Capsule {
						id: tPlay
						width: parent.width; height: cc.unit * 2 + cc.gap
						radius: 30
						Rectangle {
							id: art
							x: 14; y: 14; width: 34; height: 34; radius: 8
							color: Qt.rgba(1, 1, 1, 0.24)
							clip: true
							Image { anchors.fill: parent; source: cc.player && cc.player.trackArtUrl ? cc.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
						}
						Column {
							anchors { left: art.right; leftMargin: 9; right: parent.right; rightMargin: 12; verticalCenter: art.verticalCenter }
							Text { width: parent.width; elide: Text.ElideRight; text: cc.player && cc.player.trackTitle ? cc.player.trackTitle : "Not Playing"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
							Text { width: parent.width; elide: Text.ElideRight; visible: text.length > 0; text: cc.player && cc.player.trackArtist ? cc.player.trackArtist : ""; color: "#ffffff"; opacity: 0.62; font { family: Theme.font; pixelSize: 11 } }
						}
						Row {
							anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
							spacing: 20
							Repeater {
								model: [["rew", () => { if (cc.player) cc.player.previous() }],
									[cc.player && cc.player.isPlaying ? "pausefill" : "playfill", () => { if (cc.player) cc.player.togglePlaying() }],
									["ffwd", () => { if (cc.player) cc.player.next() }]]
								Item {
									id: pb
									required property var modelData
									width: 24; height: 24
									Ico { anchors.centerIn: parent; name: pb.modelData[0]; size: 22; color: "#ffffff"; stroke: 0.1; filled: true }
									MouseArea { anchors.fill: parent; onClicked: pb.modelData[1]() }
								}
							}
						}
					}
					Toggle {
						id: tFiles; width: parent.width
						icon: "airdrop"; title: "Files"
						onToggled: { Shell.close(); Shell.run(["wacos-app", "files"]) }
					}
					Toggle {
						id: tNight; width: parent.width
						icon: "sun"; title: "Night Light"; tint: "#ff9f0a"
						on: Prefs.nightLight; sub: Prefs.nightLight ? "On" : "Off"
						onToggled: Prefs.nightLight = !Prefs.nightLight
					}
					Toggle {
						id: tShot; width: parent.width
						icon: "image"; title: "Screenshot"; sub: "Capture screen"
						onToggled: { Shell.close(); Shell.run(["wacos-screenshot"]) }
					}
					Toggle {
						id: tDark; width: parent.width
						icon: "moon"; title: "Dark Mode"
						on: Theme.dark; sub: Theme.dark ? "On" : "Off"
						onToggled: Prefs.dark = !Prefs.dark
					}
				}
				// Right column: connections first.
				Column {
					width: (cc.width - cc.gap) / 2
					spacing: cc.gap
					Toggle {
						id: tWifi; width: parent.width; more: true
						icon: cc.hasWifi ? "wifi" : "ethernet"; title: cc.hasWifi ? "Wi-Fi" : "Network"
						on: cc.hasWifi ? Networking.wifiEnabled : Networking.devices.values.some(d => d.connected)
						sub: cc.hasWifi ? (Networking.wifiEnabled ? "On" : "Off") : (on ? "Connected" : "Not connected")
						onToggled: { if (cc.hasWifi) Networking.wifiEnabled = !Networking.wifiEnabled; else Shell.openSettings("network") }
					}
					Toggle {
						id: tBt; width: parent.width; more: true
						icon: "bt"; title: "Bluetooth"
						on: cc.bt ? cc.bt.enabled : false
						sub: cc.bt ? (cc.bt.enabled ? "On" : "Off") : "No adapter"
						onToggled: { if (cc.bt) cc.bt.enabled = !cc.bt.enabled; else Shell.openSettings("bluetooth") }
					}
					Toggle {
						id: tFocus; width: parent.width
						icon: "moon"; title: "Focus"
						on: Shell.doNotDisturb; sub: Shell.doNotDisturb ? "On" : "Off"; tint: "#5e5ce6"
						onToggled: Shell.doNotDisturb = !Shell.doNotDisturb
					}
					Toggle {
						id: tDisp; width: parent.width
						icon: "display"; title: "Displays"
						onToggled: Shell.openSettings("displays")
					}
					Toggle {
						id: tTimer; width: parent.width
						icon: "clock"; title: "Timer"; tint: "#ff9f0a"
						on: Shell.timerRunning
						sub: Shell.timerRunning ? Shell.timerText : "Start"
						onToggled: Shell.timerToggle()
					}
					Toggle {
						id: tLock; width: parent.width
						icon: "lock"; title: "Lock Screen"
						onToggled: { Shell.close(); Shell.locked = true }
					}
				}
			}
			Slide {
				id: bright
				width: parent.width
				title: "Display"; icon: "sun"; iconEnd: "sun"
				value: 1
				onMoved: v => { bright.value = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) }
			}
			Slide {
				id: sound
				width: parent.width
				title: "Sound"; icon: "mute"; iconEnd: "vol"
				value: cc.sink && cc.sink.audio ? Math.min(1, cc.sink.audio.volume) : 0
				onMoved: v => { if (cc.sink && cc.sink.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
			}
			Capsule {
				id: tEdit
				anchors.horizontalCenter: parent.horizontalCenter
				width: editText.implicitWidth + 32; height: 30
				Text { id: editText; anchors.centerIn: parent; text: "Edit Controls"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13 } }
				MouseArea { anchors.fill: parent; onClicked: Shell.openSettings("general") }
			}
		}
	}
}
