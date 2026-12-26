import QtQuick

// A capsule of choices, one lit. model: [[value, label or "", icon or ""], ...]
Rectangle {
	id: seg
	property var model: []
	property var value
	property real cell: 0            // width of one choice; 0 = fit the label
	signal picked(var value)
	height: 30; radius: 15; color: Theme.fill
	width: row.width + 4
	Row {
		id: row
		x: 2; y: 2
		Repeater {
			model: seg.model
			Rectangle {
				id: c
				required property var modelData
				readonly property bool lit: seg.value === modelData[0]
				height: 26; radius: 13
				width: seg.cell > 0 ? seg.cell : (lab.visible ? lab.implicitWidth : 0) + (ic.visible ? 18 : 0) + (lab.visible && ic.visible ? 6 : 0) + 22
				color: lit ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : "#ffffff") : "transparent"
				Row {
					anchors.centerIn: parent; spacing: 6
					WIco { id: ic; visible: !!c.modelData[2]; name: c.modelData[2] || ""; size: 16; anchors.verticalCenter: parent.verticalCenter }
					Text { id: lab; visible: !!c.modelData[1]; text: c.modelData[1] || ""; color: Theme.text; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; pixelSize: 12; weight: c.lit ? Font.DemiBold : Font.Normal } }
				}
				MouseArea { anchors.fill: parent; onClicked: seg.picked(c.modelData[0]) }
			}
		}
	}
}
