import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop widgets: calendar, clock, timer and system load, on dark glass tiles above the wallpaper.
PanelWindow {
	id: win
	visible: Shell.showWidgets
	anchors { top: true; left: true }
	margins { top: 20; left: 22 }
	implicitWidth: 2 * 164 + 14
	implicitHeight: 2 * 164 + 14 + 14 + 132
	exclusionMode: ExclusionMode.Normal
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Bottom
	WlrLayershell.namespace: "wacos-widgets"
	BackgroundEffect.blurRegion: Region {
		Region { item: w1; radius: 22 }
		Region { item: w2; radius: 22 }
		Region { item: w3; radius: 22 }
		Region { item: w4; radius: 22 }
	}

	SystemClock { id: clock; precision: SystemClock.Seconds; enabled: win.visible }

	component Tile: Glass { width: 164; height: 164; radius: 22 }

	// Calendar: today on the left, the month on the right.
	Tile {
		id: w1
		x: 0; y: 0
		width: 342; height: 164
		Column {
			x: 16; y: 22
			spacing: 2
			Text { text: Qt.formatDate(clock.date, "dddd").toUpperCase(); color: "#ff5f57"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.6 } }
			Text { text: Qt.formatDate(clock.date, "d"); color: Theme.text; font { family: Theme.font; pixelSize: 52; weight: Font.Light } }
			Text { text: Qt.formatDate(clock.date, "MMMM yyyy"); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
		}
		Grid {
			id: month
			anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
			columns: 7
			readonly property date today: clock.date
			readonly property int first: new Date(today.getFullYear(), today.getMonth(), 1).getDay()
			readonly property int count: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
			Repeater {
				model: ["S", "M", "T", "W", "T", "F", "S"]
				Text { required property string modelData; width: 24; height: 20; text: modelData; color: Theme.text2; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
			}
			Repeater {
				model: month.first + month.count
				Item {
					required property int index
					readonly property int day: index - month.first + 1
					readonly property bool isToday: day === month.today.getDate()
					width: 24; height: 21
					Rectangle { visible: parent.isToday; anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: "#ff453a" }
					Text { visible: parent.day > 0; anchors.centerIn: parent; text: parent.day; color: parent.isToday ? "#ffffff" : Theme.text; opacity: parent.isToday ? 1 : 0.85; font { family: Theme.font; pixelSize: 10; weight: parent.isToday ? Font.Bold : Font.Medium } }
				}
			}
		}
	}

	// Clock
	Tile {
		id: w2
		x: 0; y: 178
		Item {
			id: face
			anchors.centerIn: parent
			width: 132; height: 132
			Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.05) }
			Repeater {
				model: 12
				Item {
					required property int index
					anchors.fill: parent
					rotation: index * 30
					Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: index % 3 === 0 ? 2 : 1; height: index % 3 === 0 ? 9 : 6; color: Theme.text2 }
				}
			}
			Repeater {
				model: 12
				Text {
					required property int index
					readonly property real ang: (index + 1) * Math.PI / 6
					x: face.width / 2 + Math.sin(ang) * 48 - width / 2
					y: face.height / 2 - Math.cos(ang) * 48 - height / 2
					text: index + 1
					color: Theme.text
					font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
				}
			}
			component Hand: Item {
				property real angle
				property real len
				property real thick
				property color tint: Theme.text
				anchors.fill: parent
				rotation: angle
				Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 - parent.len; width: parent.thick; height: parent.len; radius: width / 2; color: parent.tint; antialiasing: true }
			}
			Hand { angle: (clock.hours % 12 + clock.minutes / 60) * 30; len: 34; thick: 4 }
			Hand { angle: (clock.minutes + clock.seconds / 60) * 6; len: 50; thick: 3 }
			Hand { angle: clock.seconds * 6; len: 54; thick: 1.2; tint: "#ff9f0a" }
			Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Theme.text }
		}
	}

	// Timer
	Tile {
		id: w4
		x: 178; y: 178
		property int secs: 300
		property bool running: false
		Timer { interval: 1000; repeat: true; running: w4.running; onTriggered: { w4.secs -= 1; if (w4.secs <= 0) { w4.running = false; w4.secs = 0; Shell.run(["notify-send", "-a", "Timer", "Timer", "Time is up."]) } } }
		Text { anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: "Timer"; color: "#ff9f0a"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
		Text {
			anchors.horizontalCenter: parent.horizontalCenter; y: 50
			text: String(Math.floor(w4.secs / 60)).padStart(2, "0") + ":" + String(w4.secs % 60).padStart(2, "0")
			color: Theme.text; font { family: Theme.font; pixelSize: 36; weight: Font.Light }
		}
		Row {
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
			spacing: 8
			Repeater {
				model: [w4.running ? "Pause" : "Start", "Reset"]
				Rectangle {
					required property string modelData
					required property int index
					width: 64; height: 28; radius: 14; color: tm.pressed ? Theme.fillStrong : Theme.fill
					Text { anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
					MouseArea { id: tm; anchors.fill: parent; onClicked: { if (parent.index === 0) { if (w4.secs === 0) w4.secs = 300; w4.running = !w4.running } else { w4.running = false; w4.secs = 300 } } }
				}
			}
		}
	}

	// System
	Tile {
		id: w3
		x: 0; y: 356
		width: 342; height: 132
		Column {
			anchors { fill: parent; margins: 16 }
			spacing: 12
			Text { text: "System"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			Repeater {
				model: [
					{ name: "Processor", value: Shell.cpu / 100, label: Shell.cpu + "%" },
					{ name: "Memory", value: Shell.mem / 100, label: Shell.memUsedGb.toFixed(1) + " of " + Shell.memTotalGb.toFixed(1) + " GB" }
				]
				Column {
					id: meter
					required property var modelData
					width: parent.width
					spacing: 6
					Item {
						width: parent.width; height: 15
						Text { text: meter.modelData.name; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						Text { anchors.right: parent.right; text: meter.modelData.label; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
					}
					Rectangle {
						width: parent.width; height: 6; radius: 3; color: Theme.fill
						Rectangle {
							width: Math.max(6, parent.width * Math.min(1, meter.modelData.value)); height: 6; radius: 3
							color: meter.modelData.value > 0.85 ? "#ff5f57" : Theme.accent
							Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
						}
					}
				}
			}
		}
	}
}
