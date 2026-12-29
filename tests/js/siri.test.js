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
