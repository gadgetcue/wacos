const test = require("node:test"), assert = require("assert")
const load = require("./load"), W = load("Widgets"), plain = load.plain

test("the Favourites widget shows what the Web app saved", () => {
	const saved = { favs: [{ t: "A", u: "https://a.example/" }], marks: [{ t: "B", u: "https://b.example/" }, { t: "A again", u: "https://a.example/" }] }
	assert.deepStrictEqual(plain(W.webBookmarks(saved)).map(b => b.t), ["A", "B"])
	assert.strictEqual(W.webBookmarks({}).length, 8)          // the Favourites a new Web app starts with
	assert.strictEqual(W.webBookmarks({ favs: [] }).length, 0)
})
