import QtQuick
import QtQuick.Shapes
import ".."
import "../lib/Widgets.js" as W

// Clocks: the analog clock, eleven digital ones (five of them animated), the World Clock and the Timer.
// Layouts and sizes are MacDock's (DesktopWidgetsDraw.cs, DeskClocks.cs, DeskMore.cs).
Family {
	id: fam
	readonly property date now: WidgetData.now
	readonly property bool h24: WidgetData.h24
	readonly property bool still: !Theme.motion
	function digits(d, secs) { return W.pad(h24 ? d.getHours() : (d.getHours() % 12 === 0 ? 12 : d.getHours() % 12)) + ":" + W.pad(d.getMinutes()) + (secs ? ":" + W.pad(d.getSeconds()) : "") }
	function clockNow(secs) { return W.clock(now, h24, secs) }
	function dateLine() { return Qt.formatDate(now, "ddd d MMM") + (h24 ? "" : "  " + W.ampm(now)) }
	function cellW(c, px) { return c === ":" ? px * 0.34 : px * 0.66 }
	function lineW(s, px) { let w = 0; for (const c of s) w += cellW(c, px); return w }

	tiles: ({ clock: analog, digital: digital, digitalseconds: seconds, digitalflip: flip, digitalstacked: stacked, digitaldate: dated, digitalminimal: minimal,
		digitalroll: roll, digitalfold: fold, digitalmorph: morph, digitalring: sweep, digitalaurora: aurora, worldclock: world, timer: timer })
	views: ({ clock: clockView, worldclock: worldView, timer: timerView })

	// ---------- the analog face ----------
	component Hand: Item {
		property real angle; property real len; property real thick; property color tint: WidgetStore.ink
		anchors.fill: parent; rotation: angle
		Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 - parent.len; width: parent.thick; height: parent.len * 1.1; radius: width / 2; color: parent.tint; antialiasing: true }
	}
	component ClockFace: Item {
		id: cf
		property date t: fam.now
		property bool numbers: true
		property bool secondHand: true
		readonly property real rad: width / 2
		Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.16) }
		Repeater {
			model: 60
			Item {
				required property int index
				visible: !(cf.numbers && index % 5 === 0) && (cf.rad > 30 || index % 5 === 0)
				anchors.fill: parent; rotation: index * 6
				Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: index % 5 === 0 ? 1.8 : 0.8; height: cf.rad * (index % 5 === 0 ? 0.075 : 0.035); color: index % 5 === 0 ? WidgetStore.ink : WidgetStore.dim; antialiasing: true }
			}
		}
		Repeater {
			model: cf.numbers ? 12 : 0
			T {
				required property int index
				readonly property real a: (index + 1) * Math.PI / 6
				x: cf.rad + Math.sin(a) * cf.rad * 0.77 - width / 2; y: cf.rad - Math.cos(a) * cf.rad * 0.77 - height / 2
				width: cf.rad * 0.4; height: cf.rad * 0.24; px: cf.rad * 0.17; bold: true; align: 1; text: index + 1
			}
		}
		Hand { angle: (cf.t.getHours() % 12 + cf.t.getMinutes() / 60) * 30; len: cf.rad * 0.5; thick: cf.rad * 0.065 }
		Hand { angle: (cf.t.getMinutes() + cf.t.getSeconds() / 60) * 6; len: cf.rad * 0.78; thick: cf.rad * 0.045 }
		Hand { visible: cf.secondHand; angle: cf.t.getSeconds() * 6; len: cf.rad * 0.84; thick: Math.max(1, cf.rad * 0.018); tint: W.orange }
		Rectangle { anchors.centerIn: parent; width: cf.rad * 0.08; height: width; radius: width / 2; color: W.orange }
	}
	Component {
		id: analog
		Item {
			ClockFace { visible: fam.sz !== 1; anchors.centerIn: parent; width: parent.width - 28; height: width }
			ClockFace { visible: fam.sz === 1; x: 14; y: 14; width: 136; height: 136 }
			T { visible: fam.sz === 1; x: 172; y: 46; width: 156; height: 20; px: 15; bold: true; color: W.orange; text: Qt.formatDate(fam.now, "dddd") }
			T { visible: fam.sz === 1; x: 172; y: 68; width: 160; height: 30; px: 24; bold: true; text: Qt.formatDate(fam.now, "d MMMM") }
			T { visible: fam.sz === 1; x: 172; y: 100; width: 156; height: 18; px: 12; color: WidgetStore.dim; text: "Local time" }
		}
	}
	Component {
		id: clockView
		Item {
			T { x: 28; y: 18; width: 360; height: 28; px: 17; bold: true; text: "Clock" }
			ClockFace { x: 100; y: 70; width: 320; height: 320 }
			T { x: 0; y: 410; width: parent.width; height: 44; px: 34; bold: true; align: 1; text: fam.clockNow(true) + (fam.h24 ? "" : " " + W.ampm(fam.now)) }
			T { x: 0; y: 456; width: parent.width; height: 24; px: 16; align: 1; color: W.orange; bold: true; text: Qt.formatDate(fam.now, "dddd, d MMMM yyyy") }
			Pill { x: 190; y: 508; width: 140; height: 34; text: "Open Clock"; primary: true; onClicked: { WidgetData.app("clock"); fam.close() } }
		}
	}

	// ---------- plain digital clocks ----------
	Component {
		id: digital
		Item {
			id: d
			readonly property real px: fam.sz === 0 ? 46 : fam.sz === 1 ? 78 : 96
			readonly property real mid: height / 2
			T { x: 8; y: d.mid - d.px * 0.62 - 22; width: parent.width - 16; height: 22; px: fam.sz === 0 ? 13 : 16; bold: true; align: 1; color: W.orange; text: Qt.formatDate(fam.now, fam.sz === 0 ? "ddd d MMM" : "dddd, d MMMM") }
			T { x: 0; y: d.mid - d.px * 0.62 + 2; width: parent.width; height: d.px * 1.2; px: d.px; bold: true; align: 1; text: fam.clockNow(false) }
			T { x: 8; y: d.mid + d.px * 0.6 + 4; width: parent.width - 16; height: 20; px: fam.sz === 0 ? 13 : 16; bold: true; align: 1; color: WidgetStore.dim; text: fam.h24 ? "" : W.ampm(fam.now) }
		}
	}
	Component {
		id: seconds
		Item {
			id: d
			readonly property real px: Math.min(width / 5, height * 0.42)
			T { x: 0; y: d.height / 2 - d.px * 0.75; width: parent.width; height: d.px * 1.2; px: d.px; bold: true; align: 1; text: fam.clockNow(true); font.features: ({ "tnum": 1 }) }
			T { x: 8; y: d.height / 2 + d.px * 0.55; width: parent.width - 16; height: 20; px: 13; bold: true; align: 1; color: W.orange; text: fam.dateLine() }
		}
	}
	Component {
		id: flip
		Item {
			id: d
			readonly property string s: fam.digits(fam.now, false).replace(":", "")
			readonly property real cw: Math.min((width - 46) / 4, (height - 28) / 1.7)
			readonly property real chh: cw * 1.7
			Repeater {
				model: 4
				Rectangle {
					required property int index
					x: (d.width - (d.cw * 4 + 18)) / 2 + index * (d.cw + 4) + (index > 1 ? 6 : 0); y: (d.height - d.chh) / 2
					width: d.cw; height: d.chh; radius: d.cw * 0.16; color: Qt.rgba(1, 1, 1, 0.16)
					T { anchors.fill: parent; px: d.cw * 1.05; bold: true; align: 1; text: d.s[index]; elide: Text.ElideNone }
					Rectangle { y: parent.height / 2 - 0.75; width: parent.width; height: 1.5; color: Qt.rgba(0, 0, 0, 0.6) }
				}
			}
		}
	}
	Component {
		id: stacked
		Item {
			id: d
			readonly property real px: height * 0.36
			T { x: 0; y: d.height / 2 - d.px * 1.12; width: parent.width; height: d.px * 1.15; px: d.px; bold: true; align: 1; text: fam.digits(fam.now, false).slice(0, 2) }
			T { x: 0; y: d.height / 2; width: parent.width; height: d.px * 1.15; px: d.px; bold: true; align: 1; color: W.orange; text: W.pad(fam.now.getMinutes()) }
		}
	}
	Component {
		id: dated
		Item {
			id: d
			readonly property real half: width / 2
			readonly property real px: Math.min(width / 6, height * 0.4)
			readonly property real mid: height / 2
			T { x: 4; y: d.mid - d.px * 0.85 - 8; width: d.half - 8; height: 18; px: 13; bold: true; align: 1; color: W.red; text: Qt.formatDate(fam.now, "ddd").toUpperCase() }
			T { x: 0; y: d.mid - d.px * 0.62; width: d.half; height: d.px * 1.5; px: d.px * 1.25; bold: true; align: 1; text: fam.now.getDate() }
			Rectangle { x: d.half; y: d.height * 0.24; width: 1; height: d.height * 0.52; color: WidgetStore.hair }
			T { x: d.half; y: d.mid - d.px * 0.65; width: d.half; height: d.px * 1.3; px: d.px; bold: true; align: 1; text: fam.clockNow(false) }
			T { x: d.half + 4; y: d.mid + d.px * 0.65; width: d.half - 8; height: 18; px: 13; bold: true; align: 1; color: WidgetStore.dim; text: Qt.formatDate(fam.now, "MMMM") }
		}
	}
	Component {
		id: minimal
		Item {
			id: d
			readonly property real px: Math.min(width / 3.1, height * 0.55)
			T { x: 0; y: (d.height - d.px * 1.25) / 2; width: parent.width; height: d.px * 1.25; px: d.px; bold: true; align: 1; text: fam.clockNow(false) }
		}
	}

	// ---------- animated digital clocks: something moves only for a moment after a change ----------
	// One character that changes with a motion: "roll" (the old one leaves upward, the new one comes from below)
	// or "morph" (the old one shrinks and fades as the new one grows into its place).
	component Digit: Item {
		id: dg
		property string ch: ""
		property real px: 40
		property string mode: "roll"
		property color tint: WidgetStore.ink
		property string shown: ch
		property string old: ch
		property real f: 1
		width: fam.cellW(ch, px); height: px * 1.25
		clip: mode === "roll"
		onChChanged: { if (fam.still || ch === shown) { shown = ch; old = ch; f = 1; return } old = shown; shown = ch; f = 0; run.restart() }
		NumberAnimation { id: run; target: dg; property: "f"; from: 0; to: 1; duration: dg.mode === "roll" ? 450 : 600; easing.type: Easing.OutCubic }
		T { visible: dg.f < 1; x: -dg.px * 0.3; width: dg.width + dg.px * 0.6; height: dg.height; px: dg.px; bold: true; align: 1; text: dg.old; color: dg.tint; elide: Text.ElideNone
			y: dg.mode === "roll" ? -dg.f * dg.height : 0; opacity: dg.mode === "roll" ? 1 : 1 - dg.f; scale: dg.mode === "roll" ? 1 : 1 - 0.45 * dg.f }
		T { x: -dg.px * 0.3; width: dg.width + dg.px * 0.6; height: dg.height; px: dg.px; bold: true; align: 1; text: dg.shown; color: dg.tint; elide: Text.ElideNone
			y: dg.mode === "roll" ? (1 - dg.f) * dg.height : 0; opacity: dg.mode === "roll" ? 1 : dg.f; scale: dg.mode === "roll" ? 1 : 0.55 + 0.45 * dg.f }
	}
	component DigitLine: Item {
		id: dl
		property string s: ""
		property real px: 40
		property string mode: "roll"
		property var tints: null
		Row {
			x: (dl.width - fam.lineW(dl.s, dl.px)) / 2
			Repeater {
				model: dl.s.length
				Digit { required property int index; ch: dl.s[index]; px: dl.px; mode: dl.mode; tint: dl.tints ? dl.tints[index] : WidgetStore.ink }
			}
		}
	}
	Component {
		id: roll
		Item {
			id: d
			readonly property string s: fam.digits(fam.now, true)
			readonly property real px: Math.min((width - 24) / fam.lineW(s, 1), height * 0.42)
			DigitLine { y: (d.height - d.px * 1.25) / 2 - 8; width: d.width; height: d.px * 1.25; s: d.s; px: d.px; mode: "roll" }
			T { x: 8; y: (d.height - d.px * 1.25) / 2 - 8 + d.px * 1.25 + 2; width: d.width - 16; height: 20; px: 13; bold: true; align: 1; color: W.orange; text: fam.dateLine() }
		}
	}
	Component {
		id: morph
		Item {
			id: d
			readonly property string s: fam.digits(fam.now, false)
			readonly property real px: Math.min((width - 24) / fam.lineW(s, 1), height * 0.5)
			DigitLine { y: (d.height - d.px * 1.25) / 2 - 8; width: d.width; height: d.px * 1.25; s: d.s; px: d.px; mode: "morph" }
			T { x: 8; y: (d.height - d.px * 1.25) / 2 - 8 + d.px * 1.25 + 2; width: d.width - 16; height: 20; px: 13; bold: true; align: 1; color: W.orange; text: fam.dateLine() }
		}
	}
	component Leaf: Item {
		id: lf
		property bool upper: true
		property string digit: ""
		property real squeeze: 1
		property real cw: 10
		property real chh: 17
		visible: squeeze > 0.02
		width: cw; height: chh / 2; y: upper ? 0 : chh / 2; clip: true
		transform: Scale { origin.y: lf.upper ? lf.chh / 2 : 0; yScale: lf.squeeze }
		Rectangle { y: lf.upper ? 0 : -lf.chh / 2; width: lf.cw; height: lf.chh; radius: lf.cw * 0.16; color: lf.upper ? "#4a4a50" : "#424248"
			T { anchors.fill: parent; px: lf.cw * 1.05; bold: true; align: 1; text: lf.digit; elide: Text.ElideNone } }
	}
	// A flip card: two leaves; when the digit changes the old top leaf folds down to the hinge, then the new
	// bottom leaf opens from it.
	component FlipCard: Item {
		id: fc
		property string ch: ""
		property string shown: ch
		property string old: ch
		property real f: 1
		onChChanged: { if (fam.still || ch === shown) { shown = ch; old = ch; f = 1; return } old = shown; shown = ch; f = 0; run.restart() }
		NumberAnimation { id: run; target: fc; property: "f"; from: 0; to: 1; duration: 600; easing.type: Easing.OutCubic }
		Leaf { cw: fc.width; chh: fc.height; upper: true; digit: fc.shown }
		Leaf { cw: fc.width; chh: fc.height; upper: false; digit: fc.f >= 1 ? fc.shown : fc.old }
		Leaf { cw: fc.width; chh: fc.height; upper: true; digit: fc.old; squeeze: fc.f < 0.5 ? 1 - 2 * fc.f : 0 }
		Leaf { cw: fc.width; chh: fc.height; upper: false; digit: fc.shown; squeeze: fc.f >= 0.5 && fc.f < 1 ? 2 * fc.f - 1 : 0 }
		Rectangle { y: fc.height / 2 - 0.75; width: fc.width; height: 1.5; color: Qt.rgba(0, 0, 0, 0.6) }
	}
	Component {
		id: fold
		Item {
			id: d
			readonly property string s: fam.digits(fam.now, false).replace(":", "")
			readonly property real cw: Math.min((width - 46) / 4, (height - 28) / 1.7)
			Repeater {
				model: 4
				FlipCard { required property int index; x: (d.width - (d.cw * 4 + 18)) / 2 + index * (d.cw + 4) + (index > 1 ? 6 : 0); y: (d.height - d.cw * 1.7) / 2; width: d.cw; height: d.cw * 1.7; ch: d.s[index] }
			}
		}
	}
	Component {
		id: sweep
		Item {
			id: d
			readonly property real dia: Math.min(width, height) - 28
			// The ring follows the seconds smoothly: one second of travel for each second.
			property real secs: fam.now.getSeconds()
			property real shownSecs: secs
			onSecsChanged: { if (fam.still || secs < shownSecs) shownSecs = secs; else glide.restart() }
			NumberAnimation { id: glide; target: d; property: "shownSecs"; to: d.secs + 1; duration: 1000 }
			Ring { anchors.centerIn: parent; width: d.dia; height: d.dia; thick: Math.max(5, d.dia * 0.055); tint: W.orange; track: Qt.rgba(1, 1, 1, 0.16); value: Math.min(60, d.shownSecs) / 60; shown: value }
			T { x: 0; y: d.height / 2 - d.dia * 0.18; width: d.width; height: d.dia * 0.3125; px: d.dia * 0.25; bold: true; align: 1; text: fam.clockNow(false) }
			T { x: 8; y: d.height / 2 + d.dia * 0.125; width: d.width - 16; height: 18; px: 12; bold: true; align: 1; color: W.orange; text: Qt.formatDate(fam.now, "ddd d") }
		}
	}
	Component {
		id: aurora
		Item {
			id: d
			readonly property string s: fam.digits(fam.now, false)
			readonly property real px: Math.min((width - 24) / fam.lineW(s, 1), height * 0.5)
			property real t: 0
			NumberAnimation on t { running: !fam.still && d.visible && WidgetData.active; from: 0; to: 360; duration: 12000; loops: Animation.Infinite }
			function hue(deg) { return Qt.hsva((((deg % 360) + 360) % 360) / 360, 0.6, 1, 1) }
			Row {
				x: (d.width - fam.lineW(d.s, d.px)) / 2; y: (d.height - d.px * 1.25) / 2 - 8
				Repeater {
					model: d.s.length
					Item {
						id: g
						required property int index
						readonly property color c: d.hue(d.t + index * 38)
						width: fam.cellW(d.s[index], d.px); height: d.px * 1.25
						// a soft glow: faint copies all round, breathing slowly
						Repeater {
							model: 8
							T { required property int index; x: -d.px * 0.3 + Math.cos(index * Math.PI / 4) * d.px * 0.05; y: Math.sin(index * Math.PI / 4) * d.px * 0.05; width: g.width + d.px * 0.6; height: g.height; px: d.px; bold: true; align: 1; elide: Text.ElideNone
								text: d.s[g.index]; color: g.c; opacity: 0.08 + 0.055 * Math.sin(d.t * Math.PI / 30 + g.index * 0.7) }
						}
						T { x: -d.px * 0.3; width: g.width + d.px * 0.6; height: g.height; px: d.px; bold: true; align: 1; elide: Text.ElideNone; text: d.s[g.index]; color: g.c }
					}
				}
			}
			T { x: 8; y: (d.height - d.px * 1.25) / 2 - 8 + d.px * 1.25 + 2; width: d.width - 16; height: 20; px: 13; bold: true; align: 1; color: W.orange; text: fam.dateLine() }
		}
	}

	// ---------- World Clock: the cities are the Clock app's ----------
	Component {
		id: world
		Item {
			id: d
			readonly property var l: WidgetData.cityNames
			T { visible: d.l.length === 0; x: 8; y: d.height / 2 - 10; width: d.width - 16; height: 20; px: 14; bold: true; align: 1; color: WidgetStore.dim; text: "No cities" }
			// medium: up to four faces side by side
			Repeater {
				model: fam.sz === 1 ? Math.min(4, d.l.length) : 0
				Item {
					required property int index
					readonly property var c: WidgetData.cityTime(d.l[index])
					readonly property real w: (d.width - 16) / Math.max(1, Math.min(4, d.l.length))
					x: 8 + w * index; width: w; height: d.height; visible: c !== null
					ClockFace { x: parent.w / 2 - 34; y: 22; width: 68; height: 68; numbers: false; secondHand: false; t: parent.c ? parent.c.t : fam.now }
					T { y: 98; width: parent.w; height: 16; px: 11.5; bold: true; align: 1; text: d.l[index] }
					T { y: 116; width: parent.w; height: 18; px: 14; align: 1; text: parent.c ? WidgetData.time(parent.c.t) : "" }
					T { y: 136; width: parent.w; height: 15; px: 10.5; align: 1; color: WidgetStore.dim; text: parent.c ? parent.c.short : "" }
				}
			}
			// small and large: rows
			Repeater {
				model: fam.sz === 1 ? 0 : Math.min(fam.sz === 0 ? 4 : 6, d.l.length)
				Item {
					required property int index
					readonly property var c: WidgetData.cityTime(d.l[index])
					readonly property bool big: fam.sz === 2
					y: (big ? 20 : 11) + index * (big ? 50 : 36); width: d.width; height: big ? 50 : 36; visible: c !== null
					ClockFace { visible: parent.big; x: 20; y: 1; width: 40; height: 40; numbers: false; secondHand: false; t: parent.c ? parent.c.t : fam.now }
					T { x: parent.big ? 72 : 14; y: parent.big ? 3 : 0; width: parent.big ? 170 : 84; height: parent.big ? 22 : 18; px: parent.big ? 16 : 12.5; bold: true; text: d.l[index] }
					T { x: parent.big ? 72 : 14; y: parent.big ? 25 : 17; width: parent.big ? 170 : 90; height: parent.big ? 17 : 13; px: parent.big ? 12 : 9.5; color: WidgetStore.dim; text: parent.c ? parent.c.off : "" }
					T { x: parent.big ? 190 : 80; y: parent.big ? 6 : 3; width: parent.big ? 134 : 72; height: parent.big ? 32 : 24; px: parent.big ? 24 : 15; align: 2; text: parent.c ? WidgetData.time(parent.c.t) : "" }
				}
			}
		}
	}
	Component {
		id: worldView
		Item {
			id: d
			readonly property var l: WidgetData.cityNames
			T { x: 28; y: 18; width: 360; height: 28; px: 17; bold: true; text: "World Clock" }
			T { visible: d.l.length === 0; x: 28; y: 250; width: 464; height: 24; px: 16; align: 1; color: WidgetStore.dim; text: "Add cities in the Clock app" }
			Repeater {
				model: Math.min(7, d.l.length)
				Rectangle {
					required property int index
					readonly property var c: WidgetData.cityTime(d.l[index])
					x: 24; y: 60 + index * 62; width: 472; height: 54; radius: 14; color: WidgetStore.faint
					ClockFace { x: 12; y: 7; width: 40; height: 40; numbers: false; secondHand: false; t: parent.c ? parent.c.t : fam.now }
					T { x: 64; y: 6; width: 220; height: 22; px: 16; bold: true; text: d.l[index] }
					T { x: 64; y: 28; width: 220; height: 18; px: 12; color: WidgetStore.dim; text: parent.c ? parent.c.off : "" }
					T { x: 280; y: 8; width: 178; height: 38; px: 26; align: 2; text: parent.c ? WidgetData.time(parent.c.t) : "" }
				}
			}
			Pill { x: 180; y: 508; width: 160; height: 34; text: "Edit in Clock"; primary: true; onClicked: { WidgetData.app("clock"); fam.close() } }
		}
	}

	// ---------- Timer and stopwatch: one of each, shared with Control Centre and the Island ----------
	readonly property bool watch: WidgetData.showWatch
	readonly property bool running: watch ? WidgetData.watchRunning : Shell.timerRunning
	readonly property real value: watch ? WidgetData.watchValue : Shell.timerSecs
	readonly property bool timeUp: !watch && Shell.timerSecs === 0
	function toggle() { if (watch) WidgetData.watchToggle(); else Shell.timerToggle() }
	function reset() { if (watch) WidgetData.watchReset(); else Shell.timerReset() }
	Component {
		id: timer
		Item {
			id: d
			readonly property real mid: fam.sz === 2 ? 150 : 74
			Ring { visible: fam.sz === 2; x: d.width / 2 - 104; y: 46; width: 208; height: 208; thick: 20; tint: W.orange
				value: fam.watch ? (WidgetData.watchValue % 60) / 60 : Shell.timerSecs / Math.max(1, WidgetData.timerLength) }
			T { x: 8; y: d.mid - 46; width: d.width - 16; height: 18; px: 12.5; bold: true; align: 1; color: W.orange; text: fam.watch ? "Stopwatch" : fam.timeUp ? "Time is up" : "Timer" }
			T { x: 0; y: d.mid - 26; width: d.width; height: 54; px: fam.sz === 0 ? 38 : 46; align: 1; text: W.mmss(fam.value, false); font.features: ({ "tnum": 1 }) }
			Pill { x: d.width / 2 - width - 5; y: d.height - 44; width: fam.sz === 0 ? 66 : 96; height: 30; text: fam.running ? "Pause" : "Start"; primary: fam.running; onClicked: fam.toggle() }
			Pill { x: d.width / 2 + 5; y: d.height - 44; width: fam.sz === 0 ? 66 : 96; height: 30; text: "Reset"; onClicked: fam.reset() }
		}
	}
	Component {
		id: timerView
		Item {
			id: d
			T { x: 28; y: 18; width: 360; height: 28; px: 17; bold: true; text: fam.watch ? "Stopwatch" : "Timer" }
			// Timer or Stopwatch
			Row {
				x: 316; y: 18; spacing: 6
				Pill { width: 80; height: 26; px: 12; text: "Timer"; tint: Qt.rgba(1, 1, 1, fam.watch ? 0.055 : 0.24); onClicked: WidgetData.showWatch = false }
				Pill { width: 92; height: 26; px: 12; text: "Stopwatch"; tint: Qt.rgba(1, 1, 1, fam.watch ? 0.24 : 0.055); onClicked: WidgetData.showWatch = true }
			}
			Ring { x: 150; y: 70; width: 220; height: 220; thick: 16; tint: W.orange
				value: fam.watch ? (WidgetData.watchValue % 60) / 60 : Shell.timerSecs / Math.max(1, WidgetData.timerLength) }
			T { x: 150; y: 150; width: 220; height: 60; px: 46; align: 1; text: W.mmss(fam.value, fam.watch); font.features: ({ "tnum": 1 }) }
			// quick lengths, when the timer is not running
			Row {
				visible: !fam.watch && !Shell.timerRunning
				x: 62; y: 312; spacing: 8
				Repeater {
					model: [1, 3, 5, 10, 15, 30]
					Pill { required property int modelData; width: 59; height: 28; px: 12; text: modelData + " min"; tint: Qt.rgba(1, 1, 1, Shell.timerSecs === modelData * 60 ? 0.24 : 0.11); onClicked: Shell.timerSecs = modelData * 60 }
				}
			}
			// laps
			Column {
				visible: fam.watch
				x: 60; y: 306; width: 400
				Repeater {
					model: WidgetData.watchLaps.slice(0, 4)
					Item { required property real modelData; required property int index; width: 400; height: 26
						T { width: 200; height: 26; px: 13; color: WidgetStore.dim; text: "Lap " + (WidgetData.watchLaps.length - index) }
						T { x: 200; width: 200; height: 26; px: 13; align: 2; text: W.mmss(modelData, true) } }
				}
			}
			// the Clock app's own timers
			Column {
				visible: !fam.watch && WidgetData.clockTimers.length > 0
				x: 24; y: 356; width: 472; spacing: 6
				Repeater {
					model: WidgetData.clockTimers.slice(0, 3)
					Rectangle { required property var modelData; width: 472; height: 38; radius: 12; color: WidgetStore.faint
						T { x: 14; width: 280; height: 38; px: 13; text: modelData.label || "Timer" }
						T { x: 300; width: 158; height: 38; px: 15; bold: true; align: 2; text: W.mmss(WidgetData.timerLeft(modelData), false) } }
				}
			}
			Row {
				x: (d.width - width) / 2; y: 508; spacing: 10
				Pill { width: 110; height: 34; text: fam.running ? "Pause" : "Start"; primary: true; onClicked: fam.toggle() }
				Pill { visible: fam.watch; width: 90; height: 34; text: "Lap"; onClicked: WidgetData.watchLap() }
				Pill { width: 90; height: 34; text: "Reset"; onClicked: fam.reset() }
				Pill { width: 110; height: 34; text: "Open Clock"; onClicked: { WidgetData.app("clock"); fam.close() } }
			}
		}
	}
}
