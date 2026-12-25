import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

// The lock screen: blurred desktop picture, the time, and a password field.
Scope {
	id: root
	property string error: ""
	property bool busy: false
	property string typed: ""

	PamContext {
		id: pam
		onPamMessage: if (responseRequired) respond(root.typed)
		onCompleted: result => {
			root.busy = false
			root.typed = ""
			if (result === PamResult.Success) { root.error = ""; Shell.locked = false }
			else root.error = "That password is not right. Try again."
		}
		onError: { root.busy = false; root.error = "The password could not be checked." }
	}
	function submit(text) {
		if (busy || text.length === 0) return
		typed = text
		busy = true
		error = ""
		pam.start()
	}

	WlSessionLock {
		locked: Shell.locked
		WlSessionLockSurface {
			id: surface
			color: "#0b1024"
			Image {
				id: pic
				anchors.fill: parent
				source: Shell.wallpaper
				fillMode: Image.PreserveAspectCrop
				sourceSize.width: 1280
				visible: false
			}
			MultiEffect { anchors.fill: pic; source: pic; blurEnabled: true; blur: 1.0; blurMax: 64; brightness: -0.18 }
			SystemClock { id: clock; precision: SystemClock.Minutes }

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				y: parent.height * 0.12
				spacing: 2
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 22; weight: Font.Medium } }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "h:mm"); color: "#ffffff"; font { family: Theme.font; pixelSize: 108; weight: Font.DemiBold } }
			}

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: parent.bottom
				anchors.bottomMargin: parent.height * 0.14
				spacing: 12
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 72; height: 72; radius: 36
					color: Qt.rgba(1, 1, 1, 0.18); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
					Ico { anchors.centerIn: parent; name: "user"; color: "#ffffff"; size: 34 }
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Shell.userName; color: "#ffffff"; font { family: Theme.font; pixelSize: 16; weight: Font.DemiBold } }
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 240; height: 36; radius: 18
					color: Qt.rgba(1, 1, 1, 0.16); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.28)
					TextInput {
						id: pw
						anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
						verticalAlignment: TextInput.AlignVCenter
						echoMode: TextInput.Password
						color: "#ffffff"; font { family: Theme.font; pixelSize: 14 }
						focus: true
						enabled: !root.busy
						clip: true
						onAccepted: { root.submit(text); text = "" }
						Component.onCompleted: forceActiveFocus()
						Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: root.busy ? "Checking…" : "Enter Password"; color: Qt.rgba(1, 1, 1, 0.6); font: pw.font }
					}
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.error; visible: text.length > 0; color: "#ffd0cc"; font { family: Theme.font; pixelSize: 13 } }
			}
		}
	}
}
