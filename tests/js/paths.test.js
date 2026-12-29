const test = require("node:test"), assert = require("assert")
const P = require("./load")("Paths")

test("a recent file with & or ' in its name keeps it", () => {
	assert.strictEqual(P.fromXbel("file:///home/me/Tom%20&amp;%20Jerry&apos;s.pdf"), "/home/me/Tom & Jerry's.pdf")
})
