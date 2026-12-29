const test = require("node:test"), assert = require("assert")
const F = require("./load")("Formula")

const grid = cells => (r, c) => cells[r + "," + c] === undefined ? "" : cells[r + "," + c]
const run = (src, cells = {}) => F.evaluate(src, grid(cells))

test("a huge range is refused, not walked", () => {
	const started = Date.now()
	assert.strictEqual(run("=SUM(A1:B3000000)"), "#REF!")
	assert.ok(Date.now() - started < 200)
})
test("rounding goes away from zero for negative numbers too", () => {
	assert.strictEqual(run("=ROUND(-2.5,0)"), -3)
	assert.strictEqual(run("=ROUND(1.005,2)"), 1.01)
	assert.strictEqual(run("=ROUNDUP(-1.2,0)"), -2)
	assert.strictEqual(run("=ROUNDDOWN(-1.7,0)"), -1)
	assert.strictEqual(run("=ROUNDUP(0.1+0.2,1)"), 0.3)
	assert.strictEqual(run("=ROUND(1234,-2)"), 1200)
})
test("an error in a cell reaches the totals that use it", () => {
	const cells = { "0,0": 1, "1,0": "#DIV/0!" }
	assert.strictEqual(run("=SUM(A1:A2)", cells), "#DIV/0!")
	assert.strictEqual(run("=A2+1", cells), "#DIV/0!")
	assert.strictEqual(run("=COUNT(A1:A2)", cells), 1)
})
test("TODAY is the day on this computer's clock", () => {
	const d = new Date(), p = n => String(n).padStart(2, "0")
	assert.strictEqual(run("=TODAY()"), d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()))
})
