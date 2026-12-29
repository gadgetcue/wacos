import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Services.UPower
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
		if (busy) return
		typed = text
		busy = true
		error = ""
		pam.start()
	}

	// Lock, or turn the display off, after the chosen time without keyboard or mouse use.
	IdleMonitor {
		enabled: Number(Prefs.opt("lock-after", 0)) > 0
		timeout: 60 * Number(Prefs.opt("lock-after", 0))
		onIsIdleChanged: if (isIdle) Shell.locked = true
	}
	IdleMonitor {
		readonly property int own: Number(Prefs.opt("display-off-battery", -1))
		readonly property int minutes: UPower.onBattery && own >= 0 ? own : Number(Prefs.opt("display-off-after", 0))
		enabled: minutes > 0
		timeout: 60 * Math.max(1, minutes)
		onIsIdleChanged: if (isIdle) Quickshell.execDetached(["wacos-setting", "set", "display-off", "1"])
	}

	// KWin has no session-lock protocol for outside lockers, so the lock is a
	// full-screen top-most window on every screen that takes all keyboard input.
	Variants {
		model: Quickshell.screens
		PanelWindow {
			id: surface
			required property var modelData
			screen: modelData
			visible: Shell.locked
			anchors { top: true; bottom: true; left: true; right: true }
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.namespace: "wacos-lock"
			WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
			color: "#0b1024"
			onVisibleChanged: if (visible) { pw.text = ""; pw.forceActiveFocus() }
			MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onClicked: pw.forceActiveFocus(); onWheel: w => w.accepted = true }
			// A tiny copy of the desktop picture scaled up is a cheap, smooth blur.
			Image {
				anchors.fill: parent
				source: Prefs.opt("lock-picture", "") !== "" ? Paths.url(Prefs.opt("lock-picture", "")) : Shell.wallpaper
				fillMode: Image.PreserveAspectCrop
				sourceSize.width: Prefs.opt("lock-blur", true) === false ? 1920 : 48
				smooth: true
			}
			Rectangle { anchors.fill: parent; color: Qt.rgba(0.03, 0.04, 0.09, 0.32) }
			SystemClock { id: clock; precision: SystemClock.Minutes }

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				y: parent.height * 0.12
				spacing: 2
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd, d MMMM"); color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 22; weight: Font.DemiBold } }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Prefs.opt("lock-clock-24h", false) === true ? Qt.formatTime(clock.date, "HH:mm") : Qt.formatTime(clock.date, "h:mm AP").replace(/ ?[AP]M$/i, ""); color: "#ffffff"; font { family: Theme.font; pixelSize: 108; weight: Font.Bold } }
			}

			Column {
				anchors.horizontalCenter: parent.horizontalCenter
				anchors.bottom: parent.bottom
				anchors.bottomMargin: parent.height * 0.14
				spacing: 12
				Avatar { anchors.horizontalCenter: parent.horizontalCenter; size: 72 }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: Shell.displayName; color: "#ffffff"; font { family: Theme.font; pixelSize: 16; weight: Font.Bold } }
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
						enabled: !root.busy
						clip: true
						onAccepted: { root.submit(text); text = "" }
						Component.onCompleted: forceActiveFocus()
						Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: root.busy ? "Checking…" : "Enter Password"; color: Qt.rgba(1, 1, 1, 0.6); font: pw.font }
					}
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.error; visible: text.length > 0; color: "#ffd0cc"; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: String(Prefs.opt("lock-message", "")); visible: text.length > 0; color: "#ffffff"; opacity: 0.85; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			}
		}
	}
}
