pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Small pictures of open windows, taken on demand, for Dock previews and Stage Manager.
Singleton {
	id: root
	readonly property string folder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wacos-thumbs"
	property int stamp: 0                  // rises after each batch, so pictures on screen are read again
	property var queue: []                 // [{ ids, done }]
	property var current: null

	function file(id) { return folder + "/" + String(id).replace(/[{}]/g, "") + ".png" }
	function take(ids, done) {
		if (!ids.length) { if (done) done(); return }
		queue = queue.concat([{ ids: ids, done: done || null }])
		next()
	}
	function next() {
		if (current || !queue.length) return
		current = queue[0]; queue = queue.slice(1)
		proc.command = ["wacos-capture", "thumbs", folder].concat(current.ids)
		proc.running = true
		limit.restart(); give.restart()
	}
	// Lets go whoever is waiting for this batch, once.
	function release() {
		const job = current
		if (job && job.done) { const done = job.done; job.done = null; done() }
	}
	function finish() {
		limit.stop(); give.stop()
		if (!current) return
		release()
		current = null; stamp += 1
		next()
	}
	Process { id: proc; onExited: root.finish() }
	// Nothing waits long for a slow capture (a window about to be put away); the picture still arrives when it is done.
	Timer { id: limit; interval: 2500; onTriggered: root.release() }
	Timer { id: give; interval: 45000; onTriggered: { proc.running = false; root.finish() } }
}
