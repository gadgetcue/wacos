pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// What the battery item and its menu share: the laptop's charging modes (Conservation Mode and Rapid Charge,
// where the kernel offers them), Extreme Saver, and the phone's battery.
Singleton {
	id: root
	readonly property var dev: UPower.displayDevice
	readonly property bool here: !!dev && dev.isLaptopBattery
	readonly property bool charging: here && dev.state === UPowerDeviceState.Charging

	// ---------- Charging modes ----------
	property string mode: ""          // "Standard", "Long_Life" (Conservation), "Fast" (Rapid Charge); "" = not offered
	property bool canConserve: false
	property bool canRapid: false
	property string file: ""          // the sysfs file the mode is written to
	readonly property bool conserving: mode === "Long_Life"
	readonly property bool rapid: mode === "Fast"

	function refresh() { if (!read.running) read.running = true }
	function setMode(want) {
		if (!file) return
		const old = file.endsWith("conservation_mode")
		mode = want                   // shown at once; the read after the change corrects it
		write.command = ["sh", "-c", "echo \"$1\" > \"$2\"", "sh", old ? (want === "Long_Life" ? "1" : "0") : want, file]
		write.running = true
	}
	Process {
		id: read
		// Kernels before 6.17 only have the Lenovo driver's own conservation_mode switch.
		command: ["sh", "-c", "for f in /sys/class/power_supply/BAT*/charge_types /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode; do [ -r \"$f\" ] && { echo \"$f\"; cat \"$f\"; exit; }; done"]
		stdout: StdioCollector {
			onStreamFinished: {
				const l = text.trim().split("\n")
				root.file = l.length > 1 ? l[0] : ""
				if (!root.file) { root.mode = ""; root.canConserve = false; root.canRapid = false; return }
				if (root.file.endsWith("conservation_mode")) {
					root.canConserve = true; root.canRapid = false
					root.mode = l[1] === "1" ? "Long_Life" : "Standard"
				} else {
					root.canConserve = l[1].indexOf("Long_Life") >= 0
					root.canRapid = l[1].indexOf("Fast") >= 0
					root.mode = (l[1].match(/\[([^\]]+)\]/) || ["", "Standard"])[1]
				}
			}
		}
	}
	Process { id: write; onExited: root.refresh() }
	Component.onCompleted: refresh()
	Timer { interval: 20000; repeat: true; running: root.charging && root.canRapid; onTriggered: root.refresh() }

	// ---------- History ----------
	// The level every five minutes for ten days, one "time percent charging" line each, for the Battery page.
	readonly property string logPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/battery-log.txt"
	property var samples: null
	function record() {
		if (!here || samples === null) return
		const now = Math.floor(Date.now() / 1000)
		samples = samples.filter(l => Number(l.split(" ")[0]) > now - 10 * 86400)
		samples.push(now + " " + Math.round(dev.percentage * 100) + " " + (charging || (!UPower.onBattery && dev.percentage < 0.995) ? 1 : 0))
		log.setText(samples.join("\n") + "\n")
	}
	Process { running: true; command: ["mkdir", "-p", root.logPath.replace(/\/[^/]*$/, "")] }
	FileView {
		id: log
		path: root.logPath
		printErrors: false
		onLoaded: if (root.samples === null) root.samples = text().split("\n").filter(l => l !== "")
		onLoadFailed: if (root.samples === null) root.samples = []
	}
	Timer { interval: 4000; running: true; onTriggered: root.record() }
	Timer { interval: 300000; repeat: true; running: true; onTriggered: root.record() }

	// ---------- Extreme Saver ----------
	// Low Power Mode, the dimmest screen and flat glass. Turning it off puts back only what it changed.
	readonly property bool extreme: Prefs.opt("extreme-saver", false) === true
	function setExtreme(on) {
		if (on === extreme) return
		if (on) {
			Prefs.setOpt("extreme-saver-was", PowerProfiles.profile)
			Prefs.setOpt("extreme-saver-glass", [Prefs.glassLiquid, Prefs.appGlass])
			Prefs.setOpt("extreme-saver", true)
			PowerProfiles.profile = PowerProfile.PowerSaver
			Prefs.glassLiquid = false
			Prefs.appGlass = "off"
			dim.command = ["sh", "-c", "brightnessctl -c backlight -s -q set 5%"]
		} else {
			Prefs.setOpt("extreme-saver", false)
			PowerProfiles.profile = Prefs.opt("extreme-saver-was", PowerProfile.Balanced)
			const g = Prefs.opt("extreme-saver-glass", null)
			if (g) { Prefs.glassLiquid = g[0]; Prefs.appGlass = g[1] }
			dim.command = ["sh", "-c", "brightnessctl -c backlight -r -q"]
		}
		dim.startDetached()
	}
	Process { id: dim }

	// ---------- Phone ----------
	property var phones: []
	function refreshPhones() { if (!phone.running) phone.running = true }
	Process {
		id: phone
		command: ["wacos-phone", "status"]
		stdout: StdioCollector {
			onStreamFinished: {
				try { root.phones = JSON.parse(text).devices.filter(d => d.paired && d.reachable && d.battery !== null) } catch (e) { root.phones = [] }
			}
		}
	}
}
