const test = require("node:test"), assert = require("assert")
const load = require("./load"), W = load("Widgets"), plain = load.plain

test("the Favourites widget shows what the Web app saved", () => {
	const saved = { favs: [{ t: "A", u: "https://a.example/" }], marks: [{ t: "B", u: "https://b.example/" }, { t: "A again", u: "https://a.example/" }] }
	assert.deepStrictEqual(plain(W.webBookmarks(saved)).map(b => b.t), ["A", "B"])
	assert.strictEqual(W.webBookmarks({}).length, 8)          // the Favourites a new Web app starts with
	assert.strictEqual(W.webBookmarks({ favs: [] }).length, 0)
})

test("a saved place or film keeps its commas, a contact is split into its parts", () => {
	assert.strictEqual(W.newRow("maps", "12 Main St, Springfield"), "12 Main St, Springfield")
	assert.strictEqual(W.newRow("tv", " The Good, the Bad and the Ugly "), "The Good, the Bad and the Ugly")
	assert.strictEqual(W.newRow("contacts", "Sam, 555 1234, sam@example.com"), "Sam|555 1234|sam@example.com")
	assert.strictEqual(W.newRow("home", "Lights, hub.local"), "Lights|http://hub.local")
	assert.strictEqual(W.newRow("maps", "  "), "")
})

test("days are counted by the calendar, and a bare date is that day in any time zone", () => {
	const zone = process.env.TZ
	process.env.TZ = "America/New_York"
	try {
		const D = load("Widgets")
		assert.strictEqual(D.daysBetween(new Date(2026, 9, 30), new Date(2026, 10, 3)), 4)     // the clocks go back
		assert.strictEqual(D.daysBetween(new Date(2026, 2, 6), new Date(2026, 2, 10)), 4)      // and forward
		assert.strictEqual(D.localDay("2026-12-29").getDay(), 2)
	} finally { if (zone === undefined) delete process.env.TZ; else process.env.TZ = zone }
})

test("the 12-hour clock counts to 12, not 23", () => {
	assert.strictEqual(W.clock(new Date(2026, 0, 1, 14, 5), false), "2:05")
	assert.strictEqual(W.clock(new Date(2026, 0, 1, 0, 5), false), "12:05")
	assert.strictEqual(W.clock(new Date(2026, 0, 1, 14, 5), true), "14:05")
})
