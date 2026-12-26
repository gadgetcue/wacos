// Timed lyrics in the LRC format: "[mm:ss.xx] words". Returns [{ t: seconds, text }] in time order.
.pragma library

function parse(lrc) {
	var out = []
	var lines = String(lrc).split("\n")
	for (var i = 0; i < lines.length; i++) {
		var line = lines[i], stamps = [], m
		var re = /^\[(\d+):(\d+(?:\.\d+)?)\]/
		while ((m = re.exec(line)) !== null) {
			stamps.push(parseInt(m[1], 10) * 60 + parseFloat(m[2]))
			line = line.slice(m[0].length)
		}
		var text = line.trim()
		for (var s = 0; s < stamps.length; s++) out.push({ t: stamps[s], text: text })
	}
	out.sort(function (a, b) { return a.t - b.t })
	return out
}
