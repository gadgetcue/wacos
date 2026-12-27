// Names of key combinations as Qt numbers them: the key plus the bits of the held modifiers.
.pragma library

var SHIFT = 0x02000000, CTRL = 0x04000000, ALT = 0x08000000, META = 0x10000000
var NAMES = {
	0x20: "Space", 0x01000000: "Esc", 0x01000001: "Tab", 0x01000002: "Tab", 0x01000003: "Delete", 0x01000004: "Return", 0x01000005: "Enter",
	0x01000006: "Insert", 0x01000007: "Forward Delete", 0x01000008: "Pause", 0x01000009: "Print Screen", 0x01000010: "Home", 0x01000011: "End",
	0x01000012: "Left", 0x01000013: "Up", 0x01000014: "Right", 0x01000015: "Down", 0x01000016: "Page Up", 0x01000017: "Page Down",
	0x01000055: "Menu", 0x010000a3: "Calculator key", 0x010000f1: "Settings key"
}
function text(n) {
	n = Number(n)
	if (!n) return ""
	var out = [], k = n & 0x01ffffff
	if (n & CTRL) out.push("Control")
	if (n & ALT) out.push("Alt")
	if (n & SHIFT) out.push("Shift")
	if (n & META) out.push("Super")
	if (NAMES[k]) out.push(NAMES[k])
	else if (k >= 0x01000030 && k <= 0x01000052) out.push("F" + (k - 0x0100002f))
	else if (k > 0x20 && k < 0x0100) out.push(String.fromCharCode(k).toUpperCase())
	else if (k < 0x110000) out.push(String.fromCodePoint(k))
	else out.push("Special key")
	return out.join(" + ")
}
// The number for a key event, or 0 while only modifiers are held. Shift is dropped from keys it already changed ("!").
function number(key, modifiers) {
	if (key >= 0x01000020 && key <= 0x01000026 || key === 0x01001103 || !key) return 0
	return key + (modifiers & (SHIFT | CTRL | ALT | META))
}
// A plain letter as a system-wide shortcut would make that letter impossible to type.
function fits(n) { var k = n & 0x01ffffff; return k >= 0x01000008 && k !== 0x01000012 || (n & (CTRL | ALT | META)) !== 0 }
