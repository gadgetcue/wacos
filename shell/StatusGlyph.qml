import QtQuick
import QtQuick.Shapes
import "lib/Icons.js" as Icons

// The menu bar's Wi-Fi, speaker and Bluetooth symbols with MacDock's states: arcs by signal strength,
// speaker waves by volume (red with a slash when muted), dots beside Bluetooth while something is connected.
Item {
	id: g
	property string kind              // "wifi", "sound" or "bt"
	property real value: 1            // signal or volume, 0..1
	property bool off: false          // Wi-Fi or Bluetooth off, or not connected; sound muted
	property bool linked: false       // a Bluetooth device is connected
	readonly property color ink: Theme.barText
	readonly property color faint: Qt.rgba(1, 1, 1, 0.3)
	readonly property color muted: "#ff6961"
	implicitWidth: 18
	implicitHeight: 18

	Item {
		width: 24; height: 24; anchors.centerIn: parent; scale: 18 / 24

		Shape {
			id: wifi
			visible: g.kind === "wifi"
			anchors.fill: parent
			preferredRendererType: Shape.CurveRenderer
			readonly property int bars: g.off ? 0 : g.value >= 0.66 ? 3 : g.value >= 0.33 ? 2 : 1
			ShapePath { strokeColor: "transparent"; fillColor: g.off ? g.faint : g.ink; PathSvg { path: "M9.2 16.4a4.1 4.1 0 0 1 5.6 0L12 19.3z" } }
			ShapePath { strokeColor: "transparent"; fillColor: wifi.bars > 1 ? g.ink : g.faint; PathSvg { path: "M5.7 12.7C7.4 11.1 9.6 10.2 12 10.2s4.6.9 6.3 2.5l-1.8 1.9c-1.2-1.1-2.8-1.8-4.5-1.8s-3.3.7-4.5 1.8z" } }
			ShapePath { strokeColor: "transparent"; fillColor: wifi.bars > 2 ? g.ink : g.faint; PathSvg { path: "M2.2 9C4.9 6.5 8.3 5.1 12 5.1s7.1 1.4 9.8 3.9l-1.7 1.8C17.9 8.8 15.1 7.6 12 7.6S6.1 8.8 3.9 10.8z" } }
			ShapePath { strokeColor: g.off ? g.ink : "transparent"; strokeWidth: 1.7; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M4.5 4.5l15 15" } }
		}

		Shape {
			id: sound
			visible: g.kind === "sound"
			anchors.fill: parent
			preferredRendererType: Shape.CurveRenderer
			readonly property int waves: g.value <= 0 ? 0 : g.value <= 0.33 ? 1 : g.value <= 0.66 ? 2 : 3
			function wave(n) { return g.off ? "transparent" : n <= waves ? g.ink : g.faint }
			ShapePath { strokeColor: "transparent"; fillColor: g.off ? g.muted : g.ink; PathSvg { path: Icons.speakerBody } }
			ShapePath { strokeColor: sound.wave(1); strokeWidth: 1.6; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M14 9.8a3.2 3.2 0 0 1 0 4.4" } }
			ShapePath { strokeColor: sound.wave(2); strokeWidth: 1.6; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M16.3 7.8a6.2 6.2 0 0 1 0 8.4" } }
			ShapePath { strokeColor: sound.wave(3); strokeWidth: 1.6; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M18.7 5.8a9.2 9.2 0 0 1 0 12.4" } }
			ShapePath { strokeColor: g.off ? g.muted : "transparent"; strokeWidth: 1.7; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M4 4.5l16 15" } }
		}

		Shape {
			visible: g.kind === "bt"
			anchors.fill: parent
			opacity: g.off ? 0.5 : 1
			preferredRendererType: Shape.CurveRenderer
			ShapePath { strokeColor: g.ink; strokeWidth: 1.7; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"; PathSvg { path: "M7 7l10 10-5 5V2l5 5L7 17" } }
			ShapePath { strokeColor: g.linked ? g.ink : "transparent"; strokeWidth: 2.4; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M4.5 12h.01M19.5 12h.01" } }
			ShapePath { strokeColor: g.off ? g.ink : "transparent"; strokeWidth: 1.7; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathSvg { path: "M4 4l16 16" } }
		}
	}
}
