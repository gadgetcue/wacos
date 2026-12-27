import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Keyboard languages: the layouts in use, in order.
ColumnLayout {
	id: lp
	property var win
	spacing: 0
	SetData { id: known; topic: "layouts" }
	property var used: []
	readonly property var names: { const o = {}; for (const l of known.info.list || []) o[l[0]] = l[1]; return o }
	Process { running: true; command: ["wacos-setting", "get", "key-layouts"]; stdout: StdioCollector { onStreamFinished: { try { lp.used = JSON.parse(text)["key-layouts"].split(",").filter(l => l) } catch (e) {} } } }
	function put(l) { used = l; Shell.run(["wacos-setting", "set", "key-layouts", l.join(",")]) }
	SetGroup {
		atTop: true
		note: "The first language is used at sign-in. Switch between them with Super + Alt + K."
		Repeater {
			model: lp.used
			SetRow {
				id: lr
				required property string modelData
				required property int index
				first: index === 0
				label: lp.names[modelData] || modelData
				WButton { visible: lr.index > 0; text: "Move Up"; onClicked: { const l = lp.used.slice(); l.splice(lr.index, 1); l.splice(lr.index - 1, 0, lr.modelData); lp.put(l) } }
				WButton { visible: lp.used.length > 1; text: "Remove"; onClicked: lp.put(lp.used.filter(x => x !== lr.modelData)) }
			}
		}
		SetRow { label: "Add a language"; WPopUp { options: (known.info.list || []).filter(l => lp.used.indexOf(l[0]) < 0); value: "Choose…"; onPicked: v => lp.put(lp.used.concat([v])) } }
	}
}
