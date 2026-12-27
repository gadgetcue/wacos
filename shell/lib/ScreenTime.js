// Screen Time's record: { "2026-12-26": { hours: [seconds in each of the 24 hours], apps: { id: { name, s } } } }
.pragma library

function key(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") }
// A copy of the record with some seconds added to an app; days older than four weeks are dropped.
function add(days, now, id, name, secs) {
	var out = Object.assign({}, days), k = key(now)
	var day = out[k] || { hours: Array(24).fill(0), apps: {} }
	day = { hours: day.hours.slice(), apps: Object.assign({}, day.apps) }
	day.hours[now.getHours()] += secs
	day.apps[id] = { name: name, s: (day.apps[id] ? day.apps[id].s : 0) + secs }
	out[k] = day
	var oldest = key(new Date(now.getTime() - 28 * 86400000))
	for (var d in out) if (d < oldest) delete out[d]
	return out
}
function seconds(days, k, id) { return days[k] && days[k].apps[id] ? days[k].apps[id].s : 0 }
function total(day) { return day ? day.hours.reduce(function (a, b) { return a + b }, 0) : 0 }
function apps(day) {
	if (!day) return []
	return Object.keys(day.apps).map(function (id) { return { id: id, name: day.apps[id].name, s: day.apps[id].s } }).sort(function (a, b) { return b.s - a.s })
}
function text(s) {
	var m = Math.round(s / 60)
	if (m < 1) return s > 0 ? "Under a minute" : "0 min"
	return m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
}
