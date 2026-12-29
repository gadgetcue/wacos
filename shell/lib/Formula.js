// Works out a spreadsheet formula: numbers, text, cell and range references, + - * / ^ & and
// comparisons, and the common functions. No eval: a small parser reads the text.
.pragma library

var ERR = { value: "#VALUE!", div: "#DIV/0!", name: "#NAME?", ref: "#REF!", cycle: "#CYCLE!" }
function Fail(code) { this.code = code }

function colIndex(s) { var n = 0; for (var i = 0; i < s.length; i++) n = n * 26 + s.charCodeAt(i) - 64; return n - 1 }

function tokens(src) {
	var out = [], re = /\s*("(?:[^"]|"")*"|\$?[A-Za-z]+\$?\d+|\d+(?:\.\d*)?(?:[eE][+-]?\d+)?|\.\d+|[A-Za-z_][A-Za-z0-9_.]*|<>|<=|>=|[-+*\/^&=<>():,;%])/y
	var m
	re.lastIndex = 0
	while (re.lastIndex < src.length) {
		if (!src.slice(re.lastIndex).trim()) break
		m = re.exec(src)
		if (!m) throw new Fail(ERR.name)
		out.push(m[1])
	}
	return out
}

function isError(v) { for (var k in ERR) if (ERR[k] === v) return true; return false }

function num(v) {
	if (typeof v === "number") return v
	if (typeof v === "boolean") return v ? 1 : 0
	if (v === "" || v === undefined || v === null) return 0
	if (isError(v)) throw new Fail(v)
	var n = Number(v)
	if (isNaN(n)) throw new Fail(ERR.value)
	return n
}
function flat(args) { var out = []; args.forEach(function (a) { if (Array.isArray(a)) out = out.concat(a); else out.push(a) }); return out }
// The numbers among the arguments. A cell that holds an error passes it on, so a total is never
// quietly short of what could not be worked out. (COUNT asks for the numbers only.)
function numbers(args, quiet) {
	var all = flat(args)
	if (!quiet) all.forEach(function (v) { if (isError(v)) throw new Fail(v) })
	return all.filter(function (v) { return v !== "" && !isNaN(Number(v)) }).map(Number)
}
// Rounds to d places: half away from zero, up away from zero, or down towards it, as spreadsheets do.
function rounded(a, how) {
	var v = num(a[0]), k = Math.pow(10, Math.floor(num(a[1] || 0)))
	var x = Number((Math.abs(v) * k).toPrecision(15))
	return (v < 0 ? -1 : 1) * how(x) / k
}

var functions = {
	SUM: function (a) { return numbers(a).reduce(function (x, y) { return x + y }, 0) },
	AVERAGE: function (a) { var n = numbers(a); if (!n.length) throw new Fail(ERR.div); return functions.SUM(a) / n.length },
	MIN: function (a) { var n = numbers(a); return n.length ? Math.min.apply(null, n) : 0 },
	MAX: function (a) { var n = numbers(a); return n.length ? Math.max.apply(null, n) : 0 },
	COUNT: function (a) { return numbers(a, true).length },
	COUNTA: function (a) { return flat(a).filter(function (v) { return v !== "" }).length },
	MEDIAN: function (a) { var n = numbers(a).sort(function (x, y) { return x - y }); if (!n.length) return 0; var h = n.length >> 1; return n.length % 2 ? n[h] : (n[h - 1] + n[h]) / 2 },
	PRODUCT: function (a) { return numbers(a).reduce(function (x, y) { return x * y }, 1) },
	ROUND: function (a) { return rounded(a, Math.round) },
	ROUNDUP: function (a) { return rounded(a, Math.ceil) },
	ROUNDDOWN: function (a) { return rounded(a, Math.floor) },
	ABS: function (a) { return Math.abs(num(a[0])) },
	INT: function (a) { return Math.floor(num(a[0])) },
	SQRT: function (a) { var v = num(a[0]); if (v < 0) throw new Fail(ERR.value); return Math.sqrt(v) },
	MOD: function (a) { var d = num(a[1]); if (!d) throw new Fail(ERR.div); var r = num(a[0]) % d; return r && (r < 0) !== (d < 0) ? r + d : r },
	POWER: function (a) { return Math.pow(num(a[0]), num(a[1])) },
	PI: function () { return Math.PI },
	IF: function (a) { return num(a[0]) ? (a.length > 1 ? a[1] : true) : (a.length > 2 ? a[2] : false) },
	AND: function (a) { return flat(a).every(function (v) { return num(v) }) },
	OR: function (a) { return flat(a).some(function (v) { return num(v) }) },
	NOT: function (a) { return !num(a[0]) },
	CONCAT: function (a) { return flat(a).join("") },
	CONCATENATE: function (a) { return flat(a).join("") },
	LEN: function (a) { return String(a[0]).length },
	UPPER: function (a) { return String(a[0]).toUpperCase() },
	LOWER: function (a) { return String(a[0]).toLowerCase() },
	TRIM: function (a) { return String(a[0]).trim().replace(/\s+/g, " ") },
	LEFT: function (a) { return String(a[0]).slice(0, a.length > 1 ? num(a[1]) : 1) },
	RIGHT: function (a) { var n = a.length > 1 ? num(a[1]) : 1; return n ? String(a[0]).slice(-n) : "" },
	SUMIF: function (a) { var test = matcher(a[1]), r = a[0], s = a[2] || r, t = 0; r.forEach(function (v, i) { if (test(v) && !isNaN(Number(s[i]))) t += Number(s[i]) }); return t },
	COUNTIF: function (a) { var test = matcher(a[1]); return a[0].filter(test).length },
	TODAY: function () { var d = new Date(), p = function (n) { return (n < 10 ? "0" : "") + n }; return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()) }
}

