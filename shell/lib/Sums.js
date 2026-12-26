// Works out a typed sum for Spotlight: + - * / ^ % and brackets, sqrt and pi. Text that is not a sum gives "".
.pragma library

function answer(text) {
	var s = text.toLowerCase().replace(/[×x]/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/,/g, "").replace(/=\s*$/, ""), at = 0
	if (!/\d|pi/.test(s) || !/[-+*\/^%(]/.test(s.replace(/^\s*-/, ""))) return ""
	function skip() { while (s[at] === " ") at++ }
	function take(c) { skip(); if (s.substr(at, c.length) === c) { at += c.length; return true } return false }
	function atom() {
		var v
		if (take("(")) { v = sum(); if (!take(")")) throw 0; return after(v) }
		if (take("sqrt")) return Math.sqrt(atom())
		if (take("pi")) return after(Math.PI)
		if (take("-")) return -power()
		skip()
		var m = /^\d*\.?\d+|^\d+\.?/.exec(s.slice(at))
		if (!m) throw 0
		at += m[0].length
		return after(Number(m[0]))
	}
	function after(v) { skip(); if (s[at] === "%" && !/^%\s*[\d(]/.test(s.slice(at))) { at++; return v / 100 } return v }
	function power() { var v = atom(); return take("^") ? Math.pow(v, power()) : v }
	function part() { var v = power(); for (;;) { if (take("*")) v *= power(); else if (take("/")) v /= power(); else if (take("%")) v %= power(); else return v } }
	function sum() { var v = part(); for (;;) { if (take("+")) v += part(); else if (take("-")) v -= part(); else return v } }
	try {
		var out = sum()
		skip()
		if (at < s.length || !isFinite(out)) return ""
		return String(Number(out.toPrecision(12)))
	} catch (e) { return "" }
}
