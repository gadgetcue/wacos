import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Software Update.
ColumnLayout {
	property var win
	id: upd
	spacing: 0
	property int count: -1
	Process {
		id: updCheck
		running: true
		command: ["sh", "-c", "apt list --upgradable 2>/dev/null | grep -c upgradable"]
		stdout: StdioCollector { onStreamFinished: upd.count = parseInt(text) || 0 }
	}
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Installed"; value: win.facts.os || "" }
		SetRow {
			label: upd.count < 0 ? "Checking…" : upd.count === 0 ? "WacOS is up to date" : upd.count + " updates are ready"
			detail: "Updates come from the software sources of the system and need the internet."
			WButton { text: "Check Now"; onClicked: { upd.count = -1; Shell.run(["konsole", "-e", "sh", "-c", "pkexec apt-get update; echo; echo Done. You can close this window.; read a"]); recheck.restart() } }
			WButton { primary: true; visible: upd.count > 0; text: "Update Now"; onClicked: Shell.run(["konsole", "-e", "sh", "-c", "pkexec apt-get -y full-upgrade; echo; echo Done. You can close this window.; read a"]) }
		}
	}
	Timer { id: recheck; interval: 20000; onTriggered: { updCheck.running = false; updCheck.running = true } }
}
