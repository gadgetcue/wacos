import QtQuick

// The charging animations around the pop-up's icon (Settings: Rapid Charge animation). Each is a handful of
// small shapes moved by one looping clock; it runs only while the charging pop-up is on screen.
Item {
	id: fx
	property string fx: "particles"           // particles, pulse, ripples, sparks, orbit, glow
	property color color: "#30d158"
	property real t: 0
	width: 32; height: 32
	NumberAnimation on t { from: 0; to: 1; duration: 1600; loops: Animation.Infinite; running: true }

	// Energy particles: dots drift in from the right and fall into the icon.
	Repeater {
		model: fx.fx === "particles" ? 7 : 0
		Rectangle {
			required property int index
			readonly property real p: (fx.t + index / 7) % 1
			width: 3 + (index % 3); height: width; radius: width / 2; color: fx.color
			x: 16 + (1 - p) * (60 + index * 9) - width / 2
			y: 16 + Math.sin(p * 6.28 + index * 1.7) * 7 * (1 - p) - height / 2
			opacity: Math.min(1, p * 3) * (1 - p * p)
		}
	}
	// Pulse: the well breathes.
	Rectangle {
		visible: fx.fx === "pulse"
		anchors.centerIn: parent
		width: 32 + 14 * Math.sin(fx.t * 3.1416); height: width; radius: width / 2
		color: "transparent"; border.width: 2; border.color: Qt.alpha(fx.color, 0.7 * (1 - Math.sin(fx.t * 3.1416) * 0.6))
	}
	// Ripples: rings leave the well and fade.
	Repeater {
		model: fx.fx === "ripples" ? 3 : 0
		Rectangle {
			required property int index
			readonly property real p: (fx.t + index / 3) % 1
			anchors.centerIn: parent
			width: 32 + p * 38; height: width; radius: width / 2
			color: "transparent"; border.width: 1.5; border.color: Qt.alpha(fx.color, 0.8 * (1 - p))
		}
	}
	// Sparks: short strokes fly outward.
	Repeater {
		model: fx.fx === "sparks" ? 8 : 0
		Rectangle {
			required property int index
			readonly property real p: (fx.t * 1.5 + (index * 0.37) % 1) % 1
			readonly property real a: index * 0.785 + 0.3
			width: 6; height: 1.6; radius: 0.8; color: fx.color
			x: 16 + Math.cos(a) * (17 + p * 16) - 3; y: 16 + Math.sin(a) * (17 + p * 16) - 0.8
			rotation: a * 57.3
			opacity: 1 - p
		}
	}
	// Orbit: one bright dot and its tail circle the well.
	Repeater {
		model: fx.fx === "orbit" ? 6 : 0
		Rectangle {
			required property int index
			readonly property real a: (fx.t - index * 0.025) * 6.2832
			width: 5 - index * 0.6; height: width; radius: width / 2; color: fx.color
			x: 16 + Math.cos(a) * 21 - width / 2; y: 16 + Math.sin(a) * 21 - height / 2
			opacity: 1 - index / 6
		}
	}
	// Glow: a soft light behind the well.
	Rectangle {
		visible: fx.fx === "glow"
		anchors.centerIn: parent
		width: 58; height: 58; radius: 29
		opacity: 0.25 + 0.3 * Math.sin(fx.t * 3.1416)
		gradient: Gradient {
			orientation: Gradient.Horizontal
			GradientStop { position: 0; color: Qt.alpha(fx.color, 0) }
			GradientStop { position: 0.5; color: Qt.alpha(fx.color, 0.9) }
			GradientStop { position: 1; color: Qt.alpha(fx.color, 0) }
		}
	}
}
