import QtQuick

// The Liquid Glass rim, ported from MacDock (GlassRim.cs): bright just inside the top and
// bottom edges, fading to nothing toward the left and right sides, and in light mode a thin
// dark line outside the sides. Painted once per size and theme.
Canvas {
	id: rim
	property real radius: 20
	property bool light: !Theme.dark
	property real strength: 1.0
	anchors.fill: parent
	anchors.margins: -1 // one spare pixel around the shape for the outer line
	antialiasing: false
	renderStrategy: Canvas.Immediate
	onRadiusChanged: requestPaint()
	onLightChanged: requestPaint()
	onStrengthChanged: requestPaint()
	onWidthChanged: requestPaint()
	onHeightChanged: requestPaint()

	// White strength by depth inside the edge (in pixels of the reference picture, "per" of them to one of ours).
	readonly property var darkDepth: [.5, 1.5, 2.5, 3.5, 5.5, 7.5, 9.5, 12, 18]
	readonly property var darkWhite: [.65, .47, .32, .12, .085, .048, .035, .02, 0]
	readonly property var lightDepth: [.5, 1.5, 2.5, 3.5, 4.5, 5.5, 7.5, 9.5, 13.5, 20, 30]
	readonly property var lightWhite: [.97, .78, .36, .19, .18, .145, .11, .075, .035, .015, 0]
	// By degrees away from straight up or down.
	readonly property var angles: [0, 30, 60, 90]
	readonly property var darkTurn: [1, .40, .16, 0]
	readonly property var lightTurn: [1, .50, .17, .04]
	readonly property var lightLine: [.19, .13, .50, .66]

	function along(x, y, v) {
		if (v <= x[0]) return y[0]
		for (let i = 1; i < x.length; i++)
			if (v <= x[i]) return y[i - 1] + (y[i] - y[i - 1]) * (v - x[i - 1]) / (x[i] - x[i - 1])
		return y[y.length - 1]
	}

	onPaint: {
		const bw = Math.round(width), bh = Math.round(height)
		const ctx = getContext("2d")
		ctx.clearRect(0, 0, bw, bh)
		if (bw < 8 || bh < 8) return
		const w = bw - 2, h = bh - 2
		const r = Math.max(1, Math.min(radius, Math.min(w, h) / 2))
		const depth = light ? lightDepth : darkDepth, white = light ? lightWhite : darkWhite, turn = light ? lightTurn : darkTurn
		const per = light ? 3.14 : 3.42, reach = depth[depth.length - 1] / per + 1
		const hw = w / 2 - r, hh = h / 2 - r
		const N = 3
		const dot = (x, y, w_, v, al) => {
			const c = Math.round(255 * v / al)
			ctx.fillStyle = "rgba(" + c + "," + c + "," + c + "," + al.toFixed(3) + ")"
			ctx.fillRect(x, y, w_, 1)
		}
		for (let y = 0; y < (bh + 1) / 2; y++) {
			for (let x = 0; x < (bw + 1) / 2; x++) {
				const mx = Math.abs(x + .5 - bw / 2) - hw, my = Math.abs(y + .5 - bh / 2) - hh
				const far = mx > 0 && my > 0 ? Math.sqrt(mx * mx + my * my) - r : Math.max(mx, my) - r
				if (far > 1.5) continue
				if (far < -reach) break // from here to the middle of the row there is no rim
				let lit = 0, ln = 0
				for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
					const ax = Math.abs(x + (i + .5) / N - bw / 2) - hw, ay = Math.abs(y + (j + .5) / N - bh / 2) - hh
					const qx = Math.max(0, ax), qy = Math.max(0, ay), len = Math.sqrt(qx * qx + qy * qy)
					const outside = len > 0 ? len - r : Math.max(ax, ay) - r
					const angle = len > 0 ? Math.atan2(qx, qy) * 180 / Math.PI : (ax > ay ? 90 : 0)
					if (outside <= 0) lit += along(depth, white, -outside * per) * along(angles, turn, angle)
					else if (light && outside * per <= 1.5) ln += along(angles, lightLine, angle)
				}
				const v = lit / (N * N) * strength, al = Math.min(1, v + ln / (N * N) * strength)
				const y2 = bh - 1 - y
				if (mx < -reach - 1) {
					// The straight middle of the row is one value: draw it in one piece, top and bottom.
					if (al > 0.003) { dot(x, y, bw - 2 * x, v, al); if (y2 !== y) dot(x, y2, bw - 2 * x, v, al) }
					break
				}
				if (al <= 0.003) continue
				const x2 = bw - 1 - x
				dot(x, y, 1, v, al)
				if (x2 !== x) dot(x2, y, 1, v, al)
				if (y2 !== y) { dot(x, y2, 1, v, al); if (x2 !== x) dot(x2, y2, 1, v, al) }
			}
		}
	}
}
