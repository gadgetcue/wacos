// Everyday things Siri does on the computer itself, without any model or network. handle() takes what was said
// and returns { say, act, arg } or null when it is not one of these (the chosen service or model answers then).
.pragma library

var NUMBERS = { a: 1, an: 1, one: 1, two: 2, three: 3, four: 4, five: 5, six: 6, seven: 7, eight: 8, nine: 9, ten: 10,
	eleven: 11, twelve: 12, fifteen: 15, twenty: 20, thirty: 30, forty: 40, fifty: 50, sixty: 60, ninety: 90, half: 0.5 }

function num(s) { s = String(s).trim().toLowerCase(); return NUMBERS[s] !== undefined ? NUMBERS[s] : Number(s) }

var UNITS = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
var TENS = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
// Numbers as speech recognition writes them, in figures: "twenty five" is 25, not 5.
function digits(s) {
	return String(s).replace(/\b(?:a |one )?hundred\b/gi, "100")
		.replace(new RegExp("\\b(" + TENS.join("|") + ")(?:[\\s-]+(" + UNITS.slice(1, 10).join("|") + "))?\\b", "gi"), (m, t, u) => 20 + 10 * TENS.indexOf(t.toLowerCase()) + (u ? UNITS.indexOf(u.toLowerCase()) : 0))
		.replace(new RegExp("\\b(" + UNITS.join("|") + ")\\b", "gi"), m => UNITS.indexOf(m.toLowerCase()))
}

function duration(text) {
	// "one and a half hours" and "an hour and a half".
	text = digits(text).replace(/\b(\d+|a|an) and a half[\s-]*(hours?|hrs?|minutes?|mins?)\b/gi, (m, n, u) => (num(n) + 0.5) + " " + u)
		.replace(/\b(hour|minute) and a half\b/gi, "$1 and half a $1")
	const re = /(\d+(?:\.\d+)?|a|an|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|thirty|forty|fifty|sixty|ninety|half)[\s-]*(?:an? )?(hours?|hrs?|minutes?|mins?|seconds?|secs?)/gi
	let m, total = 0
	while ((m = re.exec(text)) !== null) {
		const u = m[2][0].toLowerCase()
		total += num(m[1]) * (u === "h" ? 3600 : u === "m" ? 60 : 1)
	}
	return Math.round(total)
}

function words(secs) {
	const h = Math.floor(secs / 3600), m = Math.floor(secs % 3600 / 60), s = secs % 60, out = []
	if (h) out.push(h + (h === 1 ? " hour" : " hours"))
	if (m) out.push(m + (m === 1 ? " minute" : " minutes"))
	if (s) out.push(s + (s === 1 ? " second" : " seconds"))
	return out.join(" and ")
}

function said(say, act, arg) { return { say: say, act: act || "", arg: arg } }

function level(t, up, down) {
	t = digits(t)
	const step = t.match(/\bby (\d{1,3})\b/)
	if (step && (up.test(t) || down.test(t))) return { by: (up.test(t) ? 1 : -1) * Math.min(100, Number(step[1])) / 100 }
	const m = t.match(/(?:to|at) (\d{1,3})\s*(?:%|percent)?/) || t.match(/(\d{1,3})\s*(?:%|percent)/)
	if (m) return { set: Math.min(100, Number(m[1])) / 100 }
	if (/\b(max|maximum|full)\b/.test(t)) return { set: 1 }
	if (up.test(t)) return { by: 0.1 }
	if (down.test(t)) return { by: -0.1 }
	return null
}

function onOff(t) { return /\b(off|disable|stop)\b/.test(t) ? false : /\b(on|enable|start)\b/.test(t) ? true : null }

