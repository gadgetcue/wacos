import QtQuick

// A menu at a point. items: [[label, action, { check, dim, icon }], null (a line), ...]
WPop {
	id: m
	property var items: []
	align: -1
	onClosed: open = false
	pad: 6
	panelWidth: 248
	function show(x, y, list) {
		items = list.filter((it, i, l) => it !== null || (i > 0 && i < l.length - 1 && l[i - 1] !== null))
		ax = x; ay = Math.min(y, m.height - Math.min(m.height - 24, items.reduce((h, it) => h + (it ? 28 : 9), 12)) - 8)
		open = true
	}
	Column {
		width: parent.width
		Repeater {
			model: m.items
			Item {
				id: row
				required property var modelData
				readonly property var o: modelData && modelData[2] ? modelData[2] : ({})
				width: parent.width; height: modelData ? 28 : 9
				Rectangle { visible: !row.modelData; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
				Rectangle { visible: !!row.modelData && mma.containsMouse && !row.o.dim; anchors.fill: parent; radius: 8; color: Theme.accent }
				Ico { visible: !!row.o.check; x: 8; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 13; stroke: 2.2; color: mma.containsMouse ? "#ffffff" : Theme.text }
				Text {
					visible: !!row.modelData; x: 26; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter
					text: row.modelData ? row.modelData[0] : ""; elide: Text.ElideRight
					color: mma.containsMouse && !row.o.dim ? "#ffffff" : Theme.text; opacity: row.o.dim ? 0.4 : 1
					font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
				}
				MouseArea {
					id: mma; anchors.fill: parent; hoverEnabled: true; enabled: !!row.modelData
					onClicked: { if (row.o.dim) return; m.open = false; if (row.modelData[1]) row.modelData[1]() }
				}
			}
		}
	}
}
