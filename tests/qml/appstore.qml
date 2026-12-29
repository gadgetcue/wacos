// Two parts of WacOS keep one saved file open (Siri in the desktop shell and the Reminders app).
// What one adds must survive what the other adds next. Run with tests/run.sh.
import QtQuick
import Quickshell
import "shell"

ShellRoot {
	AppStore { id: a; name: "test-store" }
	AppStore { id: b; name: "test-store" }
	function add(s, text) { s.items = s.items.concat([{ text: text }]) }
	function check(what, got) {
		const texts = got.map(i => i.text).join(",")
		console.log((texts === "first,second" ? "PASS " : "FAIL ") + what + ": " + texts)
	}
	Timer { interval: 800; running: true; onTriggered: { add(a, "first"); second.start() } }
	Timer { id: second; interval: 800; onTriggered: { add(b, "second"); done.start() } }
	Timer { id: done; interval: 800; onTriggered: { check("second writer keeps the first one's entry", b.items); check("first writer sees the second one's entry", a.items); Qt.quit() } }
}
