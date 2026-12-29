import QtQuick

// The little sound bars beside what is playing. They move only while music plays and the bars are on screen.
Row {
	id: bars
	property bool running: false
	property color color: Theme.accent
	property int count: 4
	property real tall: 12
	spacing: 2
	Repeater {
		model: bars.count
		Rectangle {
			id: bar
			required property int index
			width: 2.5; radius: 1.25; color: bars.color
			anchors.verticalCenter: parent.verticalCenter
			height: 3
			SequentialAnimation on height {
				running: bars.running && bars.visible && Theme.motion
				loops: Animation.Infinite
				NumberAnimation { to: bars.tall * (0.6 + 0.4 * ((bar.index * 7) % 5) / 4); duration: 300 + bar.index * 85; easing.type: Easing.InOutSine }
				NumberAnimation { to: 3; duration: 300 + bar.index * 85; easing.type: Easing.InOutSine }
			}
		}
	}
}
