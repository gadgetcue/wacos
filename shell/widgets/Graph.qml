import QtQuick
import QtQuick.Shapes

// A line graph of the last values, filled faintly underneath. The scale follows the largest value unless top is set.
Item {
	id: graph
	property var values: []
	property color tint: "#0a84ff"
	property real cap: 0             // 0 = the largest value shown
	readonly property real peak: { let m = cap > 0 ? cap : 1; if (cap <= 0) for (const v of values) if (v > m) m = v; return m }
	function line(close) {
		const n = values.length; if (n < 2 || width <= 0) return ""
		let s = ""
		for (let i = 0; i < n; i++) s += (i === 0 ? "M" : "L") + (i * width / (n - 1)).toFixed(1) + " " + (height - 1 - Math.min(1, values[i] / peak) * (height - 3)).toFixed(1)
		return close ? s + "L" + width + " " + height + "L0 " + height + "Z" : s
	}
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(graph.tint, 0.18); PathSvg { path: graph.line(true) } }
		ShapePath { strokeColor: graph.tint; strokeWidth: 1.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: graph.line(false) } }
	}
}
