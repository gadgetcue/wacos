import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Screen Time, AI Usage and the Activity rings. Everything is counted on this computer by the desktop itself.
Family {
	id: fam
	tiles: ({ screentime: screentime, aiusage: aiusage, activity: activity })
	views: ({ screentime: screenView })
	readonly property var day: WidgetData.today
	readonly property var tints: [W.blue, W.teal, W.orange, W.purple, W.pink, W.green, W.yellow, W.indigo]
	function time(s) { return s < 60 ? (s > 0 ? "under 1m" : "0m") : W.span(s) }

	// Bars for the hours of a day.
	component HourBars: Item {
		id: hb
		property var hours: []
		property color tint: W.blue
		readonly property real peak: Math.max(60, Math.max.apply(null, hours.length > 0 ? hours : [0]))
		Repeater {
			model: 24
			Rectangle {
				required property int index
				readonly property real v: (hb.hours[index] || 0) / hb.peak
				x: index * hb.width / 24 + 1; width: hb.width / 24 - 2; radius: Math.min(2, width / 2)
				height: Math.max(2, v * (hb.height - 14)); y: hb.height - 14 - height
				color: v > 0 ? hb.tint : Qt.rgba(1, 1, 1, 0.14)
			}
		}
		Repeater {
			model: [0, 6, 12, 18]
			T { required property int modelData; x: modelData * hb.width / 24; y: hb.height - 12; width: 40; height: 12; px: 9.5; color: WidgetStore.dim; text: WidgetData.h24 ? W.pad(modelData) : modelData === 0 ? "12AM" : modelData === 12 ? "12PM" : modelData % 12 + (modelData < 12 ? "AM" : "PM") }
		}
	}
	// One app with its share of the time.
	component Share: Item {
		id: sh
		property string name: ""
		property real secs: 0
		property real of: 1
		property color tint: W.blue
		height: 26
		T { width: parent.width - 70; height: 15; px: 12; text: sh.name }
		T { x: parent.width - 70; width: 70; height: 15; px: 11.5; align: 2; color: WidgetStore.dim; text: fam.time(sh.secs) }
		Bar { y: 18; width: parent.width; height: 4; value: sh.secs / Math.max(1, sh.of); tint: sh.tint }
	}

	// ---------- Screen Time ----------
	Component {
		id: screentime
		Item {
			id: d
			Head { text: "Screen Time" }
			Empty { visible: !WidgetData.screenOn; y: (d.height - 54) / 2 + 8; text: "Turned off in Settings" }
			Item {
				visible: WidgetData.screenOn
				anchors.fill: parent
				T { x: 16; y: 32; width: d.width - 32; height: 34; px: 28; bold: true; text: fam.time(fam.day.total) }
				T { visible: fam.sz !== 1; x: 16; y: 64; width: d.width - 32; height: 15; px: 11; color: WidgetStore.dim; text: "Today" }
				HourBars { x: fam.sz === 1 ? 172 : 16; y: fam.sz === 1 ? 20 : 84; width: fam.sz === 1 ? 156 : d.width - 32; height: fam.sz === 2 ? 90 : fam.sz === 1 ? 60 : 62; hours: fam.day.hours }
				Column {
					visible: fam.sz !== 0
					x: 16; y: fam.sz === 1 ? 72 : 188; width: fam.sz === 1 ? 140 : d.width - 32; spacing: 3
					Repeater { model: fam.day.apps.slice(0, fam.sz === 1 ? 3 : 5); Share { required property var modelData; required property int index; width: parent.width; name: modelData.name; secs: modelData.secs; of: fam.day.apps[0].secs; tint: fam.tints[index % 8] } }
				}
				T { visible: fam.sz === 1 && fam.day.apps.length > 0; x: 172; y: 92; width: 156; height: 50; px: 11; color: WidgetStore.dim; wrapMode: Text.Wrap; verticalAlignment: Text.AlignTop; text: "Most used: " + (fam.day.apps.length > 0 ? fam.day.apps[0].name : "") }
			}
		}
	}
	Component {
		id: screenView
		Item {
			id: v
			property int back: 0
			readonly property var shown: WidgetData.screenDay(back)
			readonly property var week: { const o = []; for (let k = 6; k >= 0; k--) o.push(WidgetData.screenDay(k).total); return o }
			readonly property real weekPeak: Math.max(3600, Math.max.apply(null, week))
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Screen Time" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: v.back === 0 ? "Today" : v.back === 1 ? "Yesterday" : Qt.formatDate(new Date(WidgetData.now.getFullYear(), WidgetData.now.getMonth(), WidgetData.now.getDate() - v.back), "dddd, d MMMM") }
			T { x: v.width - 224; y: 22; width: 200; height: 40; px: 32; bold: true; align: 2; text: fam.time(v.shown.total) }
			// the week: click a day
			Repeater {
				model: 7
				Item {
					required property int index
					readonly property int ago: 6 - index
					x: 24 + index * (v.width - 48) / 7; y: 84; width: (v.width - 48) / 7; height: 104
					Rectangle { x: 8; width: parent.width - 16; radius: 6; height: Math.max(3, 78 * v.week[index] / v.weekPeak); y: 80 - height; color: ago === v.back ? W.blue : Qt.rgba(1, 1, 1, 0.22) }
					T { y: 86; width: parent.width; height: 16; px: 11; align: 1; bold: ago === v.back; color: ago === v.back ? WidgetStore.ink : WidgetStore.dim; text: W.days[new Date(WidgetData.now.getFullYear(), WidgetData.now.getMonth(), WidgetData.now.getDate() - ago).getDay()].slice(0, 3) }
					MouseArea { anchors.fill: parent; onClicked: v.back = ago }
				}
			}
			HourBars { x: 24; y: 200; width: v.width - 48; height: 76; hours: v.shown.hours }
			ListView {
				x: 24; y: 290; width: v.width - 48; height: v.height - 290 - 16; clip: true; spacing: 6
				model: v.shown.apps
				delegate: Share { required property var modelData; required property int index; width: ListView.view.width; height: 30; name: modelData.name; secs: modelData.secs; of: v.shown.apps[0].secs; tint: fam.tints[index % 8] }
			}
			Empty { visible: v.shown.apps.length === 0; y: 340; text: "Nothing counted on this day" }
		}
	}

	// ---------- AI Usage ----------
	Component {
		id: aiusage
		Item {
			id: d
			Head { text: "AI Usage"; color: W.purple }
			T { x: 16; y: 32; width: d.width - 32; height: 34; px: 28; bold: true; text: fam.time(fam.day.aiTotal) }
			T { x: 16; y: 64; width: d.width - 32; height: 15; px: 11; color: WidgetStore.dim; text: fam.sz === 0 ? "Today" : "Today, in the window in front" }
			Column {
				x: 16; y: 86; width: d.width - 32; spacing: fam.sz === 2 ? 8 : 4
				Repeater { model: fam.day.ai.slice(0, fam.sz === 2 ? 7 : 2); Share { required property var modelData; required property int index; width: parent.width; name: modelData.name; secs: modelData.secs; of: fam.day.ai[0].secs; tint: fam.tints[(index + 3) % 8] } }
			}
			Empty { visible: fam.day.ai.length === 0; y: fam.sz === 2 ? 150 : 84; height: 60; text: fam.sz === 0 ? "No AI apps used today" : "Time in Claude, ChatGPT, Gemini and other AI apps is counted here" }
		}
	}

	// ---------- Activity: three rings ----------
	readonly property real screenGoal: 8 * 3600
	readonly property int activeHours: day.hours.filter(s => s >= 300).length
	readonly property int tasksAll: WidgetData.doneToday + WidgetData.openReminders.length
	Component {
		id: activity
		Item {
			id: d
			readonly property real r: fam.sz === 2 ? 190 : 126
			readonly property real cx: fam.sz === 1 ? 16 : (d.width - r) / 2
			readonly property real cy: fam.sz === 2 ? 22 : (d.height - r) / 2
			readonly property real band: r * 0.105
			Ring { x: d.cx; y: d.cy; width: d.r; height: d.r; thick: d.band; tint: "#fa114f"; value: fam.day.total / fam.screenGoal }
			Ring { x: d.cx + d.band * 1.15; y: d.cy + d.band * 1.15; width: d.r - d.band * 2.3; height: width; thick: d.band; tint: "#a6ff00"; value: fam.activeHours / 12 }
			Ring { x: d.cx + d.band * 2.3; y: d.cy + d.band * 2.3; width: d.r - d.band * 4.6; height: width; thick: d.band; tint: "#00fff6"; value: fam.tasksAll > 0 ? WidgetData.doneToday / fam.tasksAll : 0 }
			Column {
				visible: fam.sz !== 0
				x: fam.sz === 1 ? 164 : 24; y: fam.sz === 1 ? 22 : 232; width: fam.sz === 1 ? 164 : d.width - 48; spacing: fam.sz === 1 ? 4 : 2
				Repeater {
					model: [
						{ name: "Screen time", value: fam.time(fam.day.total) + " of 8h", tint: "#fa114f" },
						{ name: "Active hours", value: fam.activeHours + " of 12", tint: "#a6ff00" },
						{ name: "Reminders", value: WidgetData.doneToday + " of " + fam.tasksAll + " done", tint: "#00fff6" }
					]
					Item {
						required property var modelData
						width: parent.width; height: fam.sz === 1 ? 36 : 30
						T { width: parent.width; height: 15; px: 11; bold: true; color: modelData.tint; text: modelData.name; visible: fam.sz === 1 }
						T { y: 15; width: parent.width; height: 20; px: 15; bold: true; text: modelData.value; visible: fam.sz === 1 }
						T { visible: fam.sz === 2; width: 130; height: 30; px: 13; bold: true; color: modelData.tint; text: modelData.name }
						T { visible: fam.sz === 2; x: 130; width: parent.width - 130; height: 30; px: 13; align: 2; text: modelData.value }
					}
				}
			}
		}
	}
}
