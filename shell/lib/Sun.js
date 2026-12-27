// "Time of day" wallpapers: sunrise, solar noon and sunset (NOAA's formulas) for a typed city or the time zone, and
// which of a set's four pictures (dawn, midday, late afternoon, night) belongs to a moment. Nothing goes online.
.pragma library

var cities = [
	["New Delhi", 28.61, 77.21], ["Delhi", 28.61, 77.21], ["Mumbai", 19.08, 72.88], ["Bengaluru", 12.97, 77.59], ["Bangalore", 12.97, 77.59],
	["Kolkata", 22.57, 88.36], ["Chennai", 13.08, 80.27], ["Hyderabad", 17.39, 78.49], ["Pune", 18.52, 73.86], ["Ahmedabad", 23.02, 72.57],
	["Jaipur", 26.91, 75.79], ["Lucknow", 26.85, 80.95], ["Chandigarh", 30.73, 76.78], ["Patna", 25.59, 85.14], ["Bhopal", 23.26, 77.41],
	["Indore", 22.72, 75.86], ["Nagpur", 21.15, 79.09], ["Surat", 21.17, 72.83], ["Kochi", 9.93, 76.27], ["Guwahati", 26.14, 91.74],
	["Kathmandu", 27.72, 85.32], ["Dhaka", 23.81, 90.41], ["Karachi", 24.86, 67.01], ["Lahore", 31.55, 74.34], ["Colombo", 6.93, 79.85],
	["Dubai", 25.20, 55.27], ["Riyadh", 24.71, 46.68], ["Tehran", 35.69, 51.39], ["Istanbul", 41.01, 28.98], ["Moscow", 55.76, 37.62],
	["London", 51.51, -0.13], ["Paris", 48.86, 2.35], ["Berlin", 52.52, 13.40], ["Madrid", 40.42, -3.70], ["Rome", 41.90, 12.50],
	["Amsterdam", 52.37, 4.90], ["Stockholm", 59.33, 18.07], ["Cairo", 30.04, 31.24], ["Lagos", 6.52, 3.38], ["Nairobi", -1.29, 36.82],
	["Johannesburg", -26.20, 28.05], ["Singapore", 1.35, 103.82], ["Bangkok", 13.76, 100.50], ["Jakarta", -6.21, 106.85], ["Hong Kong", 22.32, 114.17],
	["Beijing", 39.90, 116.41], ["Shanghai", 31.23, 121.47], ["Tokyo", 35.68, 139.69], ["Seoul", 37.57, 126.98], ["Sydney", -33.87, 151.21],
	["Melbourne", -37.81, 144.96], ["Auckland", -36.85, 174.76], ["New York", 40.71, -74.01], ["Toronto", 43.65, -79.38], ["Chicago", 41.88, -87.63],
	["Denver", 39.74, -104.99], ["Los Angeles", 34.05, -118.24], ["San Francisco", 37.77, -122.42], ["Seattle", 47.61, -122.33], ["Vancouver", 49.28, -123.12],
	["Mexico City", 19.43, -99.13], ["Sao Paulo", -23.55, -46.63], ["Buenos Aires", -34.60, -58.38], ["Honolulu", 21.31, -157.86], ["Anchorage", 61.22, -149.90]
]

// The city whose name is, or starts with, the typed text; null when none does.
function find(typed) {
	typed = String(typed || "").trim().toLowerCase()
	if (typed.length === 0) return null
	var hit = null
	for (var i = 0; i < cities.length && !hit; i++) if (cities[i][0].toLowerCase() === typed) hit = cities[i]
	for (var j = 0; j < cities.length && !hit && typed.length >= 3; j++) if (cities[j][0].toLowerCase().indexOf(typed) === 0) hit = cities[j]
	return hit ? { name: hit[0], lat: hit[1], lon: hit[2] } : null
}

// The typed city, else the middle of the computer's time zone at a temperate latitude.
function place(typed) {
	return find(typed) || { name: "your time zone", lat: 35, lon: -new Date().getTimezoneOffset() / 4 }
}

function dayOfYear(d) { return Math.floor((Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()) - Date.UTC(d.getUTCFullYear(), 0, 0)) / 86400000) }

// Sunrise, noon and sunset (as Dates) of the solar day whose noon falls on this UTC date.
function times(date, at) {
	var g = 2 * Math.PI / 365 * (dayOfYear(date) - 0.5)
	var eq = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g))
	var dec = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g)
	var lat = at.lat * Math.PI / 180
	var cos = Math.cos(90.833 * Math.PI / 180) / (Math.cos(lat) * Math.cos(dec)) - Math.tan(lat) * Math.tan(dec)
	var ha = Math.acos(Math.max(-1, Math.min(1, cos))) * 180 / Math.PI
	var mid = 720 - 4 * at.lon - eq
	var day = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
	return { rise: new Date(day + (mid - 4 * ha) * 60000), noon: new Date(day + mid * 60000), set: new Date(day + (mid + 4 * ha) * 60000) }
}

// Which picture shows at a moment: 0 dawn, 1 midday, 2 late afternoon, 3 night. A picture takes over halfway to its mark.
function part(when, at) {
	var marks = []
	for (var d = -2; d <= 2; d++) {
		var t = times(new Date(when.getTime() + d * 86400000), at)
		var late = t.set.getTime() - 90 * 60000
		if (late <= t.noon.getTime()) late = t.noon.getTime() + 60000
		var night = t.set.getTime() + 60 * 60000
		if (night <= late) night = late + 60000
		marks.push([t.rise.getTime(), 0], [t.noon.getTime(), 1], [late, 2], [night, 3])
	}
	marks.sort(function (a, b) { return a[0] - b[0] })
	var i = 0, now = when.getTime()
	while (i < marks.length - 2 && marks[i + 1][0] <= now) i++
	var span = marks[i + 1][0] - marks[i][0]
	var mix = span <= 0 ? 0 : (now - marks[i][0]) / span
	return mix < 0.5 ? marks[i][1] : marks[i + 1][1]
}

function clock(d) { return ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) }
