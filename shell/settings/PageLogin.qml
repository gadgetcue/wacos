import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Apps & Login Items: what opens at sign-in, what opens each kind of file, and the installed apps.
ColumnLayout {
	id: lp
	property var win
	spacing: 0
	SetData { id: login; topic: "login" }
	readonly property var items: login.info.list || []
	property string filter: ""
	function sync() { Prefs.setOpt("login-items", items.filter(i => i.on).map(i => i.id)) }   // the Dock's "Open at Login" tick reads this
	SetGroup {
		atTop: true
		title: "Open at Login"
		Repeater {
			model: lp.items
			SetRow {
				id: ir
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				WButton { text: "Remove"; enabled: !login.busy; onClicked: login.act(["login-remove", ir.modelData.id], () => again.restart()) }
				WSwitch { on: ir.modelData.on; enabled: !login.busy; onToggled: v => login.act(["login-set", ir.modelData.id, v], () => again.restart()) }
			}
		}
		SetRow { visible: lp.items.length === 0; first: true; label: login.ready ? "No apps open at login" : "Looking…" }
		SetRow {
			label: "Add an app"
			WPopUp {
				options: Shell.apps.filter(a => !lp.items.some(i => i.id === a.id)).map(a => [a.id, a.name])
				value: "Choose…"
				onPicked: v => login.act(["login-add", v], () => again.restart())
			}
		}
	}
	Timer { id: again; interval: 300; onTriggered: lp.sync() }
	SetError { text: login.error }
	SetGroup { title: "Default Apps"; SetRow { first: true; label: "Default apps"; detail: "The app that opens each kind of file."; go: true; icon: "apps"; tint: "#2f7bf6"; onClicked: lp.win.go("defaults", 1) } }
	SetGroup {
		title: "Installed Apps"
		SetRow { first: true; label: Shell.apps.length + (Shell.apps.length === 1 ? " app" : " apps"); WField { width: 220; placeholder: "Search apps"; onTextChanged: lp.filter = text.toLowerCase() } }
		Repeater {
			model: Shell.apps.filter(a => a.name.toLowerCase().indexOf(lp.filter) >= 0)
			SetRow {
				id: ar
				required property var modelData
				label: modelData.name
				detail: modelData.comment || ""
				AppIcon { size: 28; icon: ar.modelData.icon; anchors.verticalCenter: parent.verticalCenter }
				SetAsk { visible: !/^org\.wacos\./.test(ar.modelData.id); enabled: !gone.busy; text: "Uninstall…"; sure: "Uninstall"; onConfirmed: gone.act(["uninstall", ar.modelData.id]) }
			}
		}
	}
	SetData { id: gone }
	SetNote { visible: gone.busy; text: "Uninstalling…" }
	SetError { text: gone.error }
}
