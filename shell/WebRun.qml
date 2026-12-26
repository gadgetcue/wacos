import QtQuick
import Quickshell.Io

// Runs helper programs for the Web app: run(command, input, env, done) starts one, writes input to it,
// and calls done(exit code, what it printed, what it complained about) when it has finished.
Item {
	id: runner
	visible: false
	Component {
		id: one
		Process {
			id: p
			property var done: null
			property string input: ""
			stdinEnabled: true
			stdout: StdioCollector { id: out }
			stderr: StdioCollector { id: err }
			onStarted: { if (input !== "") write(input); stdinEnabled = false }
			onExited: code => { const d = done; done = null; if (d) d(code, out.text, err.text.trim()); p.destroy() }
		}
	}
	function run(command, input, env, done) {
		const p = one.createObject(runner, { command: command, input: input || "", done: done || null })
		if (env) p.environment = env
		p.running = true
	}
}
