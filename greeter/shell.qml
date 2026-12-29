//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd

// The login screen: pick a person, type the password, start the desktop.
ShellRoot {
	id: root
	property var users: []
	property int current: 0
	property string error: ""
	property string typed: ""
	readonly property var person: users.length > 0 ? users[current] : null

	Process {
		running: true
		command: ["sh", "-c", "getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 && $7 !~ /(nologin|false)$/ { split($5, g, \",\"); print $1 \"\\t\" (g[1] == \"\" ? $1 : g[1]) }'; echo ---; cat /var/lib/greetd/last-user 2>/dev/null"]
		stdout: StdioCollector {
			onStreamFinished: {
				const parts = text.split("---")
				const list = parts[0].split("\n").filter(l => l.length > 0).map(l => ({ login: l.split("\t")[0], name: l.split("\t")[1] }))
				const last = (parts[1] || "").trim()
				root.users = list
				root.current = Math.max(0, list.findIndex(u => u.login === last))
			}
		}
	}

	Connections {
		target: Greetd
		function onAuthMessage(message, error, responseRequired, echoResponse) {
			if (responseRequired) Greetd.respond(root.typed)
		}
		function onAuthFailure(message) { root.typed = ""; root.error = "That password is not right. Try again." }
		function onError(error) { root.typed = ""; root.error = "Signing in did not work. Try again." }
		function onReadyToLaunch() {
			Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" > /var/lib/greetd/last-user", "sh", root.person.login])
			Greetd.launch(["wacos-session"])
		}
	}
	function submit(text) {
		if (!person || Greetd.state !== GreetdState.Inactive) return
		typed = text
		error = ""
		Greetd.createSession(person.login)
	}

	Variants {
		model: Quickshell.screens
		PanelWindow {
			id: win
			required property var modelData
			screen: modelData
			anchors { top: true; bottom: true; left: true; right: true }
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
			color: "#0b1024"

			Image { anchors.fill: parent; source: Qt.resolvedUrl("assets/wallpaper.jpg"); fillMode: Image.PreserveAspectCrop; sourceSize.width: 48; smooth: true }
			Rectangle { anchors.fill: parent; color: Qt.rgba(0.03, 0.04, 0.09, 0.32) }
			MouseArea { anchors.fill: parent; onClicked: pw.forceActiveFocus() }
			SystemClock { id: clock; precision: SystemClock.Minutes }

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				y: parent.height * 0.12
				spacing: 2
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 22; weight: Font.DemiBold } }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "h:mm AP").replace(/ ?[AP]M$/i, ""); color: "#ffffff"; font { family: Theme.font; pixelSize: 108; weight: Font.Bold } }
			}

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: parent.bottom
				anchors.bottomMargin: parent.height * 0.16
				spacing: 12
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 72; height: 72; radius: 36
					color: Qt.rgba(1, 1, 1, 0.18); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
					Ico { anchors.centerIn: parent; name: "user"; color: "#ffffff"; size: 34 }
				}
				Row {
					anchors.horizontalCenter: parent.horizontalCenter
					spacing: 8
					Text { visible: root.users.length > 1; text: "‹"; color: "#ffffff"; opacity: 0.7; font.pixelSize: 20; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.current = (root.current + root.users.length - 1) % root.users.length; root.error = "" } } }
					Text { text: root.person ? root.person.name : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 16; weight: Font.Bold } }
					Text { visible: root.users.length > 1; text: "›"; color: "#ffffff"; opacity: 0.7; font.pixelSize: 20; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.current = (root.current + 1) % root.users.length; root.error = "" } } }
				}
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 240; height: 36; radius: 18
					color: Qt.rgba(1, 1, 1, 0.16); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.28)
					TextInput {
						id: pw
						anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
						verticalAlignment: TextInput.AlignVCenter
						echoMode: TextInput.Password
						color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
						focus: true
						clip: true
						enabled: Greetd.state === GreetdState.Inactive
						onAccepted: { root.submit(text); text = "" }
						Component.onCompleted: forceActiveFocus()
						Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: Greetd.state === GreetdState.Inactive ? "Enter Password" : "Signing in…"; color: Qt.rgba(1, 1, 1, 0.6); font: pw.font }
					}
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.error; visible: text.length > 0; color: "#ffd0cc"; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			}

			Row {
				anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 }
				spacing: 34
				Repeater {
					model: [
						{ label: "Sleep", icon: "moon", cmd: ["systemctl", "suspend"] },
						{ label: "Restart", icon: "restart", cmd: ["systemctl", "reboot"] },
						{ label: "Shut Down", icon: "power", cmd: ["systemctl", "poweroff"] }
					]
					Column {
						id: act
						required property var modelData
						spacing: 6
						Rectangle {
							anchors.horizontalCenter: parent.horizontalCenter
							width: 40; height: 40; radius: 20
							color: ama.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.16)
							Ico { anchors.centerIn: parent; name: act.modelData.icon; color: "#ffffff"; size: 19 }
							MouseArea { id: ama; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(act.modelData.cmd) }
						}
						Text { anchors.horizontalCenter: parent.horizontalCenter; text: act.modelData.label; color: "#ffffff"; opacity: 0.85; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
					}
				}
			}
		}
	}
}
