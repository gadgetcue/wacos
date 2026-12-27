import QtQuick

// Segmented control: fully rounded capsule, the chosen segment's pill slides to its place.
Rectangle {
	id: root
	property var model: []
	property int current: 0
	property int segHeight: 28
	property int pad: 14
	property int fontSize: 12
	signal picked(int index)
	implicitHeight: segHeight + 4
	implicitWidth: row.implicitWidth + 4
	radius: height / 2
	color: Theme.fill
	Rectangle {
		id: pill
		readonly property Item target: reps.count > root.current && root.current >= 0 ? reps.itemAt(root.current) : null
		x: target ? target.x + 2 : 2; y: 2
		width: target ? target.width : 0; height: root.segHeight; radius: height / 2
		color: Theme.dark ? Qt.rgba(1, 1, 1, 0.20) : "#ffffff"
		border { width: Theme.dark ? 0 : 0.5; color: Qt.rgba(0, 0, 0, 0.08) }
		Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
	}
	Row {
		id: row
		x: 2; y: 2
		Repeater {
			id: reps
			model: root.model
			Item {
				id: seg
				required property var modelData
				required property int index
				width: label.implicitWidth + root.pad * 2; height: root.segHeight
				Text {
					id: label
					anchors.centerIn: parent
					text: seg.modelData
					color: Theme.text; opacity: seg.index === root.current ? 1 : 0.72
					font { family: Theme.font; pixelSize: root.fontSize; weight: seg.index === root.current ? Font.DemiBold : Font.Medium }
				}
				MouseArea { anchors.fill: parent; onClicked: { root.current = seg.index; root.picked(seg.index) } }
			}
		}
	}
}
