import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

import "../lib/ScreenTime.js" as Use

// Screen Time: how long the screen and each app were used, and limits for apps.
ColumnLayout {
	id: tp
	property var win
	spacing: 0
	property var days: ({})
	property bool week: false
	property int back: 0          // days before today
	readonly property var date: { const d = new Date(); d.setDate(d.getDate() - back); return d }
	readonly property var day: days[Use.key(date)] || null
	readonly property var last7: { const out = []; for (let i = 6; i >= 0; i--) { const d = new Date(); d.setDate(d.getDate() - i); out.push({ d: d, s: Use.total(days[Use.key(d)]) }) } return out }
	readonly property var limits: Prefs.opt("time-limits", {}) || {}
	readonly property var used: {
		if (!week) return Use.apps(day)
		const sum = {}
		for (const l of last7) for (const a of Use.apps(days[Use.key(l.d)])) { if (!sum[a.id]) sum[a.id] = { id: a.id, name: a.name, s: 0 }; sum[a.id].s += a.s }
		return Object.values(sum).sort((a, b) => b.s - a.s)
	}
	readonly property real all: week ? last7.reduce((a, l) => a + l.s, 0) : Use.total(day)
	function limit(id, m) { const l = Object.assign({}, limits); if (Number(m)) l[id] = Number(m); else delete l[id]; Prefs.setOpt("time-limits", l) }
	FileView {
		path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/screentime.json"
		printErrors: false; watchChanges: true
		onFileChanged: reload()
		onLoaded: { try { tp.days = JSON.parse(text()).days || {} } catch (e) {} }
	}
	SetGroup {
		SetRow {
			first: true; label: "Count screen time"; detail: "Kept on this computer for four weeks. Pauses while nobody touches the computer."
			WSwitch { on: Prefs.opt("time-on", true) !== false; onToggled: v => Prefs.setOpt("time-on", v) }
		}
	}
	SetGroup {
		SetRow {
			first: true
			label: Use.text(tp.all)
			detail: tp.week ? "In the last 7 days, " + Use.text(tp.all / 7) + " a day" : tp.back === 0 ? "Today" : Qt.formatDate(tp.date, "dddd, d MMMM")
			WButton { visible: !tp.week; text: "Previous Day"; enabled: tp.back < 27; onClicked: tp.back++ }
			WButton { visible: !tp.week; text: "Next Day"; enabled: tp.back > 0; onClicked: tp.back-- }
			WSegmented { options: [{ label: "Day", value: false }, { label: "Week", value: true }]; value: tp.week; onPicked: v => { tp.week = v; tp.back = 0 } }
		}
		SetBars {
			readonly property real most: tp.week ? Math.max(3600, ...tp.last7.map(l => l.s)) : 3600
			readonly property real step: Math.ceil(most / 3600)
			values: tp.week ? tp.last7.map(l => ({ v: l.s / (step * 3600), on: true })) : (tp.day ? tp.day.hours : Array(24).fill(0)).map(s => ({ v: s / 3600, on: true }))
			labels: tp.week ? tp.last7.map(l => Qt.formatDate(l.d, "ddd")) : ["12 AM", "6 AM", "12 PM", "6 PM", "12 AM"]
			upper: tp.week ? step + " h" : "60 min"
			tip: i => tp.week ? Qt.formatDate(tp.last7[i].d, "dddd") + ": " + Use.text(tp.last7[i].s) : Qt.formatTime(new Date(2026, 0, 1, i), "h AP") + ": " + Use.text(tp.day ? tp.day.hours[i] : 0)
		}
	}
	SetGroup {
		title: "Apps"
		note: "When an app reaches its limit, it is put away and a message offers to ignore the limit for the day."
		Repeater {
			model: tp.used.slice(0, 20)
			SetRow {
				id: ar
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				value: Use.text(modelData.s)
				WPopUp {
					options: [[0, "No limit"], [15, "15 min a day"], [30, "30 min a day"], [60, "1 h a day"], [90, "1 h 30 min a day"], [120, "2 h a day"], [180, "3 h a day"], [240, "4 h a day"]]
					value: tp.limits[ar.modelData.id] || 0
					onPicked: v => tp.limit(ar.modelData.id, v)
				}
			}
		}
		SetRow { visible: tp.used.length === 0; first: true; label: "Nothing has been counted yet" }
	}
}
