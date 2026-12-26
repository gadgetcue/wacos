import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Users & Groups.
ColumnLayout {
	property var win
	id: up
	spacing: 0
	property var people: []
	property string newName: ""
	Process {
		id: peopleProc
		running: true
		command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1\"\\t\"$5\"\\t\"$6}'; echo; id -Gn"]
		stdout: StdioCollector {
			onStreamFinished: {
				const parts = text.split("\n\n")
				up.people = parts[0].split("\n").filter(l => l).map(l => { const f = l.split("\t"); return { login: f[0], name: (f[1] || "").split(",")[0] || f[0], home: f[2] } })
			}
		}
	}
	SetGroup {
		atTop: true
		Repeater {
			model: up.people
			SetRow {
				id: ur
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				detail: modelData.login === Shell.userName ? "This account (" + modelData.login + ")" : modelData.login
				WField {
					visible: ur.modelData.login === Shell.userName
					width: 200; text: ur.modelData.name
					onEdited: if (text && text !== ur.modelData.name) { Shell.run(["pkexec", "usermod", "-c", text, ur.modelData.login]); refresh.restart() }
				}
				WButton { visible: ur.modelData.login !== Shell.userName; text: "Delete…"; onClicked: { Shell.run(["konsole", "-e", "sh", "-c", "echo 'Delete the user " + ur.modelData.login + " and their files? Type yes:'; read a; [ \"$a\" = yes ] && pkexec deluser --remove-home " + ur.modelData.login]); refresh.restart() } }
			}
		}
	}
	Timer { id: refresh; interval: 4000; onTriggered: { peopleProc.running = false; peopleProc.running = true } }
	SetGroup {
		title: "Add a User"
		SetRow {
			first: true; label: "Account name"; detail: "Small letters and digits. A Terminal then asks for the new person's password."
			WField { id: addField; width: 180; input.validator: RegularExpressionValidator { regularExpression: /[a-z][a-z0-9]{0,30}/ } }
			WButton { text: "Add User…"; enabled: addField.text.length > 0; onClicked: if (addField.text) { Shell.run(["konsole", "-e", "pkexec", "adduser", addField.text]); addField.text = ""; refresh.restart() } }
		}
	}
}
