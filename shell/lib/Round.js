// Gives the outline icons rounded corners, in the manner of SF Symbols: wherever two straight
// strokes of a path meet at an angle, the point is replaced by a soft curve. Outlines that close
// on themselves (boxes, folders, the play triangle) are rounded more than open ones (chevrons,
// ticks). Curves and arcs that are already in a path are left as they are.
.pragma library

var ARGS = { M: 2, L: 2, H: 1, V: 1, C: 6, S: 4, Q: 4, T: 2, A: 7, Z: 0 }
var done = {}

// Subpaths of absolute segments: { x0, y0, closed, segs: [{ c, a, x, y }] }
function parse(d) {
	const t = d.match(/[a-zA-Z]|-?(?:\d*\.\d+|\d+\.?)(?:e-?\d+)?/g) || []
	const out = []
	let sub = null, cmd = "", x = 0, y = 0, i = 0
	while (i < t.length) {
		if (/^[a-zA-Z]$/.test(t[i])) cmd = t[i++]
		const C = cmd.toUpperCase(), rel = cmd !== C
		if (ARGS[C] === undefined) return null
		if (C === "Z") {
			if (sub) { sub.closed = true; x = sub.x0; y = sub.y0; sub = null }
			cmd = ""
			continue
		}
		const a = []
		for (let k = 0; k < ARGS[C]; k++) a.push(Number(t[i++]))
		if (a.some(v => isNaN(v))) return null
		if (rel) {
			if (C === "H") a[0] += x
			else if (C === "V") a[0] += y
			else if (C === "A") { a[5] += x; a[6] += y }
			else for (let k = 0; k < a.length; k += 2) { a[k] += x; a[k + 1] += y }
		}
		if (C === "M") {
			x = a[0]; y = a[1]
			sub = { x0: x, y0: y, closed: false, segs: [] }
			out.push(sub)
			cmd = rel ? "l" : "L"     // further pairs are lines
			continue
		}
		if (!sub) { sub = { x0: x, y0: y, closed: false, segs: [] }; out.push(sub) }
		const nx = C === "H" ? a[0] : C === "V" ? x : a[a.length - 2]
		const ny = C === "V" ? a[0] : C === "H" ? y : a[a.length - 1]
		sub.segs.push({ c: C === "H" || C === "V" ? "L" : C, a: a, x: nx, y: ny })
		x = nx; y = ny
	}
	return out
}

function f(v) { return Math.round(v * 1000) / 1000 }

function write(sub) {
	let segs = sub.segs.slice()
	const last = segs[segs.length - 1]
	const gap = last && Math.hypot(last.x - sub.x0, last.y - sub.y0) > 0.001
	const closed = sub.closed || (!!last && !gap && segs.length > 2)
	if (closed && gap) segs.push({ c: "L", a: [], x: sub.x0, y: sub.y0 })
	const n = segs.length, radius = closed ? 2.4 : 1.2
	const from = i => i === 0 ? { x: sub.x0, y: sub.y0 } : segs[i - 1]
	// The curve at the end of segment i, if that is a corner between two lines.
	const corner = i => {
		if (!closed && i === n - 1) return null
		const a = segs[i], j = (i + 1) % n, b = segs[j]
		if (a.c !== "L" || b.c !== "L") return null
		const p = from(i), la = Math.hypot(a.x - p.x, a.y - p.y), lb = Math.hypot(b.x - a.x, b.y - a.y)
		if (la < 0.5 || lb < 0.5) return null
		const ux = (a.x - p.x) / la, uy = (a.y - p.y) / la, vx = (b.x - a.x) / lb, vy = (b.y - a.y) / lb
		if (ux * vx + uy * vy > 0.93 || ux * vx + uy * vy < -0.93) return null    // straight on, or straight back
		const r = Math.min(radius, 0.45 * la, 0.45 * lb)
		return { inX: a.x - ux * r, inY: a.y - uy * r, x: a.x, y: a.y, outX: a.x + vx * r, outY: a.y + vy * r }
	}
	const first = closed && n > 1 ? corner(n - 1) : null
	let s = "M" + (first ? f(first.outX) + " " + f(first.outY) : f(sub.x0) + " " + f(sub.y0))
	for (let i = 0; i < n; i++) {
		const g = segs[i], c = corner(i)
		if (g.c === "L") {
			if (c) s += "L" + f(c.inX) + " " + f(c.inY) + "Q" + f(c.x) + " " + f(c.y) + " " + f(c.outX) + " " + f(c.outY)
			else s += "L" + f(g.x) + " " + f(g.y)
		} else s += g.c + g.a.map(f).join(" ")
	}
	return s + (closed ? "Z" : "")
}

function path(d) {
	if (!d) return ""
	if (done[d] === undefined) {
		const p = parse(d)
		done[d] = p ? p.map(write).join("") : d
	}
	return done[d]
}
