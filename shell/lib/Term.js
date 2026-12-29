// A terminal screen: takes what a program prints (xterm control codes) and keeps the grid of
// characters, their colours, the cursor and the scrollback. Drawing and keys are in app-terminal.qml.
.pragma library

function Term(cols, rows) {
	this.cols = cols; this.rows = rows
	this.styles = [{ fg: -1, bg: -1, bold: false, dim: false, italic: false, ul: false, inv: false, strike: false }]
	this.styleIds = {}
	this.cur = 0                       // style id for what is written next
	this.pen = Object.assign({}, this.styles[0])
	this.back = []                     // lines that scrolled off the top
	this.maxBack = 5000
	this.main = this.blank(rows)
	this.alt = null
	this.screen = this.main
	this.x = 0; this.y = 0
	this.saved = { x: 0, y: 0, pen: Object.assign({}, this.pen) }
	this.top = 0; this.bottom = rows - 1
	this.wrapNext = false
	this.cursorShown = true
	this.appKeys = false
	this.bracketed = false
	this.title = ""
	this.reply = ""                    // answers the program asked for; the app sends and clears this
	this.bell = 0
	this.state = 0                     // 0 text, 1 after ESC, 2 CSI, 3 OSC, 4 skip one (charset)
	this.buf = ""
	this.dirty = true
}

Term.prototype.line = function () { const t = new Array(this.cols), s = new Array(this.cols); for (let i = 0; i < this.cols; i++) { t[i] = " "; s[i] = 0 } return { t: t, s: s, wrapped: false } }
Term.prototype.blank = function (n) { const l = []; for (let i = 0; i < n; i++) l.push(this.line()); return l }

Term.prototype.styleId = function () {
	const p = this.pen, k = p.fg + "," + p.bg + "," + (p.bold ? 1 : 0) + (p.dim ? 1 : 0) + (p.italic ? 1 : 0) + (p.ul ? 1 : 0) + (p.inv ? 1 : 0) + (p.strike ? 1 : 0)
	let id = this.styleIds[k]
	if (id === undefined) { id = this.styles.length; this.styles.push(Object.assign({}, p)); this.styleIds[k] = id }
	this.cur = id
}

Term.prototype.resize = function (cols, rows) {
	if (cols === this.cols && rows === this.rows) return
	const fit = (l) => { while (l.t.length < cols) { l.t.push(" "); l.s.push(0) } l.t.length = cols; l.s.length = cols }
	for (const set of [this.main, this.alt, this.back]) if (set) set.forEach(fit)
	for (const set of [this.main, this.alt]) {
		if (!set) continue
		while (set.length > rows) {
			// empty lines under the cursor go first; only then does text scroll off the top
			if (set === this.screen && set.length - 1 > this.y && set[set.length - 1].t.every(c => c === " ")) { set.pop(); continue }
			const gone = set.shift()
			if (set === this.screen) this.y = Math.max(0, this.y - 1)
			if (set === this.main) this.back.push(gone)
		}
		while (set.length < rows) {
			if (set === this.main && this.back.length > 0) { set.unshift(this.back.pop()); if (set === this.screen) this.y++ }
			else { const t = new Array(cols).fill(" "), s = new Array(cols).fill(0); set.push({ t: t, s: s, wrapped: false }) }
		}
	}
	this.cols = cols; this.rows = rows
	this.top = 0; this.bottom = rows - 1
	this.x = Math.min(this.x, cols - 1); this.y = Math.min(this.y, rows - 1)
	this.dirty = true
}

Term.prototype.scrollUp = function (n) {
	for (let i = 0; i < n; i++) {
		const gone = this.screen.splice(this.top, 1)[0]
		if (this.screen === this.main && this.top === 0) { this.back.push(gone); if (this.back.length > this.maxBack) this.back.shift() }
		this.screen.splice(this.bottom, 0, this.line())
	}
}
Term.prototype.scrollDown = function (n) { for (let i = 0; i < n; i++) { this.screen.splice(this.bottom, 1); this.screen.splice(this.top, 0, this.line()) } }
Term.prototype.newline = function () { if (this.y === this.bottom) this.scrollUp(1); else if (this.y < this.rows - 1) this.y++ }
Term.prototype.eraseIn = function (row, from, to) { const l = this.screen[row]; for (let i = from; i < to && i < this.cols; i++) { l.t[i] = " "; l.s[i] = this.pen.bg === -1 ? 0 : this.cur } }
Term.prototype.clearBuffer = function () { this.back = []; this.dirty = true }

