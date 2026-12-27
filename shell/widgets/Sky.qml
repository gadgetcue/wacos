import QtQuick
import QtQuick.Shapes
import "../lib/Widgets.js" as W

// A weather picture drawn from plain shapes: sun or moon, cloud, rain, snow, lightning, fog.
Item {
	id: sky
	property int code: 0
	property bool day: true
	property real k: 1                 // 1 = 28 px wide
	readonly property string kind: W.skyKind(code)
	width: 28 * k; height: 24 * k
	// sun or moon
	Rectangle {
		visible: sky.kind === "clear" || sky.kind === "partly"
		width: (sky.kind === "clear" ? 18 : 13) * sky.k; height: width; radius: width / 2
		x: sky.kind === "clear" ? (sky.width - width) / 2 : sky.width - width - 1 * sky.k
		y: sky.kind === "clear" ? (sky.height - height) / 2 : 0
		color: sky.day ? "#ffd60a" : "#e8e6da"
		Rectangle { visible: !sky.day; width: parent.width * 0.8; height: width; radius: width / 2; x: parent.width * 0.38; y: -parent.height * 0.12; color: "#2a3350"; opacity: 0.9 }
	}
	// cloud
	Item {
		visible: sky.kind !== "clear"
		width: 24 * sky.k; height: 14 * sky.k
		x: sky.kind === "partly" ? 0 : (sky.width - width) / 2
		y: sky.kind === "partly" ? 8 * sky.k : sky.kind === "cloud" || sky.kind === "fog" ? 5 * sky.k : 1 * sky.k
		opacity: sky.kind === "fog" ? 0.7 : 1
		Rectangle { x: 0; y: parent.height * 0.42; width: parent.width; height: parent.height * 0.58; radius: height / 2; color: "#ffffff" }
		Rectangle { x: parent.width * 0.16; y: parent.height * 0.14; width: parent.width * 0.4; height: width; radius: width / 2; color: "#ffffff" }
		Rectangle { x: parent.width * 0.42; y: 0; width: parent.width * 0.46; height: width; radius: width / 2; color: "#ffffff" }
	}
	// rain, snow, lightning, fog lines
	Repeater {
		model: sky.kind === "rain" || sky.kind === "storm" ? 3 : 0
		Rectangle { required property int index; x: (7 + index * 6.5) * sky.k; y: 17 * sky.k; width: 1.8 * sky.k; height: 5.5 * sky.k; radius: width / 2; rotation: 18; color: "#64d2ff"; visible: !(sky.kind === "storm" && index === 1) }
	}
	Shape {
		visible: sky.kind === "storm"
		x: 11 * sky.k; y: 14 * sky.k; width: 8 * sky.k; height: 10 * sky.k
		preferredRendererType: Shape.CurveRenderer
		ShapePath { strokeColor: "transparent"; fillColor: "#ffd60a"; scale: Qt.size(sky.k, sky.k); PathSvg { path: "M4.5 0 L0.5 5.5 H3.2 L2 10 L7 3.8 H4 Z" } }
	}
	Repeater {
		model: sky.kind === "snow" ? 3 : 0
		Rectangle { required property int index; x: (6.5 + index * 6.5) * sky.k; y: (17.5 + (index % 2) * 2.5) * sky.k; width: 3 * sky.k; height: width; radius: width / 2; color: "#ffffff" }
	}
	Repeater {
		model: sky.kind === "fog" ? 2 : 0
		Rectangle { required property int index; x: (4 + index * 3) * sky.k; y: (20 + index * 3) * sky.k; width: (18 - index * 4) * sky.k; height: 1.8 * sky.k; radius: height / 2; color: "#ffffff"; opacity: 0.75 }
	}
}
