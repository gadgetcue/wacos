const test = require("node:test"), assert = require("assert")
const load = require("./load"), T = load("Tags"), plain = load.plain

test("a tag is the whole word, so #work is not found in #workout", () => {
	assert.deepStrictEqual(plain(T.of("Gym #Workout, then #home")), ["#workout", "#home"])
	assert.strictEqual(T.of("#workout").includes("#work"), false)
})
