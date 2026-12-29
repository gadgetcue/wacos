const test = require("node:test"), assert = require("assert")
const load = require("./load"), D = load("Dates"), plain = load.plain

const weekly = { id: 1, text: "Standup", day: "2026-12-07", endDay: "2026-12-07", start: "09:00", repeat: 2 }

test("the first day of a repeating event can be deleted on its own", () => {
	const e = Object.assign({}, weekly, { skip: ["2026-12-07"] })
	assert.strictEqual(D.occurs(e, "2026-12-07"), false)
	assert.strictEqual(D.occurs(e, "2026-12-14"), true)
})
test("deleting a later day of a several-day repeat removes that occurrence", () => {
	const e = Object.assign({}, weekly, { endDay: "2026-12-09" })
	const s = D.startOf(e, "2026-12-15")
	assert.strictEqual(s, "2026-12-14")
	const gone = Object.assign({}, e, { skip: [s] })
	for (const k of ["2026-12-14", "2026-12-15", "2026-12-16"]) assert.strictEqual(D.occurs(gone, k), false)
	assert.strictEqual(D.occurs(gone, "2026-12-21"), true)
})
test("a monthly reminder on the 31st returns to the 31st", () => {
	assert.strictEqual(D.nextDue("2027-01-31", "", 3, "2027-01-31"), "2027-02-28")
	assert.strictEqual(D.nextDue("2027-02-28", "2027-01-31", 3, "2027-02-28"), "2027-03-31")
})
test("a due day that was moved counts from where it is now", () => {
	assert.strictEqual(D.nextDue("2027-03-10", "2027-01-31", 3, "2027-03-10"), "2027-04-10")
})
test("deleted days survive export and import", () => {
	const e = Object.assign({}, weekly, { skip: ["2026-12-14"] })
	const back = plain(D.fromIcs(D.toIcs([e])))
	assert.deepStrictEqual(back[0].skip, ["2026-12-14"])
})
test("only days that exist are accepted", () => {
	assert.strictEqual(D.valid("2028-02-29"), true)
	for (const k of ["2027-02-29", "2026-13-01", "31/12/2026", ""]) assert.strictEqual(D.valid(k), false)
})
test("ticking a repeating reminder keeps it, moved to its next day, with a finished copy", () => {
	const l = plain(D.tick([{ id: 1, text: "Water", due: "2026-12-29", repeat: 1, done: false }], 1, "2026-12-29", 5))
	assert.deepStrictEqual(l.map(r => [r.done, r.due, r.repeat]), [[false, "2026-12-30", 1], [true, "2026-12-29", 0]])
	assert.strictEqual(plain(D.tick([{ id: 2, done: false }], 2, "2026-12-29", 5))[0].doneAt, 5)
	assert.strictEqual(plain(D.tick([{ id: 2, done: true }], 2, "2026-12-29", 5))[0].done, false)
})
test("the Island calendar shows repeating, skipped and running events on their next day", () => {
	const ics = ["BEGIN:VCALENDAR", "BEGIN:VEVENT", "SUMMARY:Team stand", " up", "DTSTART:20261207T090000", "RRULE:FREQ=WEEKLY", "EXDATE:20261228T090000", "END:VEVENT",
		"BEGIN:VEVENT", "SUMMARY:Trip", "DTSTART;VALUE=DATE:20261227", "DTEND;VALUE=DATE:20261231", "END:VEVENT",
		"BEGIN:VEVENT", "SUMMARY:Old", "DTSTART;VALUE=DATE:20261201", "END:VEVENT", "END:VCALENDAR"].join("\r\n")
	assert.deepStrictEqual(plain(D.upcoming(D.fromIcs(ics), "2026-12-28", 3)),
		[{ day: "2026-12-28", start: "", text: "Trip" }, { day: "2027-01-04", start: "09:00", text: "Team standup" }])
})
