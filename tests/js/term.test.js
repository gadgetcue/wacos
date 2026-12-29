const test = require("node:test"), assert = require("assert")
const load = require("./load"), T = load("Term")
const rows = t => Array.from({ length: t.rows }, (_, i) => t.screen[i].t.join("").trimEnd())

test("making the terminal shorter drops empty lines below the cursor before anything scrolls away", () => {
	const t = T.create(20, 10)
	t.write("$ ls\r\na b c\r\n$ ")
	t.resize(20, 5)
	assert.deepStrictEqual(rows(t), ["$ ls", "a b c", "$", "", ""])
	assert.strictEqual(t.y, 2)
	assert.strictEqual(t.back.length, 0)
})

test("when the text does not fit, the oldest lines go to the scrollback and the cursor stays on its line", () => {
	const t = T.create(20, 4)
	t.write("1\r\n2\r\n3\r\n4")
	t.resize(20, 2)
	assert.deepStrictEqual(rows(t), ["3", "4"])
	assert.strictEqual(t.y, 1)
	assert.strictEqual(t.back.length, 2)
})

test("private control codes are not taken for colours or cursor moves", () => {
	const t = T.create(20, 4)
	t.write("ab\x1b[>4;2m\x1b[<u\x1b[>1u\x1b[?u")          // vim and others send these when they start
	assert.strictEqual(t.pen.ul, false)
	assert.strictEqual(t.pen.dim, false)
	assert.strictEqual(t.x, 2)
	t.write("\x1b[4m")
	assert.strictEqual(t.pen.ul, true)
})
