import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Login Password: changing it, and what the computer does when nobody is at it.
ColumnLayout {
	id: pp
	property var win
	spacing: 0
	property bool done: false
	SetData { id: pw }
	SetGroup {
		title: "Change Password"
		note: "The computer first asks for your current password."
		SetRow { first: true; label: "New password"; WField { id: first; secret: true; onTextChanged: if (text) pp.done = false } }
		SetRow { label: "New password again"; detail: again.text.length > 0 && again.text !== first.text ? "The two passwords are different" : ""; WField { id: again; secret: true } }
		SetRow {
			label: pp.done ? "Your password has been changed" : pw.busy ? "Changing…" : ""
			WButton { primary: true; text: "Change Password"; enabled: !pw.busy && first.text.length > 0 && first.text === again.text; onClicked: { const word = first.text; first.text = ""; again.text = ""; pw.act(["password"], ok => pp.done = ok, word) } }
		}
	}
	SetError { text: pw.error }
}
