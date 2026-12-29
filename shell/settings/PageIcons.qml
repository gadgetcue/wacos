import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Desktop & Dock > App Icons: apps' own icons, and a pack of the person's own pictures.
ColumnLayout {
	id: ic
	property var win
	spacing: 0
	property string note: ""
	readonly property string dir: IconFiles.dir
	readonly property int count: Object.keys(IconFiles.have).length
	function run(cmd, args) {
		job.command = ["sh", "-c", cmd, "sh", ic.dir].concat(args || [])
		job.running = true
	}
	// Takes every PNG named after an app, wherever it sits in the folder or archive.
	readonly property string copy: "mkdir -p \"$1\"; find \"$2\" -type f -iname '*.png' -size -5M -exec cp -f -- {} \"$1\" \\; ; n=$(find \"$2\" -type f -iname '*.png' | wc -l); [ \"$n\" -gt 0 ] && echo \"$n pictures added.\" || echo 'No PNG pictures were found there.'"
	Process {
		id: job
		stdout: StdioCollector { onStreamFinished: { ic.note = text.trim(); IconFiles.rescan() } }
	}
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Use apps' own icons"; detail: "For apps that did not come with WacOS."
			WSwitch { on: Prefs.opt("original-icons", false) === true; onToggled: v => Prefs.setOpt("original-icons", v) }
		}
	}
	SetGroup {
		title: "Custom Icon Pack"
		note: "PNG pictures named after the app, such as Finder.png, Safari.png or Calculator.png, replace WacOS's drawings."
		SetRow { first: true; label: "Pictures in the pack"; value: String(ic.count) }
		SetRow {
			label: "Install from a folder"
			WButton { text: "Choose…"; onClicked: ic.win.files.pickFolder(path => ic.run(ic.copy, [path])) }
		}
		SetRow {
			label: "Install from a .zip file"
			WButton { text: "Choose…"; onClicked: ic.win.files.open(["zip"], path => ic.run("t=$(mktemp -d); unzip -qq -j -o \"$2\" '*.png' '*.PNG' -d \"$t\" 2>/dev/null; set -- \"$1\" \"$t\"; " + ic.copy + "; rm -rf \"$2\"", [path])) }
		}
		SetRow {
			label: "Pack folder"
			WButton { text: "Show in Finder"; onClicked: Shell.run(["sh", "-c", "mkdir -p \"$1\"; wacos-app files \"$1\"", "sh", ic.dir]) }
			WButton { text: "Remove Pack"; destructive: true; enabled: ic.count > 0; onClicked: ic.run("rm -f \"$1\"/*.png; echo 'Custom pictures removed.'") }
		}
	}
	SetError { text: ic.note; color: Theme.text2 }
}