// "calc" is the Island's own calculator: expression -> answer or "".
function handle(text, calc) {
	const raw = String(text).trim()
	const t = raw.toLowerCase().replace(/[.?!]+$/, "").replace(/^(hey |ok |okay )?siri[, ]*/, "").replace(/^(please |can you |could you )/, "")
	let m
	// What is written down keeps the capitals it was said or typed with: the same span of the original.
	const kept = part => { const at = raw.toLowerCase().lastIndexOf(part); return at < 0 ? part : raw.substr(at, part.length) }

	if (/\b(timer|countdown)\b/.test(t)) {
		if (/\b(cancel|stop|clear|delete)\b/.test(t)) return said("Timer cancelled.", "timer-stop")
		if (/\b(pause|resume)\b/.test(t)) return said("Done.", "timer-pause")
		const secs = duration(t)
		if (secs > 0) return said("Timer set for " + words(secs) + ".", "timer", secs)
		return said("For how long? Try: set a timer for ten minutes.")
	}
	if ((m = t.match(/^remind me (?:to |about )?(.+)/))) return said("Added to Reminders: " + kept(m[1]) + ".", "reminder", kept(m[1]))
	if ((m = t.match(/^(?:add )?(?:a )?(?:new )?reminder (?:to |about |for )?(.+)/))) return said("Added to Reminders: " + kept(m[1]) + ".", "reminder", kept(m[1]))
	if ((m = t.match(/^(?:make a note|take a note|note down|note)(?: that| to)? (.+)/))) return said("Saved in Quick Note.", "note", kept(m[1]))

	if (/\bvolume\b|\blouder\b|\bquieter\b|\bmute\b|\bunmute\b/.test(t)) {
		if (/\bunmute\b/.test(t)) return said("Sound on.", "mute", false)
		if (/\bmute\b/.test(t)) return said("Muted.", "mute", true)
		const v = level(t, /\b(up|raise|increase|louder)\b/, /\b(down|lower|decrease|quieter)\b/)
		if (v) return said(v.set !== undefined ? "Volume " + Math.round(v.set * 100) + "%." : v.by > 0 ? "Turned it up." : "Turned it down.", "volume", v)
	}
	if (/\bbrightness\b|\bbrighter\b|\bdimmer\b|\bdim (the )?screen\b/.test(t)) {
		const v = level(t, /\b(up|raise|increase|brighter)\b/, /\b(down|lower|decrease|dim|dimmer)\b/)
		if (v) return said(v.set !== undefined ? "Brightness " + Math.round(v.set * 100) + "%." : v.by > 0 ? "Brighter." : "Dimmer.", "brightness", v)
	}
	if (/\b(dark|light) (mode|appearance|theme)\b/.test(t)) {
		let dark = /\bdark\b/.test(t)
		if (onOff(t) === false) dark = !dark
		return said(dark ? "Dark appearance on." : "Light appearance on.", "dark", dark)
	}
	if (/\b(do not disturb|don't disturb|focus mode|silence notifications)\b/.test(t)) {
		const on = onOff(t) !== false
		return said(on ? "Do Not Disturb is on." : "Do Not Disturb is off.", "dnd", on)
	}
	if (/\b(night (light|shift))\b/.test(t)) { const on = onOff(t) !== false; return said(on ? "Night Light on." : "Night Light off.", "night", on) }
	if (/\b(screenshot|screen ?grab|capture (the )?screen)\b/.test(t)) return said("Taking a screenshot.", "screenshot")
	if (/^lock( (the|my) (screen|computer|pc))?$/.test(t)) return said("Locking.", "lock")
	if (/^(play|resume)( (the )?music)?$/.test(t)) return said("Playing.", "media", "play")
	if (/^(pause|stop)( (the )?music| playing)?$/.test(t)) return said("Paused.", "media", "pause")
	if (/^(next|skip)( (the )?(song|track))?$/.test(t)) return said("Next.", "media", "next")
	if (/^(previous|go back( a)?)( (the )?(song|track))?$/.test(t)) return said("Previous.", "media", "previous")

	if (/^(what('s| is) the time|what time is it|time)( now)?$/.test(t)) return said("It's " + new Date().toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit" }) + ".")
	if (/^(what('s| is) (today's |the )?date|what day is (it|today)|date)( today)?$/.test(t)) return said("Today is " + new Date().toLocaleDateString(undefined, { weekday: "long", day: "numeric", month: "long", year: "numeric" }) + ".")
	if (/\bweather\b|\btemperature outside\b|\bwill it rain\b/.test(t) && !/\bin [a-z]/.test(t)) return said("", "weather")

	if ((m = t.match(/^(?:open|launch|start|run) (?:the )?(.+?)(?: app)?$/))) return said("", "open", m[1])
	if ((m = t.match(/^(?:search (?:the )?(?:web|internet) for|google|search for|look up) (.+)/))) return said("Searching the web.", "web", m[1])

	const sum = t.replace(/^(what('s| is)|calculate|how much is)\s+/, "").replace(/\bplus\b/g, "+").replace(/\bminus\b/g, "-").replace(/\b(times|multiplied by|x)\b/g, "*").replace(/\b(divided by|over)\b/g, "/").replace(/(\d+(?:\.\d+)?)\s*(?:%|percent) of\s*/g, "$1/100*")
	if (/\d/.test(sum) && calc) { const r = calc(sum); if (r !== "") return said(r + ".", "copyable", r) }
	return null
}