Term.prototype.put = function (ch) {
	if (this.wrapNext) { this.screen[this.y].wrapped = true; this.x = 0; this.newline(); this.wrapNext = false }
	const l = this.screen[this.y]
	l.t[this.x] = ch; l.s[this.x] = this.cur
	if (this.x >= this.cols - 1) this.wrapNext = true; else this.x++
}

Term.prototype.write = function (data) {
	for (let i = 0; i < data.length; i++) {
		const ch = data[i], c = data.charCodeAt(i)
		if (this.state === 0) {
			if (c >= 32 && c !== 127) {
				// Characters that take two cells (most of East Asia, emoji) are given a second, empty cell.
				this.put(ch)
				if (c >= 0x1100 && (c <= 0x115f || (c >= 0x2e80 && c <= 0xa4cf) || (c >= 0xac00 && c <= 0xd7a3) || (c >= 0xf900 && c <= 0xfaff) || (c >= 0xff00 && c <= 0xff60))) this.put("")
				else if (c >= 0xd800 && c <= 0xdbff && i + 1 < data.length) { const l = this.screen[this.y], at = this.wrapNext ? this.x : this.x - 1; l.t[at] = ch + data[++i]; this.put("") }
			}
			else if (c === 27) { this.state = 1 }
			else if (c === 10 || c === 11 || c === 12) { this.wrapNext = false; this.newline() }
			else if (c === 13) { this.x = 0; this.wrapNext = false }
			else if (c === 8) { if (this.x > 0) this.x--; this.wrapNext = false }
			else if (c === 9) { this.x = Math.min(this.cols - 1, (Math.floor(this.x / 8) + 1) * 8); this.wrapNext = false }
			else if (c === 7) this.bell++
		} else if (this.state === 1) {
			this.state = 0
			if (ch === "[") { this.state = 2; this.buf = "" }
			else if (ch === "]") { this.state = 3; this.buf = "" }
			else if (ch === "(" || ch === ")" || ch === "#" || ch === "%") this.state = 4
			else if (ch === "7") this.saved = { x: this.x, y: this.y, pen: Object.assign({}, this.pen) }
			else if (ch === "8") { this.x = this.saved.x; this.y = Math.min(this.rows - 1, this.saved.y); this.pen = Object.assign({}, this.saved.pen); this.styleId() }
			else if (ch === "D") this.newline()
			else if (ch === "E") { this.x = 0; this.newline() }
			else if (ch === "M") { if (this.y === this.top) this.scrollDown(1); else if (this.y > 0) this.y-- }
			else if (ch === "c") { this.screen = this.main = this.blank(this.rows); this.alt = null; this.x = this.y = 0; this.top = 0; this.bottom = this.rows - 1; this.pen = Object.assign({}, this.styles[0]); this.cur = 0; this.appKeys = false; this.cursorShown = true }
		} else if (this.state === 2) {
			if (c >= 0x40 && c <= 0x7e) { this.state = 0; this.csi(this.buf, ch) }
			else if (c === 27) this.state = 1
			else if (this.buf.length < 64) this.buf += ch
		} else if (this.state === 3) {
			if (c === 7 || (c === 92 && this.buf.endsWith("\x1b"))) {
				this.state = 0
				const body = c === 7 ? this.buf : this.buf.slice(0, -1), semi = body.indexOf(";")
				if (semi > 0 && (body.slice(0, semi) === "0" || body.slice(0, semi) === "2")) this.title = body.slice(semi + 1)
			} else if (this.buf.length < 512) this.buf += ch
			else this.state = 0
		} else this.state = 0
	}
	this.dirty = true
}

