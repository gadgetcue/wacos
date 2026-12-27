.pragma library
// The battery's level and the time the screen was in use, for the charts on the Battery page.
// A sample: [seconds since 1970, percent, charging 0/1, seconds the screen was in use since the sample before].
const keep = 10 * 86400

function add(list, t, pct, charging, used) {
	const out = list.filter(s => s[0] > t - keep && s[0] <= t)
	out.push([t, pct, charging ? 1 : 0, used])
	return out
}

// The log with older readings (the system's own, [t, percent, charging]) filled in before it starts.
function merge(log, older) {
	const first = log.length ? log[0][0] : Infinity
	return older.filter(s => s[0] < first).map(s => [s[0], s[1], s[2] ? 1 : 0, 0]).concat(log)
}

// The last level of each of `count` equal slots from `start`; v = -1 where nothing was read.
function levels(list, start, span, count) {
	const out = []
	for (let i = 0; i < count; i++) out.push({ v: -1, on: false })
	for (const s of list) {
		const k = Math.floor((s[0] - start) * count / span)
		if (k >= 0 && k < count) out[k] = { v: s[1], on: !!s[2] }
	}
	return out
}

// Seconds of use in each slot between the given times (ascending, one more than there are slots).
function usage(list, edges) {
	const out = new Array(edges.length - 1).fill(0)
	for (const s of list)
		for (let i = 0; i < out.length; i++)
			if (s[0] > edges[i] && s[0] <= edges[i + 1]) { out[i] += s[3]; break }
	return out
}

// The level the latest charge reached and when it was last seen charging, or null.
function lastCharge(list) {
	for (let i = list.length - 1; i >= 0; i--)
		if (list[i][2] || (i + 1 < list.length && list[i + 1][2])) return { pct: list[i][1], t: list[i][0] }
	return null
}
