import QtQuick

// One wallpaper in Settings: its picture (or a plain plate until it is downloaded), its name, a ring when it is the
// one in use, and a small disc in the corner that says what a click will do: download, stop, or resume.
Item {
	id: tile
	property string title: ""
	property var pictures: []        // one address, or four for a set shown by the sun (dawn, midday, late, night)
	property string state_: "ready"  // ready, none, queued, busy, paused, failed
	property int percent: 0
	property bool selected: false
	property bool clip: false        // a moving wallpaper: shows a play mark
	property string plate: "day"     // tint of the empty plate: day, night, sunset
	property string tag: ""          // small label in the corner (who made a clip)
	property bool add: false         // the "Add Photo…" tile
	property color swatch: "transparent"
	signal clicked()
	signal menu()
	width: 164; height: 103 + 24

	Rectangle {
		id: frame
		width: 164; height: 103; radius: 10
		color: "transparent"
		border { width: tile.selected ? 3 : 0; color: Theme.accent }
		Rectangle {
			id: pic
			anchors { fill: parent; margins: tile.selected ? 5 : 0 }
			Behavior on anchors.margins { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			radius: tile.selected ? 6 : 10
			clip: true
			gradient: Gradient {
				GradientStop { position: 0; color: tile.add ? (Theme.dark ? "#2c2c2e" : "#e4e4e8") : tile.plate === "night" ? "#1c203e" : tile.plate === "sunset" ? "#d67052" : "#5492d2" }
				GradientStop { position: 1; color: tile.add ? (Theme.dark ? "#2c2c2e" : "#e4e4e8") : "#182230" }
			}
			Rectangle { anchors.fill: parent; visible: tile.swatch.a > 0; color: tile.swatch }
			// The plate's mark while there is no picture.
			Ico {
				anchors.centerIn: parent
				visible: tile.add || !shown.any
				name: tile.add ? "plus" : tile.clip ? "play" : "image"
				size: 30; stroke: 1.6
				color: tile.add ? Theme.text2 : Qt.rgba(1, 1, 1, 0.75)
			}
			Row {
				id: shown
				anchors.fill: parent
				readonly property bool any: { for (const p of tile.pictures) if (p) return true; return false }
				Repeater {
					model: tile.pictures
					Item {
						id: slice
						required property string modelData
						required property int index
						width: pic.width / tile.pictures.length; height: pic.height
						clip: true
						Image {
							x: -slice.index * slice.width
							width: pic.width; height: pic.height
							source: slice.modelData
							fillMode: Image.PreserveAspectCrop
							sourceSize.width: 328; sourceSize.height: 206
							asynchronous: true
							opacity: status === Image.Ready ? 1 : 0
							Behavior on opacity { NumberAnimation { duration: Theme.normal } }
						}
					}
				}
			}
			Rectangle { anchors.fill: parent; visible: tile.state_ !== "ready" && shown.any; color: Qt.rgba(0, 0, 0, 0.28) }   // dimmed until it is here
			Rectangle {
				visible: tile.tag.length > 0
				x: 6; y: parent.height - height - 6
				width: tagText.implicitWidth + 12; height: 17; radius: 8.5
				color: Qt.rgba(0, 0, 0, 0.55)
				Text { id: tagText; anchors.centerIn: parent; text: tile.tag; color: "#ffffff"; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
			}
			// Play mark on a clip that is here.
			Rectangle {
				visible: tile.clip && tile.state_ === "ready"
				anchors.centerIn: parent
				width: 30; height: 30; radius: 15
				color: Qt.rgba(0.08, 0.08, 0.1, 0.55)
				Ico { anchors.centerIn: parent; anchors.horizontalCenterOffset: 1; name: "playfill"; size: 14; filled: true; stroke: 0.5; color: "#ffffff" }
			}
			// The corner disc.
			Rectangle {
				id: badge
				visible: tile.state_ !== "ready" && !tile.add
				x: parent.width - 32; y: parent.height - 32
				width: 26; height: 26; radius: 13
				color: Qt.rgba(0.11, 0.11, 0.125, 0.65)
				border { width: 1; color: Qt.rgba(1, 1, 1, 0.3) }
				readonly property color ink: tile.state_ === "failed" ? "#ff9f0a" : "#ffffff"
				Ico { anchors.centerIn: parent; visible: tile.state_ === "none" || tile.state_ === "failed"; name: "down"; size: 15; stroke: 1.9; color: badge.ink }
				Ico { anchors.centerIn: parent; visible: tile.state_ === "queued"; name: "clock"; size: 15; stroke: 1.9; color: badge.ink }
				Canvas {
					id: ring
					anchors.fill: parent
					visible: tile.state_ === "busy" || tile.state_ === "paused"
					readonly property int part: tile.percent
					onPartChanged: requestPaint()
					onVisibleChanged: requestPaint()
					onPaint: {
						const c = getContext("2d")
						c.reset()
						c.lineWidth = 2.5; c.lineCap = "round"
						c.strokeStyle = "rgba(255,255,255,0.3)"
						c.beginPath(); c.arc(13, 13, 9, 0, 2 * Math.PI); c.stroke()
						c.strokeStyle = "#ffffff"
						c.beginPath(); c.arc(13, 13, 9, -Math.PI / 2, -Math.PI / 2 + Math.max(0.14, 2 * Math.PI * part / 100)); c.stroke()
					}
				}
				Rectangle { anchors.centerIn: parent; visible: tile.state_ === "busy"; width: 6; height: 6; radius: 1; color: "#ffffff" }   // stop
				Ico { anchors.centerIn: parent; visible: tile.state_ === "paused"; name: "down"; size: 9; stroke: 2.4; color: "#ffffff" }
			}
		}
		Rectangle { anchors.fill: pic; radius: pic.radius; color: "transparent"; border { width: 1; color: Theme.line } visible: !tile.selected }
		scale: ma.pressed ? 0.97 : 1
		Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
	}
	Text {
		anchors { top: frame.bottom; topMargin: 5; left: parent.left; right: parent.right }
		text: tile.title
		horizontalAlignment: Text.AlignHCenter
		elide: Text.ElideRight
		color: tile.selected ? Theme.text : Theme.text2
		font { family: Theme.font; pixelSize: 11; weight: tile.selected ? Font.DemiBold : Font.Normal }
	}
	MouseArea {
		id: ma
		anchors.fill: parent
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		onClicked: e => { if (e.button === Qt.RightButton) tile.menu(); else tile.clicked() }
	}
}
