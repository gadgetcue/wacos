import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "lib/BatteryLog.js" as Cells
import "lib/ScreenTime.js" as Use

// The settings that have to act by themselves, without a panel or page being open:
// automatic light and dark, sleep and lock, AutoPlay, sounds, flashes for sounds, Screen Time,
// the battery's history and Low Power Mode by itself.
Scope {
	id: agent
	function on(key, fallback) { return Prefs.opt(key, fallback) !== false && Prefs.opt(key, fallback) !== "off" }

	// ---------- Appearance: Auto ----------
	// Dark from sunset to sunrise at the city of the time zone. It acts when day turns to night, so switching by hand
	// in Control Centre holds until then, as on the Mac.
	readonly property bool auto: Prefs.opt("appearance-auto", false) === true
	property var sun: ({ rise: 420, set: 1140 })
	property var night: undefined
	function daylight() {
		const d = clock.date, m = d.getHours() * 60 + d.getMinutes()
		const dark = sun.rise < sun.set ? m < sun.rise || m >= sun.set : m >= sun.set && m < sun.rise
		if (dark !== night) { night = dark; if (auto) Prefs.dark = dark }
	}
	onAutoChanged: if (auto) { sunProc.running = true; night = undefined; daylight() }
	SystemClock { id: clock; precision: SystemClock.Minutes; onDateChanged: if (agent.auto) agent.daylight() }
	Process {
		id: sunProc
		command: ["wacos-sysinfo", "sun"]
		stdout: StdioCollector { onStreamFinished: { try { agent.sun = JSON.parse(text); if (agent.auto) agent.daylight() } catch (e) {} } }
	}
	Timer { interval: 6 * 3600 * 1000; repeat: true; triggeredOnStart: true; running: agent.auto; onTriggered: sunProc.running = true }

	// ---------- sleep and lock ----------
	readonly property int sleepMinutes: {
		const own = Number(Prefs.opt("sleep-battery", -1))
		return UPower.onBattery && own >= 0 ? own : Number(Prefs.opt("sleep-after", 0))
	}
	IdleMonitor {
		enabled: agent.sleepMinutes > 0
		timeout: 60 * Math.max(1, agent.sleepMinutes)
		onIsIdleChanged: if (isIdle) Shell.run(["systemctl", Prefs.opt("sleep-kind", "suspend")])
	}
	Process {
		running: agent.on("lock-sleep", true)
		command: ["/usr/libexec/wacos-sleepwatch"]
		stdout: SplitParser { onRead: line => { if (line === "sleep") Shell.locked = true } }
	}

	// ---------- AutoPlay ----------
	readonly property string autoplay: Prefs.opt("autoplay", "open")
	Process {
		running: agent.autoplay !== "off"
		command: ["/usr/libexec/wacos-drivewatch"]
		stdout: SplitParser {
			onRead: line => {
				const f = line.split("\t")
				if (agent.autoplay === "open") Shell.run(["wacos-app", "files", f[0]])
				else Shell.run(["notify-send", "-a", "Files", "-i", "drive-removable-media", f[1], "The drive is ready in Finder."])
			}
		}
	}

	// ---------- sounds ----------
	function play(name) { Shell.run(["pw-play", "--volume=" + (Number(Prefs.opt("alert-volume", 100)) / 100).toFixed(2), "/usr/share/sounds/freedesktop/stereo/" + name + ".oga"]) }
	PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
	Connections {
		target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
		function onVolumeChanged() { if (settled.done && agent.on("sound-feedback", true)) tick.restart() }
	}
	Timer { id: tick; interval: 140; onTriggered: agent.play("audio-volume-change") }
	Timer { id: settled; property bool done: false; interval: 4000; running: true; onTriggered: done = true }
	// Once for each sign-in: the marker lies in the folder the system empties at sign-out.
	Process {
		running: true
		command: ["sh", "-c", "[ -e \"$XDG_RUNTIME_DIR/wacos-hello\" ] || { : > \"$XDG_RUNTIME_DIR/wacos-hello\"; echo first; }"]
		stdout: StdioCollector { onStreamFinished: if (text.trim() === "first" && agent.on("sound-startup", true)) hello.restart() }
	}
	Timer { id: hello; interval: 1200; onTriggered: agent.play("service-login") }

	// ---------- the screen flashes for a notification ----------
	property int seen: 0
	Connections {
		target: Shell
		function onNotificationsChanged() {
			const n = Shell.notifications.length
			if (n > agent.seen && Prefs.opt("visual-bell", false) === true && !Shell.doNotDisturb) blink.restart()
			agent.seen = n
		}
	}
	property real light: 0
	SequentialAnimation {   // two soft flashes: below three a second, which is safe for people with photosensitivity
		id: blink
		NumberAnimation { target: agent; property: "light"; to: 0.5; duration: 160 }
		NumberAnimation { target: agent; property: "light"; to: 0; duration: 300 }
		PauseAnimation { duration: 120 }
		NumberAnimation { target: agent; property: "light"; to: 0.5; duration: 160 }
		NumberAnimation { target: agent; property: "light"; to: 0; duration: 300 }
	}
	Variants {
		model: Quickshell.screens
		LazyLoader {
			id: flash
			required property var modelData
			active: agent.light > 0
			PanelWindow {
				screen: flash.modelData
				anchors { top: true; bottom: true; left: true; right: true }
				exclusionMode: ExclusionMode.Ignore
				mask: Region {}
				color: Qt.rgba(1, 1, 1, agent.light)
				WlrLayershell.layer: WlrLayer.Overlay
				WlrLayershell.namespace: "wacos-flash"
			}
		}
	}

	// ---------- battery ----------
	readonly property var cell: UPower.displayDevice
	readonly property bool laptop: !!cell && cell.isLaptopBattery

	// The history the Battery page draws: a sample every five minutes, ten days back.
	property var cells: []
	property bool cellsRead: false
	IdleMonitor { id: unused; enabled: agent.laptop; timeout: 120 }
	FileView {
		id: cellStore
		path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/battery.json"
		printErrors: false
		onLoaded: { if (!agent.cellsRead) { try { agent.cells = JSON.parse(text()).samples || [] } catch (e) {} } agent.cellsRead = true }
		onLoadFailed: agent.cellsRead = true
	}
	Timer {
		interval: 30000; repeat: true; running: agent.laptop
		property int ticks: 0
		property int used: 0
		onTriggered: {
			if (!unused.isIdle && !Shell.locked) used += interval / 1000
			// the first sample comes after half a minute, the rest every five minutes
			if (!agent.cellsRead || ticks++ % 10 !== 0) return
			agent.cells = Cells.add(agent.cells, Math.floor(Date.now() / 1000), Math.round(agent.cell.percentage * 100), agent.cell.state === UPowerDeviceState.Charging, used)
			used = 0
			cellStore.setText(JSON.stringify({ samples: agent.cells }))
		}
	}

	// Low Power Mode at a chosen level (100 = whenever on battery). Like the appearance, it acts when the condition
	// changes, so a mode picked by hand holds until then.
	readonly property int saveAt: Number(Prefs.opt("low-power-auto", 0))
	readonly property bool wantSaving: laptop && saveAt > 0 && UPower.onBattery && (saveAt >= 100 || Math.round(cell.percentage * 100) <= saveAt)
	onWantSavingChanged: {
		if (Battery.extreme) return
		if (wantSaving && PowerProfiles.profile !== PowerProfile.PowerSaver) {
			Prefs.setOpt("low-power-was", PowerProfiles.profile)
			PowerProfiles.profile = PowerProfile.PowerSaver
		} else if (!wantSaving && Prefs.opt("low-power-was", -1) >= 0) {
			if (PowerProfiles.profile === PowerProfile.PowerSaver) PowerProfiles.profile = Prefs.opt("low-power-was", PowerProfile.Balanced)
			Prefs.setOpt("low-power-was", -1)
		}
	}

	// ---------- Screen Time ----------
	readonly property bool counting: agent.on("time-on", true)
	property var days: ({})
	property bool loaded: false
	property var waived: ({})      // apps whose limit was put aside today
	property var told: ({})
	IdleMonitor { id: away; enabled: agent.counting; timeout: 120 }
	FileView {
		id: store
		path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/screentime.json"
		printErrors: false
		watchChanges: true
		onLoaded: { if (!agent.loaded) { try { agent.days = JSON.parse(text()).days || {} } catch (e) {} } agent.loaded = true }
		onLoadFailed: agent.loaded = true
	}
	Timer {
		id: beat
		interval: 10000; repeat: true; running: agent.counting
		property int beats: 0
		onTriggered: {
			const w = Shell.activeWindow
			if (!agent.loaded || !w || away.isIdle || Shell.locked) return
			const id = Shell.activeEntry ? Shell.activeEntry.id : (w.app || w.resource)
			agent.days = Use.add(agent.days, new Date(), id, Shell.activeAppName, interval / 1000)
			if (++beats % 6 === 0) store.setText(JSON.stringify({ days: agent.days }))
			agent.limit(id, w)
		}
	}
	Connections { target: Shell; function onActiveWindowChanged() { const w = Shell.activeWindow; if (agent.loaded && w) agent.limit(Shell.activeEntry ? Shell.activeEntry.id : (w.app || w.resource), w) } }
	// Over its limit, an app is put away with a message that can set the limit aside for the day.
	function limit(id, w) {
		const minutes = Number((Prefs.opt("time-limits", {}) || {})[id] || 0)
		if (!counting || !minutes) return
		const today = Use.key(new Date()), used = Use.seconds(days, today, id) / 60
		if (waived[id] === today || used < minutes - 5) return
		if (used < minutes) {
			if (told[id] !== today) { told[id] = today; Shell.run(["notify-send", "-a", "Screen Time", Shell.activeAppName, "5 minutes are left of today's limit."]) }
			return
		}
		Shell.wm("minimize " + w.id)
		if (ask.running) return
		ask.app = id
		ask.command = ["notify-send", "-a", "Screen Time", "-A", "ignore=Ignore Limit for Today", "Time limit", "Today's limit for " + Shell.activeAppName + " has been reached."]
		ask.running = true
	}
	Process {
		id: ask
		property string app: ""
		stdout: StdioCollector { onStreamFinished: if (text.trim() === "ignore") agent.waived[ask.app] = Use.key(new Date()) }
	}
}
