import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop widgets: date, clock and system load, on dark glass tiles above the wallpaper.
PanelWindow {
	id: win
	visible: Shell.showWidgets
	anchors { top: true; left: true }
	margins { top: 20; left: 22 }
	implicitWidth: 2 * 164 + 14
	implicitHeight: 2 * 164 + 14
	exclusionMode: ExclusionMode.Normal
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Bottom
	WlrLayershell.namespace: "wacos-widgets"
	BackgroundEffect.blurRegion: Region {
		Region { item: w1; radius: 22 }
		Region { item: w2; radius: 22 }
		Region { item: w3; radius: 22 }
	}

	SystemClock { id: clock; precision: SystemClock.Seconds; enabled: win.visible }

	component Tile: Glass { width: 164; height: 164; radius: 22 }

	// Calendar
	Tile {
		id: w1
		x: 0; y: 0
		Column {
			anchors { fill: parent; margins: 14 }
			spacing: 2
			Text { text: Qt.formatDate(clock.date, "dddd").toUpperCase(); color: "#ff5f57"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.6 } }
			Text { text: Qt.formatDate(clock.date, "d"); color: Theme.text; font { family: Theme.font; pixelSize: 44; weight: Font.Light } }
			Text { text: Qt.formatDate(clock.date, "MMMM yyyy"); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
		}
	}

	// Clock
	Tile {
		id: w2
		x: 178; y: 0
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

	// System
	Tile {
		id: w3
		x: 0; y: 178
		width: 342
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
