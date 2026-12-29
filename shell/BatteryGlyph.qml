import QtQuick
import QtQuick.Shapes

// The battery in the menu bar, after MacDock's: filled to the level, green on power, yellow in Low Power Mode,
// red at 20% and under, with the charging looks of MacDock's "battery-icon" setting.
Item {
	id: g
	property real level: 1           // 0..1
	property bool charging: false
	property bool onAc: false
	property bool saver: false
	property bool rapid: false       // Rapid Charge: energy streams into the battery
	property int look: 0             // 0 Current, 1 Bolt cut-out, 2 Green with white bolt, 3 Bolt beside, 4 Percentage inside
	readonly property int pct: Math.round(level * 100)
	readonly property bool power: charging || onAc
	readonly property color state: power ? "#32d74b" : saver ? "#ffd60a" : pct <= 20 ? "#ff453a" : Theme.barText
	readonly property color fill: look === 1 && power ? Qt.rgba(1, 1, 1, 0.59) : state
	readonly property color gap: "#28303e"      // the edge that keeps a mark readable on the fill
	readonly property string boltPath: "M12.8 0L7 9h3.4L9.2 16l5.8-9h-3.4z"
	readonly property string plugPath: "M7.8 5.5h8.4v2.6a4.2 4.2 0 0 1-3.2 4.1V15.5h-2v-3.3a4.2 4.2 0 0 1-3.2-4.1zM8.9 1h1.6v4H8.9zM13.5 1h1.6v4h-1.6z"
	implicitWidth: look === 3 ? 34 : look === 4 ? 31 : 25
	implicitHeight: 16

	// A bolt or plug drawn in a 22 x 16 box centred on the battery body.
	component Mark: Shape {
		property string d
		property color paint
		width: 22; height: 16
		preferredRendererType: Shape.CurveRenderer
		ShapePath { strokeColor: g.gap; strokeWidth: 2.4; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"; PathSvg { path: d } }
		ShapePath { strokeColor: "transparent"; fillColor: paint; PathSvg { path: d } }
	}

	Item {
		visible: g.look !== 4
		width: 25; height: 16
		Rectangle { y: 2; width: 22; height: 12; radius: 3.5; color: "transparent"; border { width: 1; color: Qt.rgba(1, 1, 1, 0.55) } }
		Rectangle { x: 2; y: 4; width: Math.max(2, 18 * g.level); height: 8; radius: Math.min(2, width / 2); color: g.fill }
		Rectangle { x: 23; y: 5.5; width: 2; height: 5; radius: 1; color: Qt.rgba(1, 1, 1, 0.59) }
		Mark {
			visible: g.power && g.look !== 3
			d: g.charging ? g.boltPath : g.plugPath
			paint: g.look === 0 ? g.fill : "#ffffff"
		}
		Mark { visible: g.power && g.look === 3; x: 19; scale: 0.85; d: g.boltPath; paint: "#ffffff" }
	}

	// iOS: a solid pill filled to the level with the number in it, and a small bolt while on power.
	Item {
		visible: g.look === 4
		width: g.power ? 28 : 27; height: 14; y: 1
		Rectangle { anchors.fill: parent; radius: 4.5; color: Qt.rgba(1, 1, 1, 0.47) }
		Item {
			width: parent.width * Math.max(0.04, g.level); height: 14; clip: true
			Rectangle { width: g.power ? 28 : 27; height: 14; radius: 4.5; color: g.state }
		}
		Rectangle { x: parent.width + 0.5; y: 4.5; width: 2; height: 5; radius: 1; color: Qt.rgba(1, 1, 1, 0.47) }
		Text {
			width: parent.width - (g.power ? 6 : 0); height: parent.height
			horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
			text: g.pct; color: "#181e28"; font { family: Theme.font; pixelSize: 10; weight: Font.ExtraBold; features: ({ tnum: 1 }) }
		}
		Mark { visible: g.power; x: parent.width - 16; y: -1; scale: 0.6; d: g.boltPath; paint: "#181e28" }
	}

	// Five particles that speed into the battery from its left while Rapid Charge is at work.
	Repeater {
		model: g.rapid && g.visible ? 5 : 0
		Rectangle {
			id: dot
			required property int index
			property real phase: 0
			readonly property real run: Math.pow((phase + index * 0.2) % 1, 1.4)
			x: -16 + 18 * run - width
			y: 8 + ((index * 37 % 9) - 4) / 4 * 5 * (1 - run) - 1
			width: 6; height: 2; radius: 1
			color: "#d2ffdc"
			opacity: Math.sin(Math.PI * ((phase + index * 0.2) % 1))
			NumberAnimation on phase { from: 0; to: 1; duration: 1100; loops: Animation.Infinite }
		}
	}
}