Term.prototype.csi = function (buf, fin) {
	const priv = buf[0] === "?" || buf[0] === ">" || buf[0] === "<" || buf[0] === "=" ? buf[0] : ""
	const args = (priv ? buf.slice(1) : buf).replace(/[ !"$']/g, "").split(";").map(v => v === "" ? -1 : parseInt(v, 10))
	const n = (i, d) => args[i] === undefined || args[i] < 0 || isNaN(args[i]) ? d : args[i]
	const clampY = () => { this.y = Math.max(0, Math.min(this.rows - 1, this.y)) }, clampX = () => { this.x = Math.max(0, Math.min(this.cols - 1, this.x)) }
	// with "?", ">" and the like a letter means something else (keyboard modes and so on): not ours
	if (priv && "hlcJKn".indexOf(fin) < 0) return
	this.wrapNext = false
	switch (fin) {
	case "A": this.y -= Math.max(1, n(0, 1)); if (this.y < this.top) this.y = Math.max(this.y, this.top); clampY(); break
	case "B": case "e": this.y += Math.max(1, n(0, 1)); clampY(); break
	case "C": case "a": this.x += Math.max(1, n(0, 1)); clampX(); break
	case "D": this.x -= Math.max(1, n(0, 1)); clampX(); break
	case "E": this.y += Math.max(1, n(0, 1)); this.x = 0; clampY(); break
	case "F": this.y -= Math.max(1, n(0, 1)); this.x = 0; clampY(); break
	case "G": case "`": this.x = n(0, 1) - 1; clampX(); break
	case "d": this.y = n(0, 1) - 1; clampY(); break
	case "H": case "f": this.y = n(0, 1) - 1; this.x = n(1, 1) - 1; clampY(); clampX(); break
	case "J": {
		const m = n(0, 0)
		if (m === 0) { this.eraseIn(this.y, this.x, this.cols); for (let r = this.y + 1; r < this.rows; r++) this.eraseIn(r, 0, this.cols) }
		else if (m === 1) { for (let r = 0; r < this.y; r++) this.eraseIn(r, 0, this.cols); this.eraseIn(this.y, 0, this.x + 1) }
		else if (m === 2) { for (let r = 0; r < this.rows; r++) this.eraseIn(r, 0, this.cols) }
		else if (m === 3) this.back = []
		break
	}
	case "K": { const m = n(0, 0); if (m === 0) this.eraseIn(this.y, this.x, this.cols); else if (m === 1) this.eraseIn(this.y, 0, this.x + 1); else this.eraseIn(this.y, 0, this.cols); break }
	case "L": if (this.y >= this.top && this.y <= this.bottom) { const k = Math.min(n(0, 1) || 1, this.bottom - this.y + 1); for (let i = 0; i < k; i++) { this.screen.splice(this.bottom, 1); this.screen.splice(this.y, 0, this.line()) } } break
	case "M": if (this.y >= this.top && this.y <= this.bottom) { const k = Math.min(n(0, 1) || 1, this.bottom - this.y + 1); for (let i = 0; i < k; i++) { this.screen.splice(this.y, 1); this.screen.splice(this.bottom, 0, this.line()) } } break
	case "P": { const l = this.screen[this.y], k = Math.min(n(0, 1) || 1, this.cols - this.x); l.t.splice(this.x, k); l.s.splice(this.x, k); for (let i = 0; i < k; i++) { l.t.push(" "); l.s.push(0) } break }
	case "@": { const l = this.screen[this.y], k = Math.min(n(0, 1) || 1, this.cols - this.x); for (let i = 0; i < k; i++) { l.t.splice(this.x, 0, " "); l.s.splice(this.x, 0, 0) } l.t.length = this.cols; l.s.length = this.cols; break }
	case "X": this.eraseIn(this.y, this.x, this.x + (n(0, 1) || 1)); break
	case "S": this.scrollUp(n(0, 1) || 1); break
	case "T": this.scrollDown(n(0, 1) || 1); break
	case "r": this.top = Math.max(0, n(0, 1) - 1); this.bottom = Math.min(this.rows - 1, n(1, this.rows) - 1); if (this.top >= this.bottom) { this.top = 0; this.bottom = this.rows - 1 } this.x = 0; this.y = 0; break
	case "s": this.saved = { x: this.x, y: this.y, pen: Object.assign({}, this.pen) }; break
	case "u": this.x = this.saved.x; this.y = Math.min(this.rows - 1, this.saved.y); break
	case "n": if (n(0, 0) === 6) this.reply += "\x1b[" + (this.y + 1) + ";" + (this.x + 1) + "R"; else if (n(0, 0) === 5) this.reply += "\x1b[0n"; break
	case "c": if (priv === "") this.reply += "\x1b[?62;22c"; else if (priv === ">") this.reply += "\x1b[>0;10;1c"; break
	case "h": case "l": {
		const on = fin === "h"
		if (priv !== "?") break
		for (const a of args) {
			if (a === 1) this.appKeys = on
			else if (a === 25) this.cursorShown = on
			else if (a === 2004) this.bracketed = on
			else if (a === 47 || a === 1047 || a === 1049) {
				if (on && this.screen === this.main) { if (a === 1049) this.saved = { x: this.x, y: this.y, pen: Object.assign({}, this.pen) }; this.alt = this.blank(this.rows); this.screen = this.alt }
				else if (!on && this.screen !== this.main) { this.screen = this.main; this.alt = null; if (a === 1049) { this.x = this.saved.x; this.y = Math.min(this.rows - 1, this.saved.y) } }
				this.top = 0; this.bottom = this.rows - 1
			}
		}
		break
	}
	case "m": this.sgr(args); break
	}
}

Term.prototype.sgr = function (a) {
	const p = this.pen
	if (a.length === 0) a = [0]
	for (let i = 0; i < a.length; i++) {
		const v = a[i] < 0 ? 0 : a[i]
		if (v === 0) { p.fg = -1; p.bg = -1; p.bold = p.dim = p.italic = p.ul = p.inv = p.strike = false }
		else if (v === 1) p.bold = true
		else if (v === 2) p.dim = true
		else if (v === 3) p.italic = true
		else if (v === 4) p.ul = true
		else if (v === 7) p.inv = true
		else if (v === 9) p.strike = true
		else if (v === 22) { p.bold = false; p.dim = false }
		else if (v === 23) p.italic = false
		else if (v === 24) p.ul = false
		else if (v === 27) p.inv = false
		else if (v === 29) p.strike = false
		else if (v >= 30 && v <= 37) p.fg = v - 30
		else if (v >= 40 && v <= 47) p.bg = v - 40
		else if (v >= 90 && v <= 97) p.fg = v - 90 + 8
		else if (v >= 100 && v <= 107) p.bg = v - 100 + 8
		else if (v === 39) p.fg = -1
		else if (v === 49) p.bg = -1
		else if (v === 38 || v === 48) {
			let col = -1
			if (a[i + 1] === 5) { col = a[i + 2]; i += 2 }
			else if (a[i + 1] === 2) { col = 0x1000000 + ((a[i + 2] & 255) << 16) + ((a[i + 3] & 255) << 8) + (a[i + 4] & 255); i += 4 }
			if (v === 38) p.fg = col; else p.bg = col
		}
	}
	this.styleId()
}

// The colour of a palette entry or a direct colour, as "#rrggbb"; base holds the profile's 16 colours.
function colour(v, base) {
	if (v >= 0x1000000) return "#" + (v & 0xffffff).toString(16).padStart(6, "0")
	if (v < 16) return base[v]
	if (v < 232) { const k = v - 16, s = [0, 95, 135, 175, 215, 255]; return "#" + [s[Math.floor(k / 36)], s[Math.floor(k / 6) % 6], s[k % 6]].map(x => x.toString(16).padStart(2, "0")).join("") }
	const g = 8 + (v - 232) * 10
	return "#" + g.toString(16).padStart(2, "0").repeat(3)
}

// All lines, oldest first: the scrollback, then the screen.
Term.prototype.total = function () { return this.back.length + this.rows }
Term.prototype.at = function (i) { return i < this.back.length ? this.back[i] : this.screen[i - this.back.length] }
Term.prototype.text = function (fromRow, fromCol, toRow, toCol) {
	let out = ""
	for (let r = fromRow; r <= toRow; r++) {
		const l = this.at(r); if (!l) continue
		let s = l.t.slice(r === fromRow ? fromCol : 0, r === toRow ? toCol + 1 : this.cols).join("")
		if (!(l.wrapped && r < toRow)) { s = s.replace(/\s+$/, ""); if (r < toRow) s += "\n" }
		out += s
	}
	return out
}
Term.prototype.find = function (q) {
	const hits = []; q = q.toLowerCase(); if (q === "") return hits
	for (let r = 0; r < this.total(); r++) {
		const s = this.at(r).t.join("").toLowerCase()
		let at = s.indexOf(q)
		while (at >= 0) { hits.push([r, at]); at = s.indexOf(q, at + q.length) }
	}
	return hits
}

function create(cols, rows) { return new Term(cols, rows) }
