const test = require("node:test"), assert = require("assert")
const Calc = require("./load")("Calc")

const value = s => Calc.evaluate(s, true)

test("a result with an exponent can be used in the next sum", () => {
	assert.strictEqual(value("1e+21+1"), 1e21 + 1)
	assert.strictEqual(value("2e+5"), 200000)
})
test("the constant typed with its key is not an exponent", () => {
	assert.ok(Math.abs(value("2ℯ+5") - (2 * Math.E + 5)) < 1e-12)
	assert.ok(Math.abs(value("ℯ^2") - Math.E ** 2) < 1e-12)
})
test("± changes the sign of the number being typed", () => {
	assert.strictEqual(Calc.negate(""), "−")
	assert.strictEqual(Calc.negate("−"), "")
	assert.strictEqual(value(Calc.negate("") + "5"), -5)
	assert.strictEqual(Calc.negate("5"), "−5")
	assert.strictEqual(Calc.negate("−5"), "5")
	assert.strictEqual(Calc.negate("8+2"), "8+−2")
	assert.strictEqual(Calc.negate("8+−2"), "8+2")
	assert.strictEqual(value(Calc.negate("8−2")), 10)
	assert.strictEqual(value(Calc.negate("(1+2)")), -3)
})
test("percent after plus is a share of what is before it", () => assert.strictEqual(value("200+10%"), 220))
