import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

import QtQuick.Dialogs

// Users & Groups: this account with its picture, the other people, and adding someone.
ColumnLayout {
	id: up
	property var win
	spacing: 0
	property var people: []
	readonly property var me: people.find(p => p.login === Shell.userName) || null
	readonly property var face: Prefs.opt("face", { kind: "mono" })
	function setFace(kind, value, tint) { Prefs.setOpt("face", { kind: kind, value: value || "", tint: tint || face.tint || Prefs.accent, stamp: Date.now() }) }
	Process {
		id: peopleProc
		running: true
		command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1\"\\t\"$5}' | while IFS=\"$(printf '\\t')\" read -r l n; do id -nG \"$l\" | grep -qw sudo && a=1 || a=0; printf '%s\\t%s\\t%s\\n' \"$l\" \"$a\" \"$n\"; done"]
		stdout: StdioCollector {
			onStreamFinished: up.people = text.split("\n").filter(l => l).map(l => { const f = l.split("\t"); return { login: f[0], admin: f[1] === "1", name: (f[2] || "").split(",")[0] || f[0] } })
		}
	}
	Timer { id: refresh; interval: 1500; repeat: true; property int left: 0; onTriggered: { peopleProc.running = true; if (--left <= 0) stop() } }
	function soon() { refresh.left = 6; refresh.restart() }
	SetData { id: users }

	SetGroup {
		atTop: true
		SetRow {
			first: true; implicitHeight: 84
			label: up.me ? up.me.name : Shell.userName
			detail: up.me && up.me.admin ? "Administrator" : "Standard account"
			WField { visible: up.me !== null; width: 190; anchors.verticalCenter: parent.verticalCenter; text: up.me ? up.me.name : ""; onEdited: if (up.me && text && text !== up.me.name) { Shell.run(["pkexec", "usermod", "-c", text.replace(/[:,]/g, " "), up.me.login]); up.soon() } }
			Avatar { size: 56; name: up.me ? up.me.name : Shell.userName }
		}
		SetRow { label: "Password"; go: true; onClicked: up.win.go("password", 1) }
	}
	SetGroup {
		title: "Picture"
		SetRow {
			first: true; label: "Letter"
			Repeater {
				model: ["#3b8dff", "#a55eea", "#ff5fa2", "#ff5f57", "#ff9f0a", "#34c759", "#30b0c7", "#8e8e93"]
				Rectangle {
					id: dot
					required property string modelData
					width: 28; height: 28; radius: 14; color: modelData
					Text { anchors.centerIn: parent; text: (up.me ? up.me.name : Shell.userName).charAt(0).toUpperCase(); color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
					Rectangle { visible: up.face.kind === "mono" && up.face.tint === dot.modelData; anchors { fill: parent; margins: -3 } radius: 17; color: "transparent"; border { width: 2; color: Theme.accent } }
					MouseArea { anchors.fill: parent; onClicked: up.setFace("mono", "", dot.modelData) }
				}
			}
		}
		SetRow {
			label: "Emoji"
			implicitHeight: 88
			Grid {
				columns: 10; spacing: 6
				Repeater {
					model: ["🦊", "🐼", "🐯", "🐨", "🦁", "🐸", "🐙", "🦉", "🐧", "🦄", "🚀", "🎧", "🎮", "🎸", "⚽", "🌵", "🍕", "☕", "🌈", "👻"]
					Rectangle {
						id: em
						required property string modelData
						width: 28; height: 28; radius: 14
						color: up.face.kind === "emoji" && up.face.value === modelData ? Qt.alpha(Theme.accent, 0.45) : ema.containsMouse ? SetUi.hover : "transparent"
						Text { anchors.centerIn: parent; text: em.modelData; font.pixelSize: 18 }
						MouseArea { id: ema; anchors.fill: parent; hoverEnabled: true; onClicked: up.setFace("emoji", em.modelData) }
					}
				}
			}
		}
		SetRow { label: "Photo"; WButton { text: "Choose…"; onClicked: photo.open() } }
	}
	FileDialog {
		id: photo
		title: "Choose a photo"; nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp *.bmp)"]
		onAccepted: { crop.command = ["wacos-sysinfo", "do", "face", decodeURIComponent(String(selectedFile).replace("file://", ""))]; crop.running = true }
	}
	Process { id: crop; stdout: StdioCollector { onStreamFinished: { try { const r = JSON.parse(text); if (r.ok) up.setFace("photo"); else users.error = r.error } catch (e) {} } } }
	SetError { text: users.error }
	SetGroup {
		title: "Other People"
		Repeater {
			model: up.people.filter(p => p.login !== Shell.userName)
			SetRow {
				id: ur
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.name
				detail: modelData.login + (modelData.admin ? ", administrator" : ", standard account")
				SetAsk { text: "Delete…"; sure: "Delete User and Files"; enabled: !users.busy; onConfirmed: users.act(["delete-user", ur.modelData.login], () => up.soon()) }
			}
		}
		SetRow { visible: up.people.length < 2; first: true; label: "Nobody else uses this computer" }
	}
	SetGroup {
		title: "Add a User"
		SetRow { first: true; label: "Full name"; WField { id: fullName; onTextChanged: if (!account.touched) account.text = text.toLowerCase().replace(/[^a-z0-9]/g, "").replace(/^[0-9]+/, "").slice(0, 30) } }
		SetRow { label: "Account name"; detail: "Small letters and digits"; WField { id: account; property bool touched: false; input.onTextEdited: touched = true; input.validator: RegularExpressionValidator { regularExpression: /[a-z][a-z0-9]{0,30}/ } } }
		SetRow { label: "Password"; WField { id: first; secret: true } }
		SetRow { label: "Password again"; detail: again.text.length > 0 && again.text !== first.text ? "The two passwords are different" : ""; WField { id: again; secret: true } }
		SetRow { label: "Administrator"; detail: "May install apps and change settings of the whole computer."; WSwitch { id: boss; onToggled: v => on = v } }
		SetRow {
			label: users.busy ? "Adding…" : ""
			WButton {
				primary: true; text: "Add User"
				enabled: !users.busy && fullName.text.length > 0 && account.text.length > 0 && first.text.length > 0 && first.text === again.text
				onClicked: users.act(["add-user", account.text, boss.on ? "admin" : "standard", fullName.text], ok => { if (ok) { account.touched = false; fullName.text = ""; account.text = ""; up.soon() } first.text = ""; again.text = "" }, first.text)
			}
		}
	}
}
