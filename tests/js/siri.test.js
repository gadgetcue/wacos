const test = require("node:test"), assert = require("assert")
const S = require("./load")("SiriLocal")

test("halves are added to the whole number", () => {
	assert.strictEqual(S.handle("set a timer for one and a half hours").arg, 5400)
	assert.strictEqual(S.handle("set a timer for two and a half minutes").arg, 150)
	assert.strictEqual(S.handle("set a timer for an hour and a half").arg, 5400)
	assert.strictEqual(S.handle("set a timer for half an hour").arg, 1800)
	assert.strictEqual(S.handle("set a timer for 1 hour 30 minutes").arg, 5400)
})
test("reminders and notes keep their capitals", () => {
	assert.strictEqual(S.handle("Remind me to call Mum in New Delhi.").arg, "call Mum in New Delhi")
	assert.strictEqual(S.handle("Siri, take a note Buy HDMI cable").arg, "Buy HDMI cable")
})
test("spoken numbers of two words are read whole", () => {
	assert.strictEqual(S.handle("set a timer for twenty five minutes").arg, 1500)
	assert.strictEqual(S.handle("set a timer for thirteen minutes").arg, 780)
	assert.strictEqual(S.handle("set the volume to forty five percent").arg.set, 0.45)
})
test("turning something by an amount steps it instead of setting it", () => {
	assert.strictEqual(S.handle("turn the volume down by 20 percent").arg.by, -0.2)
	assert.strictEqual(S.handle("increase brightness by 10").arg.by, 0.1)
})
