import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Services.SystemTray
import "lib/Icons.js" as Icons

// The bar across the top: system menu, the front app's name and menus, status on the right.
Variants {
	model: Prefs.opt("bar-screens", "all") === "main" ? Quickshell.screens.slice(0, 1) : Quickshell.screens
	PanelWindow {
		id: bar
		required property var modelData
		screen: modelData
		visible: Prefs.opt("bar-show", true) !== false
		anchors { top: true; left: true; right: true }
		readonly property bool autoHide: Prefs.opt("bar-autohide", false) === true
		// Hidden, the bar keeps a 2 px strip at the top edge that brings it back.
		readonly property bool tucked: autoHide && !over.hovered && Shell.panel === ""
		property real shownH: tucked ? 2 : Theme.barHeight
		Behavior on shownH { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		implicitHeight: Math.round(shownH)
		exclusiveZone: autoHide || !visible ? 0 : Theme.barHeight
		readonly property int spread: Number(Prefs.opt("bar-spread", 0))
		// Order of the items on the right; an item this version adds later goes to the front.
		readonly property var items: {
			const all = ["readouts", "tray", "weather", "worldclock", "calendar", "bt", "sound", "network", "battery", "dictation", "search", "cc", "bell"], kept = (Prefs.opt("bar-order", []) || []).filter(i => all.indexOf(i) >= 0)
			return all.filter(i => kept.indexOf(i) < 0).concat(kept)
		}
		function remove(id) {
			if (id === "readouts") for (const k of ["cpu", "ram", "disk", "temp", "net"]) Prefs.setOpt("bar-" + k, false)
			else Prefs.setOpt("bar-" + id, false)
		}
		// Items the Island reaches step out of its way, as in macOS, and come back when it shrinks.
		readonly property bool islandHere: !!screen && screen.name === Isle.screenName
		readonly property real clearLeft: islandHere && Isle.reachLeft > 0 ? width / 2 - Isle.reachLeft - 4 : width
		readonly property real clearRight: islandHere && Isle.reachRight > 0 ? width / 2 + Isle.reachRight + 4 : 0
		function on(key, fallback) { return Prefs.opt(key, fallback === undefined ? true : fallback) !== false }
		readonly property string dateText: {
			const p = []
			if (on("clock-day")) p.push("ddd")
			if (on("clock-date")) p.push("d MMM")
			return p.length ? Qt.formatDateTime(clock.date, p.join(" ")) : ""
		}
		readonly property string timeText: {
			const secs = Prefs.opt("clock-seconds", false) === true ? ":ss" : ""
			return Qt.formatDateTime(clock.date, Prefs.opt("clock-24h", false) === true ? "HH:mm" + secs : "h:mm" + secs + " AP")
		}
		readonly property string clockText: (dateText ? dateText + "   " : "") + timeText
		readonly property bool dateApart: Prefs.opt("date-click", "same") !== "same"
		function openFrom(c) {
			if (c === "calendar") Shell.run(["wacos-app", "calendar"]); else if (c === "clock") Shell.run(["wacos-app", "clock"]); else if (c === "notifications") Shell.showNotes(); else Shell.toggle("cc")
		}
		// The Island sits in the middle of the bar, so on a narrow screen the right side closes up to stay clear of it.
		readonly property bool crowded: Prefs.showIsland && width < 1440
		readonly property string readouts: {
			const p = []
			// As in MacDock, a busy processor or full memory turns orange, then red.
			const heat = (text, v) => v > 90 ? "<font color='#ff6b60'>" + text + "</font>" : v > 80 ? "<font color='#ffb340'>" + text + "</font>" : text
			if (on("bar-cpu")) p.push(heat("CPU " + Shell.cpu + "%", Shell.cpu))
			if (on("bar-ram")) p.push(heat("RAM " + Shell.mem + "%", Shell.mem))
			if (on("bar-disk", false)) p.push("Disk " + Shell.disk + "%")
			if (on("bar-temp", false) && Shell.temp > 0) p.push(Shell.temp + "°C")
			if (on("bar-net", false)) {
				const m = Prefs.opt("bar-net-mode", "both"), arrows = on("bar-net-arrows")
				if (m !== "up") p.push((arrows ? "↓ " : "") + Shell.speed(Shell.netDown))
				if (m !== "down") p.push((arrows ? "↑ " : "") + Shell.speed(Shell.netUp))
			}
			if (on("bar-weather-text", false)) {
				const now = WeatherFeed.now
				if (now) p.push(WeatherFeed.city + " " + Math.round(now.current.temperature_2m) + "°")
			}
			if (!crowded) return p.join("&nbsp;&nbsp;&nbsp;")
			// two lines, as the small system monitors in the Mac menu bar do
			return [0, 1].map(r => p.filter((v, i) => i % 2 === r).join("&nbsp;&nbsp;")).filter(l => l).join("<br>")
		}
		readonly property bool weatherText: Prefs.opt("bar-weather-text", false) === true
		onWeatherTextChanged: if (weatherText) WeatherFeed.wanted = true
		Component.onCompleted: if (weatherText) WeatherFeed.wanted = true
		StatusPanel { id: status; screen: bar.modelData }
		// Opens a status menu under the thing that was clicked.
		function drop(name, item) { status.toggle(name, item.mapToItem(null, item.width / 2, 0).x) }
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.namespace: "wacos-menubar"
		BackgroundEffect.blurRegion: Region { item: tint }

		Rectangle { id: tint; anchors.fill: parent; color: Qt.rgba(0.05, 0.06, 0.09, 0.22); HoverHandler { id: over } }
		// A double click on the empty bar zooms the window in front, or puts it back.
		MouseArea { anchors.fill: tint; onDoubleClicked: { const w = Shell.activeWindow; if (w) Shell.wm("maximize " + w.id) } }

		// Menus are built when they open, so ticks and names are current.
		function confirm(title, text, button, cmd) { return () => status.confirm(title, text, button, () => Shell.run(cmd)) }
		function overview() { Shell.missionControl() }
		// A key combination sent to the app in front, for the Edit and View menus (Linux key codes).
		function press(codes) { return () => Shell.run(["wacos-key"].concat(codes)) }
		// A VPN shows as a network link of its own.
		property bool vpn: false
		Process {
			id: links
			command: ["sh", "-c", "ls /sys/class/net | grep -qE '^(tun|wg|tailscale|ppp|proton|nordlynx)' && echo 1 || echo 0"]
			stdout: StdioCollector { onStreamFinished: bar.vpn = text.trim() === "1" }
		}
		Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: bar.on("bar-network"); onTriggered: links.running = true }
		// MacDock's battery options: the percentage beside the icon, and how charging looks.
		function batteryChoices() {
			const look = Prefs.opt("battery-icon", 0), pct = bar.on("bar-battery-pct")
			return [
				{ text: "Show Percentage", check: pct, action: () => Prefs.setOpt("bar-battery-pct", !pct) },
				{ separator: true },
				{ head: "Battery Icon" }
			].concat(["Current", "Bolt Cut-out", "Green with White Bolt", "Bolt Beside", "Percentage Inside"].map((name, i) =>
				({ text: name, check: look === i, action: () => Prefs.setOpt("battery-icon", i) })),
				[{ separator: true }])
		}
		function hiddenItems() { return ["cpu", "tray", "weather", "worldclock", "calendar", "bt", "sound", "network", "battery", "search", "cc", "bell"].filter(k => Prefs.opt("bar-" + k, true) === false) }
		function systemMenu() {
			const autohide = Prefs.opt("dock-autohide", false) === true
			const m = [
				{ text: "About This Computer", action: () => Shell.run(["wacos-app", "about"]) },
				{ separator: true },
				{ text: "System Settings…", action: () => Shell.openSettings("") },
				{ text: "App Store…", action: () => Shell.run(["wacos-store"]) },
				{ separator: true },
				{ text: "All Apps", action: () => Shell.toggle("launchpad") },
				{ text: "Edit Widgets…", action: () => Shell.run(["qs", "-p", Quickshell.shellDir, "ipc", "call", "widgets", "gallery"]) },
				{ text: "Check for Updates…", action: () => Shell.openSettings("update") },
				{ text: "Auto-hide Dock", check: autohide, action: () => Prefs.setOpt("dock-autohide", !autohide) }
			]
			const gone = hiddenItems()
			if (gone.length) m.push({ text: "Restore All Menu Bar Icons", action: () => { for (const k of gone) Prefs.setOpt("bar-" + k, true) } })
			return m.concat([
				{ separator: true },
				{ text: "Force Quit…", action: () => Shell.run(["wacos-forcequit"]) },
				{ text: "Activity Monitor", action: () => Shell.run(["wacos-app", "activity"]) },
				{ separator: true },
				{ text: "Sleep", action: () => Shell.run(["systemctl", "suspend"]) },
				{ text: "Restart…", action: confirm("Restart this computer now?", "Apps you have open will be closed.", "Restart", ["systemctl", "reboot"]) },
				{ text: "Shut Down…", action: confirm("Shut down this computer now?", "Apps you have open will be closed.", "Shut Down", ["systemctl", "poweroff"]) },
				{ separator: true },
				{ text: "Lock Screen", key: "Super L", action: () => { Shell.locked = true } },
				{ text: "Log Out " + Shell.userName + "…", action: confirm("Log out now?", "Apps you have open will be closed.", "Log Out", ["qdbus6", "org.kde.KWin", "/Session", "org.kde.KWin.Session.quit"]) }
			])
		}
		function appMenu(title) {
			const w = Shell.activeWindow
			const name = Shell.activeAppName
			const none = !w
			const others = Shell.windows.filter(o => w && o.app !== w.app && !o.minimized)
			const edit = (text, key, codes) => ({ text: text, key: key, off: none, action: press(codes) })
			if (title === "app") return [
				{ text: "Hide " + name, off: none, action: () => Shell.wm("minimize " + w.id) },
				{ text: "Hide Others", off: others.length === 0, action: () => { for (const o of others) Shell.wm("minimize " + o.id) } },
				{ text: "Show All", off: Shell.minimisedWindows.length === 0, action: () => { for (const o of Shell.minimisedWindows) Shell.wm("activate " + o.id); if (w) Shell.wm("activate " + w.id) } },
				{ separator: true },
				{ text: "Quit " + name, off: none, action: () => { for (const o of Shell.windows) if (o.app === w.app) Shell.wm("close " + o.id) } }
			]
			if (title === "File") return [
				{ text: "New Window", off: !Shell.activeEntry, action: () => Shell.start(Shell.activeEntry) },
				edit("New Tab", "Ctrl T", ["29:1", "20:1", "20:0", "29:0"]),
				edit("Open…", "Ctrl O", ["29:1", "24:1", "24:0", "29:0"]),
				{ separator: true },
				{ text: "Close Window", key: "Ctrl W", off: none, action: () => Shell.wm("close " + w.id) },
				edit("Save", "Ctrl S", ["29:1", "31:1", "31:0", "29:0"]),
				{ separator: true },
				edit("Print…", "Ctrl P", ["29:1", "25:1", "25:0", "29:0"])
			]
			if (title === "Edit") return [
				edit("Undo", "Ctrl Z", ["29:1", "44:1", "44:0", "29:0"]),
				edit("Redo", "Ctrl Y", ["29:1", "21:1", "21:0", "29:0"]),
				{ separator: true },
				edit("Cut", "Ctrl X", ["29:1", "45:1", "45:0", "29:0"]),
				edit("Copy", "Ctrl C", ["29:1", "46:1", "46:0", "29:0"]),
				edit("Paste", "Ctrl V", ["29:1", "47:1", "47:0", "29:0"]),
				edit("Select All", "Ctrl A", ["29:1", "30:1", "30:0", "29:0"]),
				{ separator: true },
				edit("Find…", "Ctrl F", ["29:1", "33:1", "33:0", "29:0"])
			]
			if (title === "View") return [
				edit("Enter Full Screen", "F11", ["87:1", "87:0"]),
				{ separator: true },
				edit("Zoom In", "Ctrl +", ["29:1", "13:1", "13:0", "29:0"]),
				edit("Zoom Out", "Ctrl −", ["29:1", "12:1", "12:0", "29:0"]),
				edit("Actual Size", "Ctrl 0", ["29:1", "11:1", "11:0", "29:0"]),
				{ separator: true },
				edit("Reload", "F5", ["63:1", "63:0"])
			]
			if (title === "Window") {
				const m = [
					{ text: "Minimise", off: none, action: () => Shell.wm("minimize " + w.id) },
					{ text: "Zoom", off: none, action: () => Shell.wm("maximize " + w.id) },
					{ text: "Close Window", off: none, action: () => Shell.wm("close " + w.id) },
					{ separator: true },
					{ text: "Mission Control", action: () => overview() },
					{ text: "Show Desktop", action: () => Shell.wm("showdesktop on") },
					{ separator: true }
				]
				for (const o of Shell.windows.slice(0, 12)) {
					const id = o.id, t = o.title || Shell.prettify(o.app || "Window")
					m.push({ text: t.length > 46 ? t.slice(0, 45) + "…" : t, check: !!w && w.id === id, action: () => Shell.wm("activate " + id) })
				}
				if (Shell.windows.length === 0) m.push({ text: "No open windows", off: true })
				return m
			}
			// Help
			return [
				{ text: "Search", key: "Super Space", action: () => Shell.toggle("spotlight") },
				{ text: "Welcome to WacOS", action: () => Shell.run(["wacos-app", "welcome"]) },
				{ text: "What’s New", action: () => Shell.run(["env", "WACOS_ARGS=new", "wacos-app", "welcome"]) },
				{ text: "Apps from Other Systems", action: () => Shell.openSettings("mac") },
				{ separator: true },
				{ text: "System Settings…", action: () => Shell.openSettings("") },
				{ text: "About This Computer", action: () => Shell.run(["wacos-app", "about"]) }
			]
		}

		component BarButton: Rectangle {
			id: btn
			property alias label: txt.text
			property bool bold: false
			property string icon: ""
			property bool glyph: false   // the button holds a symbol of its own
			signal clicked()
			implicitWidth: (icon || glyph ? 18 : txt.implicitWidth) + (bar.crowded ? 12 : 18)
			implicitHeight: 22
			radius: 6
			color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
			Text {
				id: txt
				visible: !btn.icon && !btn.glyph
				anchors.centerIn: parent
				color: Theme.barText
				font { family: Theme.font; pixelSize: 13; weight: btn.bold ? Font.Bold : Font.Medium }
			}
			Ico { visible: !!btn.icon; anchors.centerIn: parent; name: btn.icon; color: Theme.barText; size: 17 }
			MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
		}

		RowLayout {
			opacity: bar.shownH > 12 ? 1 : 0
			anchors { left: parent.left; leftMargin: Math.max(0, Prefs.opt("bar-pad", 10) - 2); verticalCenter: parent.verticalCenter }
			spacing: 0
			BarButton { id: logo; icon: "logo"; onClicked: Shell.openMenu(logo.mapToItem(null, 0, 0).x, bar.systemMenu()) }
			BarButton { id: appBtn; label: Shell.activeAppName; bold: true; readonly property bool covered: 8 + x + width > bar.clearLeft; opacity: covered ? 0 : 1; enabled: !covered; onClicked: Shell.openMenu(appBtn.mapToItem(null, 0, 0).x, bar.appMenu("app")) }
			Repeater {
				model: bar.on("bar-menus") ? ["File", "Edit", "View", "Window", "Help"] : []
				BarButton {
					id: mb
					required property string modelData
					label: modelData
					readonly property bool covered: 8 + x + width > bar.clearLeft
					opacity: covered ? 0 : 1; enabled: !covered
					onClicked: Shell.openMenu(mb.mapToItem(null, 0, 0).x, bar.appMenu(modelData))
				}
			}
		}

		RowLayout {
			opacity: bar.shownH > 12 ? 1 : 0
			anchors { right: parent.right; rightMargin: Prefs.opt("bar-pad", 10); verticalCenter: parent.verticalCenter }
			spacing: 2
			// The items stand in the order chosen in Settings > Menu Bar; MacDock's own order is the default.
			Repeater {
				model: bar.items
				Loader {
					id: slot
					required property string modelData
					sourceComponent: ({ readouts: cReadouts, tray: cTray, weather: cWeather, worldclock: cWorldclock, calendar: cCalendar, bt: cBt, sound: cSound, network: cNetwork, battery: cBattery, dictation: cDictation, search: cSearch, cc: cControls, bell: cBell })[modelData] || null
					visible: item !== null && item.wanted
					readonly property bool covered: parent.x + x < bar.clearRight
					opacity: covered ? 0 : 1
					enabled: !covered
					Behavior on opacity { enabled: Theme.motion; NumberAnimation { duration: Theme.fast } }
					Layout.preferredWidth: visible ? item.implicitWidth : 0
					Layout.leftMargin: visible ? bar.spread : 0
					// A right click offers to take the item away, unless the bar is locked.
					MouseArea {
						anchors.fill: parent; acceptedButtons: Qt.RightButton; visible: slot.modelData !== "tray"
						onClicked: Shell.openMenu(slot.mapToItem(null, 0, 0).x, (slot.modelData === "battery" ? bar.batteryChoices() : []).concat([
							{ text: "Remove from Menu Bar", off: Prefs.opt("bar-lock", false) === true, action: () => bar.remove(slot.modelData) },
							{ separator: true },
							{ text: "Menu Bar Settings…", action: () => Shell.openSettings("menubar") }
						]))
					}
				}
			}
			// Orange while something records from a microphone, as on the Mac.
			Rectangle {
				visible: Prefs.opt("cc-privacy", true) !== false && Pipewire.nodes.values.some(n => n.isStream && n.audio && !n.isSink && n.properties["stream.capture.sink"] !== "true" && n.properties["stream.monitor"] !== "true")
				Layout.alignment: Qt.AlignVCenter; Layout.leftMargin: 6
				width: 7; height: 7; radius: 4; color: "#ff9f0a"
			}
			// The date and the time open their own things when Settings > Menu Bar says so.
			BarButton {
				visible: bar.dateApart && bar.dateText !== ""
				label: bar.dateText
				Layout.leftMargin: bar.spread
				onClicked: bar.openFrom(Prefs.opt("date-click", "same"))
			}
			BarButton {
				label: bar.dateApart ? bar.timeText : bar.clockText
				Layout.leftMargin: bar.dateApart ? 0 : bar.spread
				onClicked: bar.openFrom(Prefs.opt("clock-click", "cc"))
			}
		}
		Component {
			id: cReadouts
			Text {
				readonly property bool wanted: text.length > 0
				text: bar.readouts
				textFormat: Text.StyledText
				color: Theme.barText; rightPadding: bar.crowded ? 2 : 8
				lineHeight: bar.crowded ? 0.92 : 1; horizontalAlignment: Text.AlignRight
				font { family: Theme.font; weight: Font.Medium; pixelSize: bar.crowded ? 9 : 12; features: ({ tnum: 1 }) }
			}
		}
		Component {
			id: cBt
			BarButton {
				readonly property var bt: Bluetooth.defaultAdapter
				readonly property bool wanted: bt !== null && bar.on("bar-bt")
				glyph: true
				StatusGlyph { anchors.centerIn: parent; kind: "bt"; off: !parent.bt || !parent.bt.enabled; linked: !!parent.bt && parent.bt.devices.values.some(d => d.connected) }
				onClicked: bar.drop("bt", this)
			}
		}
		Component {
			id: cSound
			BarButton {
				readonly property bool wanted: bar.on("bar-sound")
				readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
				glyph: true
				StatusGlyph { anchors.centerIn: parent; kind: "sound"; value: parent.audio ? parent.audio.volume : 0; off: !!parent.audio && parent.audio.muted }
				onClicked: bar.drop("sound", this)
				// The wheel over the speaker changes the volume, as on the Mac.
				WheelHandler { onWheel: e => { const a = Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.audio; if (a) a.volume = Math.max(0, Math.min(1, a.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))) } }
			}
		}
		Component {
			id: cNetwork
			Row {
				id: net
				readonly property bool wanted: bar.on("bar-network")
				// Wi-Fi fan when there is a Wi-Fi adapter, cable icon on wired-only computers.
				readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
				readonly property var current: wifi ? wifi.networks.values.find(n => n.connected) || null : null
				// A blue capsule beside the network symbol while a VPN is up.
				Rectangle {
					visible: bar.vpn; anchors.verticalCenter: parent.verticalCenter
					width: 25; height: 13; radius: 4; color: "#0a84ff"
					Text { anchors.centerIn: parent; text: "VPN"; color: "#ffffff"; font { family: Theme.font; pixelSize: 8; weight: Font.ExtraBold } }
				}
				BarButton {
					glyph: true; icon: net.wifi ? "" : "ethernet"
					StatusGlyph { visible: !!net.wifi; anchors.centerIn: parent; kind: "wifi"; off: !Networking.wifiEnabled || !net.current; value: net.current ? net.current.signalStrength : 0 }
					onClicked: bar.drop("wifi", net)
				}
			}
		}
		// The percentage stands to the left of the battery, as on macOS.
		Component {
			id: cBattery
			Rectangle {
				id: batt
				readonly property bool wanted: Battery.here && bar.on("bar-battery")
				readonly property int look: Prefs.opt("battery-icon", 0)
				readonly property bool numbered: bar.on("bar-battery-pct") && look !== 4
				implicitWidth: battRow.implicitWidth + 14; implicitHeight: 22; radius: 6
				color: bma.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
				Row {
					id: battRow
					anchors.centerIn: parent; spacing: 5
					Text {
						visible: batt.numbered; anchors.verticalCenter: parent.verticalCenter
						text: Battery.here ? Math.round(Battery.dev.percentage * 100) + "%" : ""
						color: Theme.barText; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: ({ tnum: 1 }) }
					}
					BatteryGlyph {
						anchors.verticalCenter: parent.verticalCenter
						level: Battery.here ? Battery.dev.percentage : 1
						charging: Battery.charging; onAc: !UPower.onBattery
						saver: PowerProfiles.profile === PowerProfile.PowerSaver
						rapid: Battery.charging && Battery.rapid; look: batt.look
					}
				}
				MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: bar.drop("battery", batt) }
			}
		}
		Component { id: cDictation; BarButton { readonly property bool wanted: Prefs.opt("dictation-menubar", false) === true && Prefs.showIsland; icon: "mic"; onClicked: Isle.view = Isle.view === "dictation" ? "" : "dictation" } }
		Component {
			id: cWeather
			BarButton {
				readonly property bool wanted: bar.on("bar-weather")
				readonly property string temp: WeatherFeed.now ? Math.round(WeatherFeed.now.current.temperature_2m) + "°" : ""
				label: temp
				icon: temp === "" ? (Icons.paths["cloud"] ? "cloud" : "sun") : ""
				onClicked: bar.drop("weather", this)
				onWantedChanged: if (wanted) WeatherFeed.wanted = true
				Component.onCompleted: if (wanted) WeatherFeed.wanted = true
			}
		}
		Component { id: cWorldclock; BarButton { readonly property bool wanted: bar.on("bar-worldclock"); icon: "clock"; onClicked: bar.drop("worldclock", this) } }
		Component { id: cCalendar; BarButton { readonly property bool wanted: bar.on("bar-calendar"); icon: "cal"; onClicked: bar.drop("calendar", this) } }
		Component { id: cSearch; BarButton { readonly property bool wanted: bar.on("bar-search"); icon: "search"; onClicked: Shell.toggle("spotlight") } }
		Component { id: cControls; BarButton { readonly property bool wanted: bar.on("bar-cc"); icon: "cc"; onClicked: Shell.toggle("cc") } }
		Component { id: cBell; BarButton { readonly property bool wanted: bar.on("bar-bell"); icon: "bell"; opacity: Shell.doNotDisturb ? 0.45 : 1; onClicked: Shell.showNotes() } }
		// Icons that apps put in the bar themselves (chat apps, cloud storage and so on).
		Component {
			id: cTray
			Row {
				readonly property var shown: bar.on("bar-tray") ? SystemTray.items.values.filter(i => (Prefs.opt("tray-hidden", []) || []).indexOf(i.id) < 0) : []
				readonly property bool wanted: shown.length > 0
				spacing: 2
				Repeater {
					model: parent.shown
					Rectangle {
						id: ti
						required property var modelData
						width: 28; height: 22; radius: 6
						color: tma.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
						Image { anchors.centerIn: parent; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: ti.modelData.icon; fillMode: Image.PreserveAspectFit }
						MouseArea {
							id: tma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
							onClicked: e => {
								const p = ti.mapToItem(null, 0, 0)
								if (e.button === Qt.MiddleButton) ti.modelData.secondaryActivate()
								else if (ti.modelData.hasMenu && (e.button === Qt.RightButton || ti.modelData.onlyMenu)) ti.modelData.display(bar, p.x, Theme.barHeight + 2)
								else ti.modelData.activate()
							}
							onWheel: e => ti.modelData.scroll(e.angleDelta.y, false)
						}
					}
				}
			}
		}
		SystemClock { id: clock; precision: Prefs.opt("clock-seconds", false) === true ? SystemClock.Seconds : SystemClock.Minutes }
	}
}
