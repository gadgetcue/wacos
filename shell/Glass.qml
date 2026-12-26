import QtQuick

// The floating glass surface: a tint over the blurred backdrop, with MacDock's Liquid Glass rim.
// The blur behind it is requested by the window that hosts it.
Rectangle {
	id: root
	property bool strong: false
	property real rimStrength: 1.0
	radius: Theme.radius
	color: strong ? Theme.glassStrong : Theme.glass
	border.width: Prefs.glassRim ? 0 : 1
	border.color: Theme.rim

	// A faint lift toward the top, as if lit from above.
	Rectangle {
		anchors.fill: parent
		radius: parent.radius
		gradient: Gradient {
			GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.dark ? 0.05 : 0.18) }
			GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.0) }
			GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.dark ? 0.06 : 0.0) }
		}
	}
	Loader {
		anchors.fill: parent
		active: Prefs.glassRim
		sourceComponent: GlassRim { radius: root.radius; strength: root.rimStrength }
	}
}
