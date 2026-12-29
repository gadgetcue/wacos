import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

import Quickshell.Services.UPower

// Battery: level, the last 24 hours, energy mode and health.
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
	SetGroup {
		title: "Last 24 Hours"
		visible: (facts.info.history || []).length > 1
		SetBars {
			// the level at the end of every half hour; green while charging
			values: {
				const h = facts.info.history || [], out = [], now = Date.now() / 1000
				let i = 0, last = null
				for (let k = 47; k >= 0; k--) { const end = now - k * 1800; while (i < h.length && h[i][0] <= end) last = h[i++]; out.push(last ? { v: last[1] / 100, on: last[2] } : { v: 0, on: false }) }
				return out
			}
			labels: { const out = []; for (let k = 24; k >= 0; k -= 6) out.push(Qt.formatTime(new Date(Date.now() - k * 3600000), "h AP")); return out }
			upper: "100%"
			tint: "#34c759"
			rest: Theme.accent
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
