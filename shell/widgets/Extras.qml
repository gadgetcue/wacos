import QtQuick
import QtQuick.Shapes
import ".."
import "../lib/Widgets.js" as W

// Small faces the Dynamic Island asks for: Sun, Moon, Countdown, Year, Month and Storage. They are not in the
// widget gallery (MacDock has no such widgets), but they are drawn like the rest and work at every size.
Family {
	id: fam
	tiles: ({ sun: sun, moonphase: moon, countdown: countdown, yearprogress: year, month: month, storage: storage })
	readonly property date now: WidgetData.now

	// ---------- Sun: today's rise and set, with the sun on its arc ----------
	readonly property var w: WidgetData.weather
	function mins(iso) { return parseInt(String(iso).slice(11, 13)) * 60 + parseInt(String(iso).slice(14, 16)) }
	readonly property real rise: w && w.daily && w.daily.sunrise ? mins(w.daily.sunrise[0]) : 6 * 60
	readonly property real set: w && w.daily && w.daily.sunset ? mins(w.daily.sunset[0]) : 18 * 60
	readonly property real nowMin: now.getHours() * 60 + now.getMinutes()
	readonly property real dayPart: Math.max(0, Math.min(1, (nowMin - rise) / Math.max(1, set - rise)))
	function hm(m) { const h = Math.floor(m / 60), mm = W.pad(Math.round(m % 60)); return WidgetData.h24 ? W.pad(h) + ":" + mm : (h % 12 === 0 ? 12 : h % 12) + ":" + mm + (h < 12 ? " AM" : " PM") }
	Component {
		id: sun
		Item {
			id: d
			readonly property real aw: d.width - 44
			readonly property real ah: Math.min(d.height * 0.42, aw / 2)
			readonly property real base: fam.sz === 2 ? 190 : 100
			readonly property bool up: fam.nowMin >= fam.rise && fam.nowMin <= fam.set
			Head { text: d.up ? "Sunset " + fam.hm(fam.set) : "Sunrise " + fam.hm(fam.rise); color: W.orange }
			Shape {
				x: 22; y: d.base - d.ah; width: d.aw; height: d.ah + 2; preferredRendererType: Shape.CurveRenderer
				ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.3); strokeWidth: 1.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; startX: 0; startY: d.ah
					PathArc { x: d.aw; y: d.ah; radiusX: d.aw / 2; radiusY: d.ah } }
			}
			Rectangle { x: 16; y: d.base; width: d.width - 32; height: 1; color: WidgetStore.hair }
			Rectangle { visible: d.up; width: 16; height: 16; radius: 8; color: W.yellow
				x: 22 + d.aw / 2 - Math.cos(fam.dayPart * Math.PI) * d.aw / 2 - 8; y: d.base - Math.sin(fam.dayPart * Math.PI) * d.ah - 8 }
			T { x: 16; y: d.base + 6; width: 100; height: 16; px: 11; color: WidgetStore.dim; text: fam.hm(fam.rise) }
			T { x: d.width - 116; y: d.base + 6; width: 100; height: 16; px: 11; align: 2; color: WidgetStore.dim; text: fam.hm(fam.set) }
			T { visible: fam.sz === 2; x: 16; y: d.base + 44; width: d.width - 32; height: 24; px: 17; bold: true; align: 1; text: W.span((fam.set - fam.rise) * 60) + " of daylight" }
			T { visible: !fam.w; x: 16; y: d.height - 26; width: d.width - 32; height: 14; px: 10; align: 1; color: WidgetStore.dim; text: "Approximate times" }
		}
	}

	// ---------- Moon ----------
	readonly property real moonAge: { const syn = 29.530588853, d = (now.getTime() / 86400000 - 10962.76) % syn; return (d < 0 ? d + syn : d) / syn } // 0 new, 0.5 full
	readonly property real moonLit: (1 - Math.cos(moonAge * 2 * Math.PI)) / 2
	readonly property string moonName: { const p = moonAge; return p < 0.03 || p > 0.97 ? "New Moon" : p < 0.22 ? "Waxing Crescent" : p < 0.28 ? "First Quarter" : p < 0.47 ? "Waxing Gibbous" : p < 0.53 ? "Full Moon" : p < 0.72 ? "Waning Gibbous" : p < 0.78 ? "Last Quarter" : "Waning Crescent" }
	function moonPath(r) {
		const p = moonAge, rx = Math.max(0.01, Math.abs(Math.cos(p * 2 * Math.PI)) * r), wax = p < 0.5, half = fam.moonLit > 0.5
		// the lit half's outer edge, then back along the line between light and dark
		return "M" + r + " 0A" + r + " " + r + " 0 0 " + (wax ? 1 : 0) + " " + r + " " + 2 * r + "A" + rx + " " + r + " 0 0 " + (wax === half ? 1 : 0) + " " + r + " 0Z"
	}
	Component {
		id: moon
		Item {
			id: d
			readonly property real r: fam.sz === 2 ? 84 : fam.sz === 1 ? 56 : 44
			Rectangle { x: fam.sz === 1 ? 20 : (d.width - 2 * d.r) / 2; y: fam.sz === 1 ? (d.height - 2 * d.r) / 2 : fam.sz === 2 ? 40 : 18; width: 2 * d.r; height: 2 * d.r; radius: d.r; color: "#2b2f3a"
				Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
					ShapePath { strokeColor: "transparent"; fillColor: "#e9e6d8"; PathSvg { path: fam.moonPath(d.r) } } } }
			T { x: fam.sz === 1 ? 150 : 8; y: fam.sz === 1 ? 54 : fam.sz === 2 ? 228 : 110; width: d.width - x - 8; height: 20; px: fam.sz === 0 ? 12.5 : 16; bold: true; align: fam.sz === 1 ? 0 : 1; text: fam.moonName }
			T { x: fam.sz === 1 ? 150 : 8; y: fam.sz === 1 ? 76 : fam.sz === 2 ? 252 : 128; width: d.width - x - 8; height: 16; px: 11.5; align: fam.sz === 1 ? 0 : 1; color: WidgetStore.dim; text: Math.round(fam.moonLit * 100) + "% lit" }
		}
	}

	// ---------- Countdown: "Name|yyyy-MM-dd" is the widget's own text; without it, the New Year ----------
	readonly property var target: {
		const p = conf.split("|"), t = p[1] ? new Date(p[1] + "T00:00:00") : null
		return t && !isNaN(t.getTime()) ? { name: p[0] || "Countdown", at: t } : { name: "New Year", at: new Date(now.getFullYear() + 1, 0, 1) }
	}
	readonly property int daysLeft: Math.ceil((target.at.getTime() - new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()) / 86400000)
	Component {
		id: countdown
		Item {
			id: d
			Head { text: fam.target.name; color: W.pink }
			T { x: 8; y: d.height / 2 - (fam.sz === 2 ? 70 : 40); width: d.width - 16; height: fam.sz === 2 ? 110 : 68; px: fam.sz === 2 ? 96 : 58; bold: true; align: 1; text: Math.abs(fam.daysLeft) }
			T { x: 8; y: d.height / 2 + (fam.sz === 2 ? 44 : 30); width: d.width - 16; height: 18; px: 12.5; align: 1; color: WidgetStore.dim; text: fam.daysLeft === 0 ? "Today" : (Math.abs(fam.daysLeft) === 1 ? "day " : "days ") + (fam.daysLeft > 0 ? "to go" : "ago") }
			T { x: 8; y: d.height - 30; width: d.width - 16; height: 16; px: 11; align: 1; color: WidgetStore.dim; text: Qt.formatDate(fam.target.at, "ddd d MMM yyyy") }
		}
	}

	// ---------- Year: how much of it has passed ----------
	readonly property int yearDays: (new Date(now.getFullYear() + 1, 0, 1) - new Date(now.getFullYear(), 0, 1)) / 86400000
	readonly property int yearDay: Math.floor((now - new Date(now.getFullYear(), 0, 1)) / 86400000) + 1
	Component {
		id: year
		Item {
			id: d
			Head { text: fam.now.getFullYear(); color: W.teal }
			T { x: 16; y: 34; width: d.width - 32; height: 46; px: 38; bold: true; text: Math.floor(fam.yearDay / fam.yearDays * 100) + "%" }
			T { x: 16; y: 80; width: d.width - 32; height: 16; px: 11.5; color: WidgetStore.dim; text: "Day " + fam.yearDay + " of " + fam.yearDays + ", " + (fam.yearDays - fam.yearDay) + " left" }
			Bar { visible: fam.sz !== 2; x: 16; y: d.height - 40; width: d.width - 32; height: 8; value: fam.yearDay / fam.yearDays; tint: W.teal }
			// large: a dot for each week
			Grid {
				visible: fam.sz === 2; x: 20; y: 120; columns: 13; spacing: 7
				Repeater { model: fam.sz === 2 ? 52 : 0; Rectangle { required property int index; width: 17; height: 17; radius: 8.5; color: index < Math.floor(fam.yearDay / 7) ? W.teal : index === Math.floor(fam.yearDay / 7) ? Qt.alpha(W.teal, 0.55) : Qt.rgba(1, 1, 1, 0.13) } }
			}
		}
	}

	// ---------- Month ----------
	Component {
		id: month
		Item {
			id: d
			readonly property int lead: new Date(fam.now.getFullYear(), fam.now.getMonth(), 1).getDay()
			readonly property int count: new Date(fam.now.getFullYear(), fam.now.getMonth() + 1, 0).getDate()
			readonly property real gx: fam.sz === 1 ? 172 : 12
			readonly property real gy: fam.sz === 1 ? 12 : 32
			readonly property real cw: ((fam.sz === 1 ? 158 : d.width - 24)) / 7
			readonly property real rh: (d.height - gy - 10) / 7
			T { visible: fam.sz !== 1; x: 16; y: 10; width: d.width - 32; height: 18; px: 12; bold: true; color: W.red; text: W.months[fam.now.getMonth()].toUpperCase() }
			T { visible: fam.sz === 1; x: 16; y: 14; width: 150; height: 16; px: 12; bold: true; color: W.red; text: W.months[fam.now.getMonth()].toUpperCase() }
			T { visible: fam.sz === 1; x: 14; y: 30; width: 150; height: 60; px: 50; text: fam.now.getDate() }
			T { visible: fam.sz === 1; x: 16; y: 92; width: 150; height: 18; px: 13; color: WidgetStore.dim; text: W.days[fam.now.getDay()] }
			Repeater { model: 7; T { required property int index; x: d.gx + index * d.cw; y: d.gy; width: d.cw; height: d.rh; px: fam.sz === 2 ? 12 : 9.5; bold: true; align: 1; color: WidgetStore.dim; text: "SMTWTFS"[index] } }
			Repeater {
				model: d.count
				Item {
					required property int index
					readonly property bool today: index + 1 === fam.now.getDate()
					x: d.gx + ((d.lead + index) % 7) * d.cw; y: d.gy + (1 + Math.floor((d.lead + index) / 7)) * d.rh; width: d.cw; height: d.rh
					Rectangle { visible: parent.today; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 1; height: width; radius: width / 2; color: W.red }
					T { anchors.fill: parent; px: fam.sz === 2 ? 14 : 10.5; bold: parent.today; align: 1; text: index + 1 }
				}
			}
		}
	}

	// ---------- Storage ----------
	Component {
		id: storage
		Item {
			id: d
			readonly property var dr: WidgetData.drives.length > 0 ? WidgetData.drives[0] : null
			readonly property real used: dr ? 1 - dr.free / dr.total : 0
			readonly property real r: fam.sz === 2 ? 150 : 84
			Head { text: "Storage" }
			Ring { x: fam.sz === 1 ? 20 : (d.width - d.r) / 2; y: fam.sz === 2 ? 48 : 38; width: d.r; height: d.r; value: d.used; tint: d.used > 0.9 ? W.red : W.blue; label: Math.round(d.used * 100) + "%" }
			T { x: fam.sz === 1 ? 124 : 8; y: fam.sz === 2 ? 214 : fam.sz === 1 ? 58 : 126; width: d.width - x - 8; height: 18; px: fam.sz === 0 ? 11.5 : 15; bold: fam.sz !== 0; align: fam.sz === 1 ? 0 : 1; text: d.dr ? W.gb(d.dr.free) + " free" : "" }
			T { visible: fam.sz !== 0; x: fam.sz === 1 ? 124 : 8; y: fam.sz === 2 ? 236 : 80; width: d.width - x - 8; height: 16; px: 11.5; align: fam.sz === 1 ? 0 : 1; color: WidgetStore.dim; text: d.dr ? "of " + W.gb(d.dr.total) + " on " + d.dr.name : "" }
			Column {
				visible: fam.sz === 2; x: 24; y: 270; width: d.width - 48; spacing: 6
				Repeater { model: fam.sz === 2 ? WidgetData.drives.slice(1, 3) : []
					Item { required property var modelData; width: parent.width; height: 24
						T { width: parent.width / 2; height: 14; px: 11; text: modelData.name }
						T { x: parent.width / 2; width: parent.width / 2; height: 14; px: 11; align: 2; color: WidgetStore.dim; text: W.gb(modelData.free) + " free" }
						Bar { y: 17; width: parent.width; height: 4; value: 1 - modelData.free / modelData.total } } }
			}
		}
	}
}
