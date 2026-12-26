import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Networking

// The bar across the top: system menu, the front app's name and menus, status on the right.
Variants {
	model: Quickshell.screens
	PanelWindow {
		id: bar
		required property var modelData
		screen: modelData
		anchors { top: true; left: true; right: true }
		readonly property bool autoHide: Prefs.opt("bar-autohide", false) === true
		// Hidden, the bar keeps a 2 px strip at the top edge that brings it back.
		readonly property bool tucked: autoHide && !over.hovered && Shell.panel === ""
		property real shownH: tucked ? 2 : Theme.barHeight
		Behavior on shownH { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		implicitHeight: Math.round(shownH)
		exclusiveZone: autoHide ? 0 : Theme.barHeight
		function on(key, fallback) { return Prefs.opt(key, fallback === undefined ? true : fallback) !== false }
		readonly property string clockText: {
			const p = []
			if (on("clock-day")) p.push("ddd")
			if (on("clock-date")) p.push("d MMM")
			const secs = Prefs.opt("clock-seconds", false) === true ? ":ss" : ""
			const time = Prefs.opt("clock-24h", false) === true ? "HH:mm" + secs : "h:mm" + secs + " AP"
			return Qt.formatDateTime(clock.date, (p.length ? p.join(" ") + "   " : "") + time)
		}
		readonly property string readouts: {
			const p = []
			if (on("bar-cpu")) p.push("CPU " + Shell.cpu + "%")
			if (on("bar-ram")) p.push("RAM " + Shell.mem + "%")
			if (on("bar-disk", false)) p.push("Disk " + Shell.disk + "%")
			if (on("bar-temp", false) && Shell.temp > 0) p.push(Shell.temp + "°C")
			if (on("bar-net", false)) {
				const m = Prefs.opt("bar-net-mode", "both")
				if (m !== "up") p.push("↓ " + Shell.speed(Shell.netDown))
				if (m !== "down") p.push("↑ " + Shell.speed(Shell.netUp))
			}
			return p.join("   ")
		}
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-menubar"
		BackgroundEffect.blurRegion: Region { item: tint }

		Rectangle { id: tint; anchors.fill: parent; color: Qt.rgba(0.05, 0.06, 0.09, 0.22); HoverHandler { id: over } }

		readonly property var systemMenu: [
			{ text: "About This Computer", action: () => Shell.openSettings("about") },
			{ separator: true },
			{ text: "System Settings…", action: () => Shell.openSettings("") },
			{ text: "App Store…", action: () => Shell.run(["wacos-store"]) },
			{ separator: true },
			{ text: "Force Quit…", action: () => Shell.run(["wacos-forcequit"]) },
			{ separator: true },
			{ text: "Sleep", action: () => Shell.run(["systemctl", "suspend"]) },
			{ text: "Restart…", action: () => Shell.run(["systemctl", "reboot"]) },
			{ text: "Shut Down…", action: () => Shell.run(["systemctl", "poweroff"]) },
			{ separator: true },
			{ text: "Lock Screen", action: () => { Shell.locked = true } },
			{ text: "Log Out…", action: () => Shell.run(["qdbus6", "org.kde.KWin", "/Session", "org.kde.KWin.Session.quit"]) }
		]
		function appMenu(title) {
			const w = Shell.activeWindow
			const name = Shell.activeAppName
			if (title === "app") return [
				{ text: "Hide " + name, action: () => { if (w) Shell.wm("minimize " + w.id) } },
				{ separator: true },
				{ text: "Quit " + name, action: () => { if (w) Shell.wm("close " + w.id) } }
			]
			if (title === "Window") return [
				{ text: "Minimise", action: () => { if (w) Shell.wm("minimize " + w.id) } },
				{ text: "Zoom", action: () => { if (w) Shell.wm("maximize " + w.id) } },
				{ separator: true },
				{ text: "Mission Control", action: () => Shell.run(["qdbus6", "org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", "Overview"]) },
				{ text: "Show Desktop", action: () => Shell.wm("showdesktop on") }
			]
			if (title === "File") return [
				{ text: "New Window", action: () => { Shell.start(Shell.activeEntry) } },
				{ separator: true },
				{ text: "Close Window", action: () => { if (w) Shell.wm("close " + w.id) } }
			]
			// Help
			return [
				{ text: "About This Computer", action: () => Shell.openSettings("about") },
				{ text: "Mac, Windows and Android Apps", action: () => Shell.openSettings("mac") }
			]
		}

		component BarButton: Rectangle {
			id: btn
			property alias label: txt.text
			property bool bold: false
			property string icon: ""
			signal clicked()
			implicitWidth: (icon ? 18 : txt.implicitWidth) + 18
			implicitHeight: 22
			radius: 6
			color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
			Text {
				id: txt
				visible: !btn.icon
				anchors.centerIn: parent
				color: Theme.barText
				font { family: Theme.font; pixelSize: 13; weight: btn.bold ? Font.DemiBold : Font.Normal }
			}
			Ico { visible: !!btn.icon; anchors.centerIn: parent; name: btn.icon; color: Theme.barText; size: 17 }
			MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
		}

		RowLayout {
			opacity: bar.shownH > 12 ? 1 : 0
			anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
			spacing: 0
			BarButton { id: logo; icon: "logo"; onClicked: Shell.openMenu(logo.mapToItem(null, 0, 0).x, bar.systemMenu) }
			BarButton { id: appBtn; label: Shell.activeAppName; bold: true; onClicked: Shell.openMenu(appBtn.mapToItem(null, 0, 0).x, bar.appMenu("app")) }
			Repeater {
				model: bar.on("bar-menus") ? ["File", "Window", "Help"] : []   // only menus whose items do something
				BarButton {
					id: mb
					required property string modelData
					label: modelData
					onClicked: Shell.openMenu(mb.mapToItem(null, 0, 0).x, bar.appMenu(modelData))
				}
			}
		}

		RowLayout {
			opacity: bar.shownH > 12 ? 1 : 0
			anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
			spacing: 2
			Text {
				text: bar.readouts
				visible: text.length > 0
				color: Theme.barText; font { family: Theme.font; pixelSize: 12 }
				Layout.rightMargin: 8
			}
			// Order as in MacDock: Bluetooth, sound, network, battery, search, controls, bell.
			BarButton {
				icon: "bt"; visible: Bluetooth.defaultAdapter !== null && bar.on("bar-bt")
				opacity: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? 1 : 0.45
				onClicked: Shell.toggle("cc")
			}
			BarButton { visible: bar.on("bar-sound"); icon: (Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio && Pipewire.defaultAudioSink.audio.muted) ? "mute" : "vol"; onClicked: Shell.toggle("cc") }
			BarButton {
				// Wi-Fi fan when there is a Wi-Fi adapter, cable icon on wired-only computers.
				readonly property bool hasWifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
				visible: bar.on("bar-network")
				icon: hasWifi ? "wifi" : "ethernet"
				opacity: hasWifi && !Networking.wifiEnabled ? 0.45 : 1
				onClicked: Shell.toggle("cc")
			}
			BarButton { icon: "batt"; visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery && bar.on("bar-battery") }
			BarButton {
				visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery && bar.on("bar-battery") && bar.on("bar-battery-pct")
				label: visible ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""
			}
			BarButton { visible: Prefs.opt("dictation-menubar", false) === true && Prefs.showIsland; icon: "mic"; onClicked: Isle.view = Isle.view === "dictation" ? "" : "dictation" }
			BarButton { visible: bar.on("bar-search"); icon: "search"; onClicked: Shell.toggle("spotlight") }
			BarButton { visible: bar.on("bar-cc"); icon: "cc"; onClicked: Shell.toggle("cc") }
			BarButton { visible: bar.on("bar-bell"); icon: "bell"; opacity: Shell.doNotDisturb ? 0.45 : 1; onClicked: Shell.showNotes() }
			BarButton {
				label: bar.clockText
				onClicked: { const c = Prefs.opt("clock-click", "cc"); if (c === "calendar") Shell.run(["wacos-app", "calendar"]); else if (c === "notifications") Shell.showNotes(); else Shell.toggle("cc") }
			}
		}
		SystemClock { id: clock; precision: Prefs.opt("clock-seconds", false) === true ? SystemClock.Seconds : SystemClock.Minutes }
	}
}
