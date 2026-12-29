import QtQuick

// A menu drawn inside the window. Fill the window with it and call popup(x, y, items), where items is a
// list of [label, function] (optionally [label, function, checked]) and null for a divider.
Item {
	id: root
	anchors.fill: parent
	z: 900
	visible: card.opacity > 0.01
	property var items: []
	property bool open: false
	function popup(x, y, list) {
		items = list
		card.x = Math.max(6, Math.min(x, width - card.width - 6))
		card.y = Math.max(6, Math.min(y, height - card.height - 6))
		open = true
	}
	function close() { open = false }
	Shortcut { sequence: "Escape"; enabled: root.open; onActivated: root.close() }
	MouseArea { anchors.fill: parent; enabled: root.open; acceptedButtons: Qt.AllButtons; onPressed: root.close() }
	Rectangle {
		id: card
		width: Math.max(170, col.implicitWidth + 12); height: col.implicitHeight + 12
		radius: 12
		color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.97) : Qt.rgba(0.97, 0.975, 0.98, 0.97)
		border { width: 1; color: Theme.line }
		opacity: root.open ? 1 : 0
		scale: root.open || !Theme.menuAnim ? 1 : 0.97
		transformOrigin: Item.TopLeft
		property real slide: root.open ? 0 : -Theme.popSlide
		transform: Translate { y: card.slide }
		Behavior on opacity { NumberAnimation { duration: root.open ? Theme.popOpen : Theme.popClose; easing.type: root.open ? Easing.OutCubic : Easing.Linear } }
		Behavior on scale { NumberAnimation { duration: root.open ? Theme.popOpen : Theme.popClose; easing.type: root.open ? Easing.OutCubic : Easing.Linear } }
		Behavior on slide { NumberAnimation { duration: root.open ? Theme.popOpen : Theme.popClose; easing.type: root.open ? Easing.OutCubic : Easing.Linear } }
		Column {
			id: col
			x: 6; y: 6
			Repeater {
				model: root.items
				Item {
					id: row
					required property var modelData
					readonly property bool divider: modelData === null
					implicitWidth: divider ? 10 : label.implicitWidth + 44
					width: Math.max(card.width - 12, implicitWidth); height: divider ? 9 : 26
					Rectangle { visible: row.divider; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
					Rectangle { visible: !row.divider && hov.containsMouse; anchors.fill: parent; radius: 7; color: Theme.accent }
					Ico { visible: !row.divider && row.modelData.length > 2 && row.modelData[2] === true; name: "check"; size: 12; stroke: 2.2; x: 7; anchors.verticalCenter: parent.verticalCenter; color: hov.containsMouse ? "#ffffff" : Theme.text }
					Text {
						id: label
						visible: !row.divider
						x: 24; anchors.verticalCenter: parent.verticalCenter
						text: row.divider ? "" : row.modelData[0]
						color: hov.containsMouse ? "#ffffff" : Theme.text
						opacity: !row.divider && row.modelData[1] === null ? 0.45 : 1
						font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					}
					MouseArea { id: hov; anchors.fill: parent; hoverEnabled: !row.divider && row.modelData[1] !== null; enabled: !row.divider; onClicked: { root.close(); if (row.modelData[1]) row.modelData[1]() } }
				}
			}
		}
	}
}
