import QtQuick

// The floating glass surface: tint, bright top rim, hairline edge.
// The blur behind it is requested by the window that hosts it.
Rectangle {
	id: root
	property bool strong: false
	radius: Theme.radius
	color: strong ? Theme.glassStrong : Theme.glass
	border.width: 1
	border.color: Theme.rim

	// Soft highlight along the top edge, as if lit from above.
	Rectangle {
		anchors { fill: parent; margins: 1 }
		radius: parent.radius - 1
		color: "transparent"
		gradient: Gradient {
			GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.10 : 0.35) }
			GradientStop { position: 0.18; color: Qt.rgba(1, 1, 1, 0.0) }
			GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
		}
	}
}
