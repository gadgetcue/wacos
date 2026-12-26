import Quickshell
import Quickshell.Io
import QtQuick

// Facts and actions that come from /usr/bin/wacos-sysinfo.
//   topic: "network"   data holds its JSON once it has arrived ("ready"), reload() asks again
//   act([action, ...args], done, secret)   runs an action; "busy" while it runs, "error" is what to tell the person.
//                                          secret goes in through standard input, never on the command line
Item {
	id: d
	property string topic: ""
	property var info: ({})
	property bool ready: false
	property bool busy: false
	property string error: ""
	property int every: 0          // ms between two readings, 0 = only once
	visible: false
	function reload() { if (topic) { if (reader.running) again = true; else reader.running = true } }
	property bool again: false
	Component.onCompleted: reload()
	Timer { interval: Math.max(500, d.every); repeat: true; running: d.every > 0; onTriggered: d.reload() }
	Process {
		id: reader
		command: ["wacos-sysinfo", d.topic]
		stdout: StdioCollector { onStreamFinished: { try { d.info = JSON.parse(text); d.ready = true; if (d.info.error) d.error = d.info.error } catch (e) {} } }
		onExited: if (d.again) { d.again = false; running = true }
	}
	property var _done: null
	property string _secret: ""
	function act(args, done, secret) {
		if (busy) return
		busy = true; error = ""; _done = done || null; _secret = secret || ""
		runner.command = ["wacos-sysinfo", "do"].concat(args.map(String))
		runner.stdinEnabled = true
		runner.running = true
	}
	Process {
		id: runner
		stdinEnabled: true
		onStarted: { if (d._secret) write(d._secret + "\n"); d._secret = ""; stdinEnabled = false }
		stdout: StdioCollector {
			onStreamFinished: {
				let ok = false
				try { const r = JSON.parse(text); ok = r.ok; if (!ok) d.error = r.error } catch (e) { d.error = "It did not work." }
				d.busy = false
				d.reload()
				if (d._done) d._done(ok)
			}
		}
	}
}
