.pragma library
// The Calculator's own sum reader (no eval), programmer-mode maths and unit tables.

function factorial(n) {
	if (n < 0 || n !== Math.floor(n) || n > 170) return NaN
	let r = 1
	for (let i = 2; i <= n; i++) r *= i
	return r
}

// "2+3×sin(30)^2" and so on. deg: whether trigonometry takes degrees. The Calculator writes the constant
// as "ℯ", so that "2e+5" can only be a number with an exponent (a large result used again).
function evaluate(text, deg) {
	const tokens = String(text).match(/(\d+\.?\d*(e[+-]?\d+)?|\.\d+)|10\^|[a-z]+|\S/gi) || []
	let at = 0
	const peek = () => tokens[at]
	const take = t => peek() === t ? (at++, true) : false
	const rad = x => deg ? x * Math.PI / 180 : x
	const trig = v => Math.abs(v) < 1e-12 ? 0 : v
	const fns = {
		sin: x => trig(Math.sin(rad(x))), cos: x => trig(Math.cos(rad(x))), tan: x => trig(Math.tan(rad(x))),
		sinh: Math.sinh, cosh: Math.cosh, tanh: Math.tanh, ln: Math.log, log: Math.log10
	}
	function sum() {
		let v = product()
		for (;;) {
			const add = take("+")
			if (!add && !take("−") && !take("-")) return v
			const from = at
			let w = product()
			// "200 + 10%" adds ten per cent of what is before it, as a calculator does.
			if (tokens[at - 1] === "%" && at - from === 2) w *= v
			v = add ? v + w : v - w
		}
	}
	function product() {
		let v = unary()
		for (;;) {
			if (take("×") || take("*")) v *= unary()
			else if (take("÷") || take("/")) v /= unary()
			else if (take("mod")) v %= unary()
			else if (peek() === "(" || peek() === "π" || peek() === "ℯ" || peek() === "√" || /^[a-z]/i.test(peek() || "") && peek() !== "mod") v *= unary()
			else return v
		}
	}
	function unary() {
		if (take("−") || take("-")) return -unary()
		take("+")
		return power()
	}
	function power() {
		const v = postfix()
		return take("^") ? Math.pow(v, unary()) : v
	}
	function postfix() {
		let v = atom()
		for (;;) {
			if (take("!")) v = factorial(v)
			else if (take("%")) v /= 100
			else return v
		}
	}
	function atom() {
		const t = tokens[at++]
		if (t === undefined) return NaN
		if (/^[\d.]/.test(t) && t !== "10^") return Number(t)
		if (t === "10^") return Math.pow(10, unary())
		if (t === "π") return Math.PI
		if (t === "e" || t === "ℯ") return Math.E
		if (t === "(") { const v = sum(); take(")"); return v }
		if (t === "√") return Math.sqrt(atom())
		if (fns[t]) return fns[t](atom())
		return NaN
	}
	const v = sum()
	return at < tokens.length ? NaN : v
}

function format(v) {
	if (typeof v !== "number" || !isFinite(v)) return "Error"
	const r = Number(v.toPrecision(12))
	return Math.abs(r) >= 1e15 || (Math.abs(r) < 1e-9 && r !== 0) ? r.toExponential(6) : String(r)
}

// ---- Typing: what a key does to the sum being written ----
// ± changes the sign of the number being typed (or of the next one, after an operator).
function negate(expr) {
	const m = expr.match(/^(.*?)(\d+\.?\d*(?:e[+-]?\d+)?|\.\d+)?$/)
	let head = m[1], num = m[2] || ""
	if (num === "" && /[)!%πℯ]$/.test(head)) return head.startsWith("−(") && head.endsWith(")") ? head.slice(2, -1) : "−(" + head + ")"
	if (head.endsWith("−") && /(^|[+−×÷^(]|mod)$/.test(head.slice(0, -1))) return head.slice(0, -1) + num
	return head + "−" + num
}

// ---- Programmer mode: 32-bit whole numbers ----
const bases = { HEX: 16, DEC: 10, OCT: 8, BIN: 2 }
function show(v, base) { return base === 10 ? String(v | 0) : (v >>> 0).toString(base).toUpperCase() }
function read(text, base) { const n = parseInt(text || "0", base); return isNaN(n) ? 0 : n | 0 }
function operate(a, op, b) {
	switch (op) {
	case "+": return (a + b) | 0
	case "−": return (a - b) | 0
	case "×": return Math.imul(a, b)
	case "÷": return b === 0 ? NaN : (a / b) | 0
	case "mod": return b === 0 ? NaN : (a % b) | 0
	case "AND": return a & b
	case "OR": return a | b
	case "XOR": return a ^ b
	case "<<": return a << b
	case ">>": return a >> b
	}
	return b
}

// ---- Units: how many of the first unit make one of each. Temperature is worked out separately. ----
const units = {
	Length: { m: 1, km: 1000, cm: 0.01, mm: 0.001, mi: 1609.344, yd: 0.9144, ft: 0.3048, in: 0.0254 },
	Weight: { kg: 1, g: 0.001, mg: 0.000001, t: 1000, lb: 0.45359237, oz: 0.028349523125, st: 6.35029318 },
	Temperature: { "°C": 1, "°F": 1, K: 1 },
	Volume: { L: 1, mL: 0.001, gal: 3.785411784, qt: 0.946352946, pt: 0.473176473, cup: 0.2365882365, "fl oz": 0.0295735295625, tbsp: 0.01478676478125, tsp: 0.00492892159375 },
	Speed: { "km/h": 1, mph: 1.609344, "m/s": 3.6, kn: 1.852 },
	Area: { "m²": 1, "km²": 1000000, "ft²": 0.09290304, acre: 4046.8564224, ha: 10000 },
	Data: { MB: 1, byte: 0.000001, KB: 0.001, GB: 1000, TB: 1000000, MiB: 1.048576, GiB: 1073.741824 },
	Time: { s: 1, min: 60, h: 3600, day: 86400, week: 604800, year: 31557600 },
	Currency: { USD: 1, INR: 1, EUR: 1, GBP: 1, JPY: 1, CNY: 1, AED: 1, AUD: 1, CAD: 1, CHF: 1 }
}
// rates: units of each currency per US dollar.
function convert(kind, value, from, to, rates) {
	if (kind === "Temperature") {
		const c = from === "°C" ? value : from === "°F" ? (value - 32) * 5 / 9 : value - 273.15
		return to === "°C" ? c : to === "°F" ? c * 9 / 5 + 32 : c + 273.15
	}
	if (kind === "Currency") return rates && rates[from] && rates[to] ? value / rates[from] * rates[to] : NaN
	return value * units[kind][from] / units[kind][to]
}
