.pragma library
// Dates for Calendar and Reminders. Days are "yyyy-MM-dd" strings and times "HH:mm", so they sort as text.

const repeats = ["Never", "Every Day", "Every Week", "Every Month", "Every Year"]
const pad = n => (n < 10 ? "0" : "") + n
function key(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
// Noon, so that adding days is not upset by clock changes.
function date(k) { const p = String(k).split("-"); return new Date(+p[0], +p[1] - 1, +p[2], 12) }
// Whether k is a day that exists, written the way days are kept.
function valid(k) { return /^\d{4}-\d\d-\d\d$/.test(k) && key(date(k)) === k }
function addDays(k, n) { const d = date(k); d.setDate(d.getDate() + n); return key(d) }
function between(a, b) { return Math.round((date(b) - date(a)) / 86400000) }
// The same day of a later month; the 31st becomes the last day of a shorter one.
function addMonths(k, n) {
	const d = date(k), day = d.getDate()
	d.setDate(1); d.setMonth(d.getMonth() + n)
	d.setDate(Math.min(day, new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()))
	return key(d)
}
// The day a repeating thing that started on `from` comes round after `after`.
function next(from, repeat, after) {
	if (!repeat) return ""
	for (let i = 1; i < 20000; i++) {
		const k = repeat === 1 ? addDays(from, i) : repeat === 2 ? addDays(from, i * 7) : addMonths(from, repeat === 3 ? i : i * 12)
		if (k > after) return k
	}
	return ""
}
// A repeating reminder's next day after `after`. It counts from `anchor`, the first day of the series, so
// that "the 31st" comes back after a shorter month; a due day that was since moved off the series counts from itself.
function nextDue(due, anchor, repeat, after) {
	let from = due
	if (anchor && anchor < due && next(anchor, repeat, addDays(due, -1)) === due) from = anchor
	return next(from, repeat, due > after ? due : after)
}
// The day the occurrence that covers k began (k itself when there is none).
function startOf(e, k) {
	const length = e.endDay && e.endDay > e.day ? between(e.day, e.endDay) : 0
	for (let back = 0; back <= length; back++) {
		const s = addDays(k, -back)
		if (begins(e, s)) return s
	}
	return k
}
// Whether an occurrence of the event starts on the day s.
function begins(e, s) {
	if ((e.skip || []).indexOf(s) >= 0) return false
	if (s === e.day) return true
	if (!e.repeat || s < e.day) return false
	if (e.repeat === 1) return true
	if (e.repeat === 2) return between(e.day, s) % 7 === 0
	const a = date(e.day), b = date(s), months = (b.getFullYear() - a.getFullYear()) * 12 + b.getMonth() - a.getMonth()
	return (e.repeat === 3 || months % 12 === 0) && addMonths(e.day, months) === s
}
// Whether an event starting on e.day (lasting to e.endDay) is on the day k.
function occurs(e, k) {
	const length = e.endDay && e.endDay > e.day ? between(e.day, e.endDay) : 0
	for (let back = 0; back <= length; back++) if (begins(e, addDays(k, -back))) return true
	return false
}
function time(h, m, half) {
	h = +h; m = +(m || 0)
	if (half) { if (h < 1 || h > 12) return ""; h = h % 12 + (half.toLowerCase() === "pm" ? 12 : 0) }
	return h < 24 && m < 60 ? pad(h) + ":" + pad(m) : ""
}
// "Call Sam tomorrow 5pm" → { text: "Call Sam", due: "…", time: "17:00" }
function parse(text, today) {
	let t = " " + text.trim(), due = "", at = ""
	const clock = t.match(/\s(?:at\s+)?(\d{1,2})(?::(\d\d))?\s*(am|pm)(?=\s|$)/i) || t.match(/\s(?:at\s+)?(\d{1,2}):(\d\d)(?=\s|$)/) || t.match(/\sat\s+(\d{1,2})()(?=\s|$)/i)
	if (clock) {
		at = time(clock[1], clock[2], clock[3])
		if (at) t = t.slice(0, clock.index) + t.slice(clock.index + clock[0].length)
	}
	const day = t.match(/\s(?:on\s+|next\s+)?(today|tonight|tomorrow|next week|this weekend|monday|tuesday|wednesday|thursday|friday|saturday|sunday)(?=\s*$)/i)
		|| t.match(/\s(next week)(?=\s*$)/i)
	if (day) {
		const w = day[1].toLowerCase(), now = date(today).getDay()
		const names = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
		if (w === "today") due = today
		else if (w === "tonight") { due = today; at = at || "20:00" }
		else if (w === "tomorrow") due = addDays(today, 1)
		else if (w === "next week" || /\snext week\s*$/i.test(t)) due = addDays(today, 7)
		else if (w === "this weekend") due = addDays(today, (6 - now + 7) % 7)
		else due = addDays(today, (names.indexOf(w) - now + 6) % 7 + 1)
		t = t.slice(0, day.index)
	}
	if (at && !due) due = today
	t = t.trim().replace(/\s+/g, " ")
	return { text: t || text.trim(), due: t ? due : "", time: t ? at : "" }
}
// A day in words, next to today.
function words(k, today) {
	const n = between(today, k)
	return n === 0 ? "Today" : n === 1 ? "Tomorrow" : n === -1 ? "Yesterday" : Qt.formatDate(date(k), date(k).getFullYear() === date(today).getFullYear() ? "ddd d MMM" : "d MMM yyyy")
}

// ---- .ics ----
function unfold(text) { return String(text).replace(/\r?\n[ \t]/g, "").split(/\r?\n/) }
function unescape(v) { return v.replace(/\\n/gi, "\n").replace(/\\([,;\\])/g, "$1") }
function escape(v) { return String(v || "").replace(/\\/g, "\\\\").replace(/\n/g, "\\n").replace(/([,;])/g, "\\$1") }
function stamp(v) {
	const m = String(v).match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z?))?/)
	if (!m) return null
	if (!m[4]) return { day: m[1] + "-" + m[2] + "-" + m[3], time: "" }
	const d = m[7] ? new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5])) : new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5])
	return { day: key(d), time: pad(d.getHours()) + ":" + pad(d.getMinutes()) }
}
function fromIcs(text) {
	const out = []
	let e = null, inner = 0
	for (const line of unfold(text)) {
		if (line === "BEGIN:VEVENT") { e = { text: "Event", day: "" }; inner = 0; continue }
		if (!e) continue
		if (line === "END:VEVENT") { if (e.day) out.push(e); e = null; continue }
		if (line.startsWith("BEGIN:")) inner++
		else if (line.startsWith("END:")) inner--
		if (inner) continue
		const at = line.indexOf(":"); if (at < 0) continue
		const name = line.slice(0, at).split(";")[0], v = line.slice(at + 1)
		if (name === "SUMMARY") e.text = unescape(v)
		else if (name === "LOCATION") e.loc = unescape(v)
		else if (name === "DESCRIPTION") e.notes = unescape(v)
		else if (name === "DTSTART") { const s = stamp(v); if (s) { e.day = s.day; e.start = s.time } }
		else if (name === "DTEND") {
			const s = stamp(v)
			if (s) { e.end = s.time; e.endDay = s.time ? s.day : addDays(s.day, -1) }   // an all-day end is the day after
		}
		else if (name === "EXDATE") { for (const x of v.split(",")) { const s = stamp(x); if (s) e.skip = (e.skip || []).concat([s.day]) } }
		else if (name === "RRULE") e.repeat = ["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].indexOf((v.match(/FREQ=(\w+)/) || [])[1]) + 1
	}
	return out
}
// The next n things from the day `from` on, each on its next day: [{ day, start, text }].
function upcoming(events, from, n) {
	const out = []
	for (const e of events) {
		for (let i = 0; i < (e.repeat ? 400 : 1); i++) {
			const k = e.repeat ? addDays(from, i) : e.day
			if (e.repeat ? begins(e, k) : (e.endDay && e.endDay > e.day ? e.endDay : e.day) >= from) {
				out.push({ day: k < from ? from : k, start: e.start || "", text: e.text })
				break
			}
		}
	}
	const when = o => o.day + " " + o.start
	return out.sort((a, b) => when(a) < when(b) ? -1 : when(a) > when(b) ? 1 : 0).slice(0, n)
}
function toIcs(events) {
	const out = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//WacOS//Calendar//EN"]
	const day = k => k.replace(/-/g, ""), t = v => "T" + v.replace(":", "") + "00"
	for (const e of events) {
		out.push("BEGIN:VEVENT", "UID:" + e.id + "@wacos", "DTSTAMP:" + day(e.day) + "T000000Z", "SUMMARY:" + escape(e.text))
		if (e.start) out.push("DTSTART:" + day(e.day) + t(e.start), "DTEND:" + day(e.endDay || e.day) + t(e.end || e.start))
		else out.push("DTSTART;VALUE=DATE:" + day(e.day), "DTEND;VALUE=DATE:" + day(addDays(e.endDay || e.day, 1)))
		if (e.repeat) out.push("RRULE:FREQ=" + ["DAILY", "WEEKLY", "MONTHLY", "YEARLY"][e.repeat - 1])
		// Days deleted from a repeating event.
		for (const k of e.repeat ? e.skip || [] : []) out.push(e.start ? "EXDATE:" + day(k) + t(e.start) : "EXDATE;VALUE=DATE:" + day(k))
		if (e.loc) out.push("LOCATION:" + escape(e.loc))
		if (e.notes) out.push("DESCRIPTION:" + escape(e.notes))
		out.push("END:VEVENT")
	}
	out.push("END:VCALENDAR")
	return out.join("\r\n") + "\r\n"
}

// The reminders after one is ticked or unticked, wherever that is done (Reminders, the widgets, the Island).
// Completing a repeating one leaves a finished copy and moves it to its next day.
function tick(items, id, today, now) {
	const i = items.findIndex(x => x.id === id)
	if (i < 0) return items
	const l = items.slice(), r = l[i]
	if (r.done) l[i] = Object.assign({}, r, { done: false })
	else if (r.repeat && r.due) {
		l.push(Object.assign({}, r, { id: now, done: true, doneAt: now, repeat: 0 }))
		const onSeries = r.anchor && r.anchor < r.due && next(r.anchor, r.repeat, addDays(r.due, -1)) === r.due
		l[i] = Object.assign({}, r, { due: nextDue(r.due, r.anchor, r.repeat, today), anchor: onSeries ? r.anchor : r.due })
	} else l[i] = Object.assign({}, r, { done: true, doneAt: now })
	return l
}
