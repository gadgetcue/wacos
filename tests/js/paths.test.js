const test = require("node:test"), assert = require("assert")
const P = require("./load")("Paths")

test("a recent file with & or ' in its name keeps it", () => {
	assert.strictEqual(P.fromXbel("file:///home/me/Tom%20&amp;%20Jerry&apos;s.pdf"), "/home/me/Tom & Jerry's.pdf")
})

test("the address field opens addresses and searches for everything else", () => {
	for (const [typed, opened] of [["example.com", "https://example.com"], ["https://a.example/x y", "https://a.example/x y"], ["file:///home/me/My Page.html", "file:///home/me/My Page.html"],
		["localhost:8000/x", "http://localhost:8000/x"], ["192.168.1.1", "http://192.168.1.1"], ["example.com:8080", "https://example.com:8080"], ["about:blank", "about:blank"]])
		assert.strictEqual(P.webAddress(typed), opened, typed)
	for (const words of ["error: cannot find module", "python: sort a list", "3.14", "what is 1.5", "weather"]) assert.strictEqual(P.webAddress(words), "", words)
})
