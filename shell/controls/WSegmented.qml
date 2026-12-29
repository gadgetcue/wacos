import QtQuick
import ".."

// A segmented control: a compact rounded track, a raised pill that slides to the chosen segment, hairlines
// between the others. options: [{ value, label }].
Rectangle {
	id: sg
	property var options: []
	property var value
	property int segWidth: 0          // 0: as wide as the longest label needs
	signal picked(var v)
	readonly property int count: options.length
	readonly property int at: { for (let i = 0; i < count; i++) if (String(options[i].value) === String(value)) return i; return -1 }
	readonly property real each: segWidth > 0 ? segWidth : Math.max(44, meter.widest + 22)
	implicitWidth: each * count + 4
	implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	radius: 8
	color: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.07)
	opacity: enabled ? 1 : 0.43
	Item {
		id: meter
		visible: false
		property real widest: { let w = 0; for (let i = 0; i < sizes.count; i++) { const it = sizes.itemAt(i); if (it) w = Math.max(w, it.implicitWidth) } return w }
		Repeater { id: sizes; model: sg.options; Text { required property var modelData; text: modelData.label; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } } }
	}
	Rectangle {   // the raised pill
		visible: sg.at >= 0
		x: 2 + Math.max(0, sg.at) * sg.each; y: 2; width: sg.each; height: parent.height - 4; radius: 6
		color: Theme.dark ? "#68686e" : "#ffffff"
		Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		Rectangle { z: -1; x: -0.5; y: 0.5; width: parent.width + 1; height: parent.height + 0.5; radius: 6.5; color: Qt.rgba(0, 0, 0, Theme.dark ? 0.26 : 0.14) }
	}
	Repeater {
		model: sg.options
		Item {
			id: seg
			required property var modelData
			required property int index
			x: 2 + index * sg.each; y: 2; width: sg.each; height: sg.height - 4
			Rectangle { visible: seg.index > 0 && seg.index !== sg.at && seg.index - 1 !== sg.at; x: 0; y: 6; width: 1; height: parent.height - 12; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(0, 0, 0, 0.13) }
			Rectangle { anchors.fill: parent; radius: 6; visible: sma.containsMouse && seg.index !== sg.at; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.05) }
			Text {
				anchors.centerIn: parent
				width: Math.min(implicitWidth, parent.width - 8); elide: Text.ElideRight
				text: seg.modelData.label
				color: Theme.dark && seg.index === sg.at ? "#ffffff" : Theme.text
				font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold }
			}
			MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; onPressed: if (seg.index !== sg.at) sg.picked(seg.modelData.value) }
		}
	}
}