function matcher(c) {
	var m = /^(<>|<=|>=|=|<|>)?(.*)$/.exec(String(c)), op = m[1] || "=", want = m[2]
	return function (v) { return compare(v, op, want) }
}
function compare(a, op, b) {
	var na = Number(a), nb = Number(b)
	if (a !== "" && b !== "" && !isNaN(na) && !isNaN(nb)) { a = na; b = nb } else { a = String(a).toLowerCase(); b = String(b).toLowerCase() }
	switch (op) { case "=": return a === b; case "<>": return a !== b; case "<": return a < b; case ">": return a > b; case "<=": return a <= b; case ">=": return a >= b }
}

// get(row, col) gives the value of another cell (itself worked out if it holds a formula).
function evaluate(src, get) {
	try {
		var t = tokens(src.slice(1)), i = 0
		var peek = function () { return t[i] }, take = function (x) { if (x !== undefined && t[i] !== x) throw new Fail(ERR.name); return t[i++] }
		var ref = function (s) { var m = /^\$?([A-Za-z]+)\$?(\d+)$/.exec(s); if (!m) return null; return { r: parseInt(m[2], 10) - 1, c: colIndex(m[1].toUpperCase()) } }
		function primary() {
			var x = take()
			if (x === undefined) throw new Fail(ERR.name)
			if (x === "(") { var v = comparison(); take(")"); return v }
			if (x === "-") return -num(primary())
			if (x === "+") return num(primary())
			if (x[0] === '"') return x.slice(1, -1).replace(/""/g, '"')
			if (/^(\d|\.)/.test(x)) return Number(x)
			var a = ref(x)
			if (a) {
				if (peek() === ":") {
					take(); var b = ref(take()); if (!b) throw new Fail(ERR.ref)
					if ((Math.abs(a.r - b.r) + 1) * (Math.abs(a.c - b.c) + 1) > 100000) throw new Fail(ERR.ref)
					var list = []
					for (var r = Math.min(a.r, b.r); r <= Math.max(a.r, b.r); r++)
						for (var c = Math.min(a.c, b.c); c <= Math.max(a.c, b.c); c++) list.push(get(r, c))
					return list
				}
				return get(a.r, a.c)
			}
			var name = x.toUpperCase()
			if (name === "TRUE") return true
			if (name === "FALSE") return false
			var fn = functions[name]
			if (!fn) throw new Fail(ERR.name)
			take("(")
			var args = []
			while (peek() !== ")") { args.push(comparison()); if (peek() === "," || peek() === ";") take(); else break }
			take(")")
			return fn(args)
		}
		function percent() { var v = primary(); while (peek() === "%") { take(); v = num(v) / 100 } return v }
		function power() { var v = percent(); while (peek() === "^") { take(); v = Math.pow(num(v), num(percent())) } return v }
		function term() { var v = power(); while (peek() === "*" || peek() === "/") { var op = take(), w = num(power()); if (op === "/" && w === 0) throw new Fail(ERR.div); v = op === "*" ? num(v) * w : num(v) / w } return v }
		function sum() { var v = term(); while (peek() === "+" || peek() === "-") { var op = take(), w = num(term()); v = op === "+" ? num(v) + w : num(v) - w } return v }
		function join() { var v = sum(); while (peek() === "&") { take(); v = String(v) + String(sum()) } return v }
		function comparison() { var v = join(); while (["=", "<>", "<", ">", "<=", ">="].indexOf(peek()) >= 0) { var op = take(); v = compare(v, op, join()) } return v }
		var v = comparison()
		if (i < t.length) throw new Fail(ERR.name)
		if (Array.isArray(v)) throw new Fail(ERR.value)
		return v
	} catch (e) {
		return e instanceof Fail ? e.code : ERR.value
	}
}

function show(v) {
	if (typeof v === "boolean") return v ? "TRUE" : "FALSE"
	if (typeof v === "number") return isFinite(v) ? String(Math.round(v * 1e10) / 1e10) : ERR.div
	return String(v)
}
