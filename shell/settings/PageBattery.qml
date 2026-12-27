import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"
import "../lib/BatteryLog.js" as Cells

import Quickshell.Services.UPower

// Battery: level, energy mode, the last 24 hours or 10 days, and health.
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
	// ---------- history ----------
	property int range: 0          // 0 = today, 1 = the last 10 days
	FileView {
		id: logFile
		path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/battery.json"
		printErrors: false
		watchChanges: true
		onFileChanged: reload()
	}
	readonly property var samples: {
		let log = []
		try { log = JSON.parse(logFile.text()).samples || [] } catch (e) {}
		return Cells.merge(log, facts.info.history || [])
	}
	// the slot edges of the usage chart: the hours of today, or the last ten days
	readonly property var edges: {
		const d = new Date(), out = []
		for (let i = 0; i <= (range ? 10 : 24); i++)
			out.push((range ? new Date(d.getFullYear(), d.getMonth(), d.getDate() + i - 9) : new Date(d.getFullYear(), d.getMonth(), d.getDate(), i)).getTime() / 1000)
		return out
	}
	readonly property var used: Cells.usage(samples, edges)
	readonly property var level: Cells.levels(samples, range ? Date.now() / 1000 - 864000 : edges[0], range ? 864000 : 86400, range ? 80 : 96)
	readonly property var charged: Cells.lastCharge(samples)
	function stamp(t) { return Qt.formatDateTime(new Date(t * 1000), range ? "d MMM, h AP" : "h:mm AP") }
	SetGroup {
		visible: bat.here
		SetRow {
			first: true; label: bat.charged ? "Last charged to " + bat.charged.pct + "%" : "No charge seen yet"
			detail: bat.charged ? Qt.formatDateTime(new Date(bat.charged.t * 1000), "d MMM, h:mm AP") : ""
			WSegmented {
				options: [{ label: "Last 24 Hours", value: 0 }, { label: "Last 10 Days", value: 1 }]
				value: bat.range
				onPicked: v => bat.range = v
			}
		}
	}
	SetGroup {
		title: "Battery Level"
		visible: bat.here
		SetBars {
			values: bat.level.map(s => ({ v: Math.max(0, s.v) / 100, on: s.on }))
			labels: {
				if (!bat.range) return ["12 AM", "6 AM", "12 PM", "6 PM", "12 AM"]
				const out = []
				for (let k = 10; k >= 0; k -= 2.5) out.push(Qt.formatDate(new Date(Date.now() - k * 86400000), "d MMM"))
				return out
			}
			upper: "100%"
			tint: "#8ce08c"        // charging
			rest: "#34c759"
			tip: i => {
				const s = bat.level[i], at = bat.range ? Date.now() / 1000 - 864000 + i * 10800 : bat.edges[0] + i * 900
				return bat.stamp(at) + "  " + (s.v < 0 ? "No reading" : s.v + "%" + (s.on ? " (charging)" : ""))
			}
		}
	}
	SetGroup {
		title: "Screen On Usage"
		visible: bat.here
		SetBars {
			readonly property int full: bat.range ? Math.max(2, Math.ceil(Math.max(...bat.used, 0) / 7200) * 2) * 3600 : 3600
			values: bat.used.map(v => ({ v: v / full, on: false }))
			labels: {
				if (!bat.range) return ["12 AM", "6 AM", "12 PM", "6 PM", "12 AM"]
				return bat.edges.slice(0, 10).map(t => Qt.formatDate(new Date(t * 1000), "d"))
			}
			upper: bat.range ? full / 3600 + "h" : "60m"
			tip: i => Qt.formatDateTime(new Date(bat.edges[i] * 1000), bat.range ? "ddd d MMM" : "h AP") + "  " + bat.span(bat.used[i] || 0)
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
