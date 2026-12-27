import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"
import "../lib/ScreenTime.js" as Use

import Quickshell.Services.UPower

// Battery: level, energy mode, the history of level and screen use, and health.
ColumnLayout {
	id: bat
	property var win
	spacing: 0
	readonly property var dev: UPower.displayDevice
	readonly property bool here: dev !== null && dev.isLaptopBattery
	SetData { id: facts; topic: "battery"; every: 60000 }
	function span(s) { const m = Math.round(s / 60); return m < 60 ? m + " min" : Math.floor(m / 60) + " h " + (m % 60) + " min" }
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Battery level"
			value: bat.here ? Math.round(bat.dev.percentage * 100) + "%" : "No battery"
		}
		SetRow { label: "Power source"; value: UPower.onBattery ? "Battery" : "Power adapter" }
		SetRow {
			visible: bat.here && (UPower.onBattery ? bat.dev.timeToEmpty : bat.dev.timeToFull) > 0
			label: UPower.onBattery ? "Time remaining" : "Time until full"
			value: visible ? bat.span(UPower.onBattery ? bat.dev.timeToEmpty : bat.dev.timeToFull) : ""
		}
	}
	SetGroup {
		title: "Energy Mode"
		SetRow {
			first: true; label: "Mode"
			detail: "Low Power makes the battery last longer. High Power gives the best speed."
			WSegmented {
				options: PowerProfiles.hasPerformanceProfile
					? [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }, { label: "High Power", value: PowerProfile.Performance }]
					: [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }]
				value: PowerProfiles.profile
				onPicked: v => PowerProfiles.profile = v
			}
		}
	}
	// The history, laid out as MacDock's Battery page: the last 24 hours or 10 days.
	property int range: 0
	property var logged: []      // [time, percent, charging] from the menu bar's five-minute log
	property var used: ({})      // Screen Time's record
	readonly property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/"
	FileView {
		path: bat.folder + "battery-log.txt"; printErrors: false; watchChanges: true
		onFileChanged: reload()
		onLoaded: bat.logged = text().split("\n").map(l => l.split(" ")).filter(f => f.length === 3).map(f => [Number(f[0]), Number(f[1]), f[2] === "1"])
	}
	FileView {
		path: bat.folder + "screentime.json"; printErrors: false; watchChanges: true
		onFileChanged: reload()
		onLoaded: { try { bat.used = JSON.parse(text()).days || {} } catch (e) {} }
	}
	// UPower's own last day fills in what the log has not seen yet.
	readonly property var readings: logged.concat(facts.info.history || []).sort((a, b) => a[0] - b[0])
	readonly property real start: { readings; return range === 0 ? new Date().setHours(0, 0, 0, 0) / 1000 : Date.now() / 1000 - 10 * 86400 }
	readonly property int slots: range === 0 ? 96 : 80
	readonly property real step: (range === 0 ? 86400 : 10 * 86400) / slots
	readonly property var levels: {
		const out = []
		for (let i = 0; i < slots; i++) out.push({ v: 0, on: false, pct: -1 })
		for (const r of readings) {
			const k = Math.floor((r[0] - start) / step)
			if (k >= 0 && k < slots) out[k] = { v: r[1] / 100, on: r[2], pct: r[1] }
		}
		return out
	}
	function daysAgo(n) { const d = new Date(); d.setDate(d.getDate() - n); return d }
	readonly property var usage: {        // seconds in each hour of today, or in each of the last ten days
		if (range === 0) return (used[Use.key(new Date())] || { hours: Array(24).fill(0) }).hours
		const out = []
		for (let i = 9; i >= 0; i--) out.push(Use.total(used[Use.key(daysAgo(i))]))
		return out
	}
	readonly property int most: range === 0 ? 3600 : Math.ceil(Math.max(7200, ...usage) / 7200) * 7200
	// The level reached by the latest charge, and when it was last seen charging.
	readonly property var charged: {
		const r = readings
		for (let i = r.length - 1; i >= 0; i--) if (r[i][2] || (i + 1 < r.length && r[i + 1][2])) return r[i]
		return null
	}
	function dayName(t) {
		const d = new Date(t * 1000).toDateString()
		return d === new Date().toDateString() ? "Today" : d === daysAgo(1).toDateString() ? "Yesterday" : Qt.formatDate(new Date(t * 1000), "d MMM")
	}
	WSegmented {
		Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 16
		visible: bat.here
		options: [{ label: "Last 24 Hours", value: 0 }, { label: "Last 10 Days", value: 1 }]
		value: bat.range
		onPicked: v => bat.range = v
	}
	SetGroup {
		visible: bat.here
		SetRow {
			first: true
			label: bat.charged ? "Last charged to " + bat.charged[1] + "%" : "No charge seen yet"
			value: bat.charged ? bat.dayName(bat.charged[0]) + ", " + Qt.formatTime(new Date(bat.charged[0] * 1000), "h:mm AP") : ""
		}
	}
	SetGroup {
		title: "Battery Level"
		visible: bat.here
		SetBars {
			values: bat.levels
			labels: bat.range === 0 ? ["12 AM", "6 AM", "12 PM", "6 PM", "12 AM"] : [9, 6, 3, 0].map(n => Qt.formatDate(bat.daysAgo(n), "d MMM"))
			upper: "100%"
			tint: "#78e078"
			rest: "#30be46"
			tip: i => {
				const at = new Date((bat.start + i * bat.step) * 1000), r = bat.levels[i]
				const when = bat.range === 0 ? Qt.formatTime(at, "h:mm AP") : Qt.formatDateTime(at, "d MMM, h AP")
				return when + "  -  " + (!r || r.pct < 0 ? "no reading" : r.pct + "%" + (r.on ? " (charging)" : ""))
			}
		}
	}
	SetGroup {
		title: "Screen On Usage"
		visible: bat.here
		SetBars {
			values: bat.usage.map(s => ({ v: s / bat.most, on: false }))
			labels: bat.range === 0 ? ["12 AM", "6 AM", "12 PM", "6 PM", "12 AM"] : [9, 6, 3, 0].map(n => Qt.formatDate(bat.daysAgo(n), "d MMM"))
			upper: bat.range === 0 ? "60m" : (bat.most / 3600) + "h"
			tip: i => (bat.range === 0 ? Qt.formatTime(new Date(new Date().setHours(i, 0, 0, 0)), "h AP") : Qt.formatDate(bat.daysAgo(9 - i), "ddd d MMM")) + "  -  " + Use.text(bat.usage[i] || 0)
		}
	}
	SetGroup {
		title: "Battery Health"
		visible: facts.info.present === true
		SetRow { first: true; label: "Condition"; value: facts.info.condition || "Unknown" }
		SetRow { visible: facts.info.health > 0; label: "Maximum capacity"; detail: "Compared with when it was new."; value: (facts.info.health || 0) + "%" }
		SetRow { visible: facts.info.cycles > 0; label: "Cycle count"; value: String(facts.info.cycles || 0) }
		SetRow { visible: facts.info.full > 0; label: "Full charge"; value: facts.info.full ? facts.info.full.toFixed(1) + " " + facts.info.unit + " of " + facts.info.design.toFixed(1) + " " + facts.info.unit : "" }
		SetRow { visible: !!facts.info.maker || !!facts.info.model; label: "Battery"; value: ((facts.info.maker || "") + " " + (facts.info.model || "")).trim() }
	}
}
