import QtQuick
import QtQuick.Shapes

// The three window buttons, the same in every WacOS window and (drawn from these numbers) in the frame of
// other apps' windows (tools/decoration). Measurements follow MacDock's, taken from a macOS 27 recording:
//   discs 15 px across, 26 px from centre to centre; the first disc's top left corner 18 px in from the window's corner
//   close #ff5f57 (rim #e0443e, symbol #4d0000), minimise #febc2e (rim #dea123, symbol #8c4c00),
//   zoom #28c840 (rim #1aab29, symbol #006500); rim 0.75 px
//   window not in front: #4d4d50 with rim #5e5e62 in dark, #d1d1d6 with rim #bebec3 in light, no symbols
//   pointer over any of the three: all three symbols fade in; a pressed disc dims to 76 %
Row {
	id: root
	readonly property int d: 15
	readonly property int pitch: 26
	property bool active: true      // the window is in front
	property bool zoomed: false     // the zoom symbol points inward
	property bool canMinimise: true // false: the disc is grey and does nothing (Apple: a settings window dims minimise and zoom)
	property bool canZoom: true
	signal closeClicked()
	signal minimiseClicked()
	signal zoomClicked()
	spacing: pitch - d
	HoverHandler { id: over }
	readonly property real glyph: over.hovered ? 1 : 0
	Repeater {
		model: [
			{ fill: "#ff5f57", rim: "#e0443e", ink: "#4d0000" },
			{ fill: "#febc2e", rim: "#dea123", ink: "#8c4c00" },
			{ fill: "#28c840", rim: "#1aab29", ink: "#006500" }
		]
		Rectangle {
			id: disc
			required property var modelData
			required property int index
			readonly property bool usable: index === 0 || (index === 1 ? root.canMinimise : root.canZoom)
			readonly property bool lit: usable && (root.active || over.hovered)
			readonly property real dim: press.pressed && lit ? 0.76 : 1
			width: root.d; height: root.d; radius: root.d / 2
			color: lit ? Qt.darker(modelData.fill, 1 / dim) : (Theme.dark ? "#4d4d50" : "#d1d1d6")
			border { width: 0.75; color: lit ? Qt.darker(modelData.rim, 1 / dim) : (Theme.dark ? "#5e5e62" : "#bebec3") }
			Shape {
				anchors.fill: parent
				visible: disc.lit && opacity > 0.02
				opacity: root.glyph * 0.92
				Behavior on opacity { NumberAnimation { duration: root.glyph > 0 ? Theme.fast * 0.6 : Theme.fast; easing.type: Easing.OutCubic } }
				preferredRendererType: Shape.CurveRenderer
				// Cross and bar: round-capped strokes. Zoom: two filled triangles split by a diagonal gap.
				ShapePath {
					strokeColor: disc.index === 2 ? "transparent" : disc.modelData.ink
					strokeWidth: root.d * (disc.index === 1 ? 0.12 : 0.095)
					fillColor: disc.index === 2 ? disc.modelData.ink : "transparent"
					capStyle: ShapePath.RoundCap
					PathSvg {
						path: {
							const c = root.d / 2
							if (disc.index === 0) { const a = root.d * 0.2; return `M${c - a} ${c - a}L${c + a} ${c + a}M${c - a} ${c + a}L${c + a} ${c - a}` }
							if (disc.index === 1) { const a = root.d * 0.29; return `M${c - a} ${c}L${c + a} ${c}` }
							const h = root.d * 0.23, leg = h * 1.5
							let p = ""
							for (const side of [-1, 1]) {
								const at = root.zoomed ? side * root.d * 0.04 : side * h, to = root.zoomed ? side * leg : -side * leg
								p += `M${c + at} ${c + at}L${c + at + to} ${c + at}L${c + at} ${c + at + to}Z`
							}
							return p
						}
					}
				}
			}
			MouseArea {
				id: press
				anchors { fill: parent; margins: -4 }
				onClicked: { if (!disc.usable) return; if (disc.index === 0) root.closeClicked(); else if (disc.index === 1) root.minimiseClicked(); else root.zoomClicked() }
			}
		}
	}
}
