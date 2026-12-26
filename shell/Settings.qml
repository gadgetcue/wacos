import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// System Settings: a sidebar of sections on the left, the chosen section on the right.
LazyLoader {
	active: Shell.settingsOpen

	FloatingWindow {
		id: win
		title: "System Settings"
		implicitWidth: 920
		implicitHeight: 640
		minimumSize: Qt.size(760, 480)
		color: win.bg
		visible: true
		onClosed: Shell.settingsOpen = false

		readonly property color bg: Theme.dark ? "#1e1f24" : "#f3f3f6"
		readonly property color side: Theme.dark ? "#26272d" : "#e9e9ee"
		readonly property color card: Theme.dark ? "#2b2c33" : "#ffffff"
		readonly property color sep: Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
		property string page: Shell.settingsPage || "general"
		onPageChanged: Shell.settingsPage = page
		property string query: ""

		readonly property var sections: [
			{ id: "wifi", name: "Wi-Fi", icon: "wifi", tint: "#2f7bf6", group: 0 },
			{ id: "bluetooth", name: "Bluetooth", icon: "bt", tint: "#2f7bf6", group: 0 },
			{ id: "network", name: "Network", icon: "web", tint: "#2f7bf6", group: 0 },
			{ id: "battery", name: "Battery", icon: "batt", tint: "#34c759", group: 0 },
			{ id: "general", name: "General", icon: "settings", tint: "#8e8e93", group: 1 },
			{ id: "appearance", name: "Appearance", icon: "moon", tint: "#1c1c1f", group: 1 },
			{ id: "dock", name: "Desktop & Dock", icon: "apps", tint: "#1c1c1f", group: 1 },
			{ id: "displays", name: "Displays", icon: "display", tint: "#2f7bf6", group: 1 },
			{ id: "wallpaper", name: "Wallpaper", icon: "photos", tint: "#30b0c7", group: 1 },
			{ id: "notifications", name: "Notifications", icon: "bell", tint: "#ff3b30", group: 2 },
			{ id: "sound", name: "Sound", icon: "vol", tint: "#ff2d55", group: 2 },
			{ id: "lock", name: "Lock Screen", icon: "lock", tint: "#1c1c1f", group: 2 },
			{ id: "mac", name: "Mac Apps", icon: "mac", tint: "#8e8e93", group: 3 },
			{ id: "windows", name: "Windows Apps", icon: "win", tint: "#2f7bf6", group: 3 },
			{ id: "android", name: "Android Apps", icon: "android", tint: "#34c759", group: 3 },
			{ id: "about", name: "About", icon: "info", tint: "#8e8e93", group: 4 }
		]
		readonly property var current: sections.find(s => s.id === page) || sections[4]

		// ---------- facts gathered once ----------
		property var facts: ({})
		Process {
			running: true
			command: ["sh", "-c", ". /etc/os-release; echo \"os=$PRETTY_NAME\"; echo \"kernel=$(uname -r)\"; echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //')\"; echo \"cores=$(nproc)\"; echo \"mem=$(awk '/MemTotal/ {printf \"%.1f GB\", $2/1048576}' /proc/meminfo)\"; echo \"disk=$(df -h --output=avail,size / | tail -1 | awk '{print $1\" free of \"$2}')\"; echo \"host=$(hostname)\"; echo \"gpu=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -1 | cut -d: -f3- | sed 's/^ //')\"; echo \"darling=$(cat /opt/darling/VERSION 2>/dev/null)\"; echo \"wine=$(wine --version 2>/dev/null)\"; echo \"waydroid=$(waydroid --version 2>/dev/null)\"; echo \"waydroidInit=$([ -f /var/lib/waydroid/waydroid.cfg ] && echo yes || echo no)\"; echo \"ip=$(hostname -I 2>/dev/null | awk '{print $1}')\""]
			stdout: StdioCollector {
				onStreamFinished: {
					const f = {}
					for (const line of text.split("\n")) {
						const i = line.indexOf("=")
						if (i > 0) f[line.slice(0, i)] = line.slice(i + 1)
					}
					win.facts = f
				}
			}
		}
		property real brightness: 1
		Process {
			running: true
			command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
			stdout: StdioCollector { onStreamFinished: { const v = parseInt(text); if (!isNaN(v)) win.brightness = v / 100 } }
		}
		PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

		// ---------- building blocks ----------
		component Group: Rectangle {
			default property alias rows: inner.data
			property string title: ""
			Layout.fillWidth: true
			Layout.topMargin: title ? 22 : 0
			implicitHeight: inner.implicitHeight
			radius: 12
			color: win.card
			border.width: Theme.dark ? 0 : 1
			border.color: win.sep
			Text {
				visible: parent.title.length > 0
				anchors { bottom: parent.top; bottomMargin: 6; left: parent.left; leftMargin: 12 }
				text: parent.title; color: Theme.text2
				font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
			}
			ColumnLayout { id: inner; anchors { left: parent.left; right: parent.right } spacing: 0 }
		}
		component Row_: Item {
			id: row
			property string label: ""
			property string detail: ""
			property string value: ""
			property bool first: false
			default property alias control: slot.data
			Layout.fillWidth: true
			implicitHeight: Math.max(44, labels.implicitHeight + 16)
			Rectangle { visible: !row.first; anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 14 } height: 1; color: win.sep }
			Column {
				id: labels
				anchors { left: parent.left; leftMargin: 14; right: slot.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
				Text { width: parent.width; text: row.label; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 13 } }
				Text { width: parent.width; visible: row.detail.length > 0; text: row.detail; color: Theme.text2; wrapMode: Text.Wrap; font { family: Theme.font; pixelSize: 11 } }
			}
			Row {
				id: slot
				anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
				spacing: 8
				Text { visible: row.value.length > 0; anchors.verticalCenter: parent.verticalCenter; text: row.value; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			}
		}
		component Switch_: Rectangle {
			id: sw
			property bool on: false
			signal toggled(bool value)
			width: 40; height: 24; radius: 12
			color: on ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(0, 0, 0, 0.16))
			Behavior on color { ColorAnimation { duration: Theme.fast } }
			Rectangle {
				width: 20; height: 20; radius: 10; y: 2
				x: sw.on ? 18 : 2
				color: "#ffffff"
				Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			}
			MouseArea { anchors.fill: parent; onClicked: sw.toggled(!sw.on) }
		}
		component Slider_: Item {
			id: sl
			property real value: 0
			signal moved(real v)
			width: 220; height: 24
			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: parent.width; height: 6; radius: 3
				color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
				Rectangle { width: knob.x + 10; height: 6; radius: 3; color: Theme.accent }
			}
			Rectangle {
				id: knob
				width: 20; height: 20; radius: 10; y: 2
				x: Math.max(0, Math.min(1, sl.value)) * (sl.width - 20)
				color: "#ffffff"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.18)
			}
			MouseArea {
				anchors.fill: parent
				function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 10) / (width - 20)))) }
				onPressed: e => set(e)
				onPositionChanged: e => set(e)
			}
		}
		component Button_: Rectangle {
			id: b
			property string text: ""
			property bool primary: false
			signal clicked()
			width: bt.implicitWidth + 26; height: 26; radius: 13
			color: primary ? Theme.accent : (bma.containsMouse ? Theme.fillStrong : Theme.fill)
			scale: bma.pressed ? 0.97 : 1
			Text { id: bt; anchors.centerIn: parent; text: b.text; color: b.primary ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
			MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
		}
		component Picker: Row {
			id: pk
			property var options: []
			property var value
			signal picked(var v)
			spacing: 0
			Repeater {
				model: pk.options
				Rectangle {
					id: seg
					required property var modelData
					required property int index
					readonly property bool on: pk.value === modelData.value
					width: st.implicitWidth + 24; height: 26
					radius: 13
					color: on ? Theme.accent : "transparent"
					Text { id: st; anchors.centerIn: parent; text: seg.modelData.label; color: seg.on ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
					MouseArea { anchors.fill: parent; onClicked: pk.picked(seg.modelData.value) }
				}
			}
		}
		component Note: Text {
			Layout.fillWidth: true
			Layout.topMargin: 8
			Layout.leftMargin: 12
			Layout.rightMargin: 12
			wrapMode: Text.Wrap
			color: Theme.text2
			font { family: Theme.font; pixelSize: 12 }
		}

		// ---------- sidebar ----------
		Rectangle {
			id: sidebar
			anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
			width: 236
			color: win.side
			Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: win.sep }

			Rectangle {
				id: search
				x: 12; y: 12; width: parent.width - 24; height: 30; radius: 15
				color: Theme.fill
				Ico { id: sIco; name: "search"; size: 14; color: Theme.text2; x: 10; anchors.verticalCenter: parent.verticalCenter }
				TextInput {
					anchors { left: sIco.right; leftMargin: 7; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					clip: true
					onTextChanged: win.query = text
					Text { visible: !parent.text; text: "Search"; color: Theme.text2; font: parent.font }
				}
			}
			Flickable {
				anchors { top: search.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
				contentHeight: list.implicitHeight + 12
				clip: true
				boundsBehavior: Flickable.StopAtBounds
				Column {
					id: list
					x: 10; width: parent.width - 20
					// Signed-in person
					Rectangle {
						width: parent.width; height: 56; radius: 10
						color: "transparent"
						visible: win.query === ""
						Rectangle { id: av; x: 6; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20; color: Theme.accent; Ico { anchors.centerIn: parent; name: "user"; color: "#ffffff"; size: 22 } }
						Column {
							anchors { left: av.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
							Text { text: Shell.userName; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
							Text { text: "Local account"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
						}
					}
					Repeater {
						model: win.sections.filter(s => s.name.toLowerCase().includes(win.query.toLowerCase()))
						Item {
							id: entry
							required property var modelData
							required property int index
							width: list.width
							height: 32 + (gap ? 10 : 0)
							readonly property bool gap: win.query === "" && index > 0 && win.sections[index - 1].group !== modelData.group
							Rectangle {
								anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
								height: 32; radius: 8
								color: win.page === entry.modelData.id ? Theme.accent : (ema.containsMouse ? Theme.fill : "transparent")
								Rectangle {
									id: chip
									x: 6; anchors.verticalCenter: parent.verticalCenter
									width: 22; height: 22; radius: 6
									color: entry.modelData.tint
									Ico { anchors.centerIn: parent; name: entry.modelData.icon; color: "#ffffff"; size: 14; stroke: 1.9 }
								}
								Text {
									anchors { left: chip.right; leftMargin: 9; verticalCenter: parent.verticalCenter }
									text: entry.modelData.name
									color: win.page === entry.modelData.id ? Theme.accentText : Theme.text
									font { family: Theme.font; pixelSize: 13 }
								}
								MouseArea { id: ema; anchors.fill: parent; hoverEnabled: true; onClicked: win.page = entry.modelData.id }
							}
						}
					}
				}
			}
		}

		// ---------- content ----------
		Item {
			anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom }
			Text {
				id: heading
				x: 28; y: 18
				text: win.current.name
				color: Theme.text
				font { family: Theme.font; pixelSize: 20; weight: Font.Bold }
			}
			Flickable {
				anchors { top: heading.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom }
				contentHeight: pages.implicitHeight + 30
				clip: true
				boundsBehavior: Flickable.StopAtBounds
				Loader {
					id: pages
					x: 28; width: parent.width - 56
					sourceComponent: ({
						wifi: wifiPage, bluetooth: btPage, network: netPage, battery: battPage, general: generalPage,
						appearance: lookPage, dock: dockPage, displays: displayPage, wallpaper: wallPage,
						notifications: notifPage, sound: soundPage, lock: lockPage, mac: macPage,
						windows: winPage, android: androidPage, about: aboutPage
					})[win.page] || generalPage
				}
			}
		}

		// ---------- pages ----------
		Component {
			id: wifiPage
			ColumnLayout {
				id: wp
				spacing: 0
				readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
				readonly property var nets: device ? [...device.networks.values].sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
				property var asking: null
				Binding { target: wp.device; property: "scannerEnabled"; value: true; when: wp.device !== null }
				Group {
					Row_ {
						first: true; label: "Wi-Fi"
						detail: !Networking.wifiHardwareEnabled ? "Turned off by a hardware switch" : (wp.device ? "" : "No Wi-Fi adapter was found on this computer")
						Switch_ { on: Networking.wifiEnabled && wp.device !== null; opacity: wp.device ? 1 : 0.45; onToggled: v => Networking.wifiEnabled = v }
					}
				}
				Group {
					title: "Networks"
					visible: Networking.wifiEnabled && wp.device !== null
					Repeater {
						model: wp.nets
						Row_ {
							id: nr
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.name
							detail: modelData.connected ? "Connected" : (modelData.stateChanging ? "Connecting…" : (modelData.security === WifiSecurityType.Open ? "Open network" : (modelData.known ? "Saved" : "")))
							Ico { anchors.verticalCenter: parent.verticalCenter; visible: nr.modelData.security !== WifiSecurityType.Open; name: "lock"; size: 14; color: Theme.text2 }
							Ico { anchors.verticalCenter: parent.verticalCenter; name: "wifi"; size: 16; color: Theme.text; opacity: 0.35 + 0.65 * nr.modelData.signalStrength }
							Button_ {
								text: nr.modelData.connected ? "Disconnect" : "Connect"
								onClicked: {
									if (nr.modelData.connected) nr.modelData.disconnect()
									else if (nr.modelData.known || nr.modelData.security === WifiSecurityType.Open) nr.modelData.connect()
									else wp.asking = nr.modelData
								}
							}
							Button_ { visible: nr.modelData.known; text: "Forget"; onClicked: nr.modelData.forget() }
						}
					}
					Row_ { visible: wp.nets.length === 0; first: true; label: "Looking for networks…" }
				}
				Group {
					title: wp.asking ? "Password for “" + wp.asking.name + "”" : ""
					visible: wp.asking !== null
					Row_ {
						first: true; label: ""
						Rectangle {
							width: 240; height: 28; radius: 14; color: Theme.fill
							TextInput {
								id: psk
								anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
								verticalAlignment: TextInput.AlignVCenter
								echoMode: TextInput.Password
								color: Theme.text; font { family: Theme.font; pixelSize: 13 }
								clip: true
								// Ready for typing as soon as the password row appears.
								onVisibleChanged: if (visible) forceActiveFocus()
								onAccepted: join.clicked()
							}
						}
						Button_ { text: "Cancel"; onClicked: { psk.text = ""; wp.asking = null } }
						Button_ { id: join; primary: true; text: "Join"; onClicked: { if (psk.text.length >= 8) { wp.asking.connectWithPsk(psk.text); psk.text = ""; wp.asking = null } } }
					}
				}
			}
		}
		Component {
			id: btPage
			ColumnLayout {
				id: bp
				spacing: 0
				readonly property var adapter: Bluetooth.defaultAdapter
				Binding { target: bp.adapter; property: "discovering"; value: true; when: bp.adapter !== null && bp.adapter.enabled }
				Group {
					Row_ {
						first: true; label: "Bluetooth"
						detail: bp.adapter ? (bp.adapter.enabled ? "This computer is discoverable as “" + bp.adapter.name + "” while this page is open" : "") : "No Bluetooth adapter was found on this computer"
						Switch_ { on: bp.adapter ? bp.adapter.enabled : false; onToggled: v => { if (bp.adapter) bp.adapter.enabled = v } }
					}
				}
				Group {
					title: "Devices"
					visible: bp.adapter !== null && bp.adapter.enabled
					Repeater {
						model: bp.adapter ? [...bp.adapter.devices.values].sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)) : []
						Row_ {
							id: dr
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.name || modelData.address
							detail: modelData.connected ? ("Connected" + (modelData.batteryAvailable ? ", battery " + Math.round(modelData.battery * 100) + "%" : "")) : (modelData.pairing ? "Pairing…" : (modelData.paired ? "Not connected" : ""))
							Button_ {
								text: dr.modelData.connected ? "Disconnect" : (dr.modelData.paired ? "Connect" : "Pair")
								onClicked: {
									if (dr.modelData.connected) dr.modelData.disconnect()
									else if (dr.modelData.paired) dr.modelData.connect()
									else { dr.modelData.trusted = true; dr.modelData.pair() }
								}
							}
							Button_ { visible: dr.modelData.paired; text: "Forget"; onClicked: dr.modelData.forget() }
						}
					}
					Row_ { visible: !bp.adapter || bp.adapter.devices.values.length === 0; first: true; label: "Looking for devices…" }
				}
			}
		}
		Component {
			id: netPage
			ColumnLayout {
				spacing: 0
				Group {
					Repeater {
						model: Networking.devices.values
						Row_ {
							required property var modelData
							required property int index
							first: index === 0
							label: (modelData.type === DeviceType.Wifi ? "Wi-Fi" : "Ethernet") + " (" + modelData.name + ")"
							detail: modelData.address || ""
							value: modelData.connected ? "Connected" : "Not connected"
						}
					}
					Row_ { visible: Networking.devices.values.length === 0; first: true; label: "No network adapters were found" }
				}
				Group {
					title: "Details"
					Row_ { first: true; label: "IP address"; value: win.facts.ip || "None" }
					Row_ { label: "Computer name"; value: win.facts.host || "" }
				}
			}
		}
		Component {
			id: battPage
			ColumnLayout {
				spacing: 0
				readonly property var dev: UPower.displayDevice
				Group {
					Row_ {
						first: true; label: "Battery level"
						value: parent.parent.parent.dev && parent.parent.parent.dev.isLaptopBattery ? Math.round(parent.parent.parent.dev.percentage * 100) + "%" : "No battery"
					}
					Row_ { label: "Power source"; value: UPower.onBattery ? "Battery" : "Power adapter" }
				}
				Group {
					title: "Energy Mode"
					Row_ {
						first: true; label: "Mode"
						detail: "Low Power makes the battery last longer. High Power gives the best speed."
						Picker {
							options: PowerProfiles.hasPerformanceProfile
								? [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }, { label: "High Power", value: PowerProfile.Performance }]
								: [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }]
							value: PowerProfiles.profile
							onPicked: v => PowerProfiles.profile = v
						}
					}
				}
			}
		}
		Component {
			id: generalPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "About"; Button_ { text: "Open"; onClicked: win.page = "about" } }
					Row_ { label: "Software"; value: win.facts.os || "" }
					Row_ { label: "Storage"; value: win.facts.disk || "" }
				}
				Group {
					title: "Session"
					Row_ { first: true; label: "Lock the screen"; Button_ { text: "Lock Now"; onClicked: Shell.locked = true } }
					Row_ { label: "Restart the computer"; Button_ { text: "Restart…"; onClicked: Shell.run(["systemctl", "reboot"]) } }
					Row_ { label: "Shut down the computer"; Button_ { text: "Shut Down…"; onClicked: Shell.run(["systemctl", "poweroff"]) } }
				}
			}
		}
		Component {
			id: lookPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ {
						first: true; label: "Appearance"
						Picker { options: [{ label: "Light", value: false }, { label: "Dark", value: true }]; value: Prefs.dark; onPicked: v => Prefs.dark = v }
					}
					Row_ {
						label: "Accent colour"
						Row {
							spacing: 8
							Repeater {
								model: ["#3b8dff", "#a55eea", "#ff5fa2", "#ff5f57", "#ff9f0a", "#f7c600", "#34c759", "#8e8e93"]
								Rectangle {
									id: dot
									required property string modelData
									width: 20; height: 20; radius: 10; color: modelData
									border.width: Qt.colorEqual(Prefs.accent, modelData) ? 2 : 0
									border.color: Theme.text
									MouseArea { anchors.fill: parent; onClicked: Prefs.accent = dot.modelData }
								}
							}
						}
					}
				}
				Group {
					title: "Liquid Glass"
					Row_ {
						first: true; label: "Liquid Glass style"
						detail: "Bends what is behind the Dock, menu bar, panels and widgets at their edges. Off gives flat frosted glass."
						Switch_ { on: Prefs.glassLiquid; onToggled: v => Prefs.glassLiquid = v }
					}
					Row_ {
						label: "Clear"
						detail: "Drag toward Tinted for more blur and a stronger tint."
						Slider_ { value: Prefs.glassLevel / 100; onMoved: v => Prefs.glassLevel = Math.round(v * 100) }
					}
					Row_ {
						visible: Prefs.glassLiquid
						label: "Edge bending"
						Slider_ { value: Prefs.glassBend / 100; onMoved: v => Prefs.glassBend = Math.round(v * 100) }
					}
					Row_ {
						label: "Glass in app windows"
						Picker { options: [{ label: "Liquid", value: "liquid" }, { label: "Frosted", value: "frosted" }, { label: "Off", value: "off" }]; value: Prefs.appGlass; onPicked: v => Prefs.appGlass = v }
					}
					Row_ { label: "Glass rim"; Switch_ { on: Prefs.glassRim; onToggled: v => Prefs.glassRim = v } }
					Row_ { visible: Prefs.glassLiquid; label: "Remove grain"; Switch_ { on: !Prefs.glassGrain; onToggled: v => Prefs.glassGrain = !v } }
				}
			}
		}
		Component {
			id: dockPage
			ColumnLayout {
				spacing: 0
				Group {
					title: ""
					Row_ { first: true; label: "Dock size"; Slider_ { value: (Prefs.dockIcon - 36) / 36; onMoved: v => Prefs.dockIcon = Math.round(36 + v * 36) } }
					Row_ { label: "Magnification"; Switch_ { on: Prefs.magnify; onToggled: v => Prefs.magnify = v } }
				}
				Group {
					title: "Desktop"
					Row_ { first: true; label: "Show widgets on the desktop"; Switch_ { on: Prefs.showWidgets; onToggled: v => Prefs.showWidgets = v } }
					Row_ { label: "Show what is playing at the top of the screen"; Switch_ { on: Prefs.showIsland; onToggled: v => Prefs.showIsland = v } }
				}
			}
		}
		Component {
			id: displayPage
			ColumnLayout {
				spacing: 0
				Group {
					Repeater {
						model: Quickshell.screens
						Row_ {
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.model || modelData.name
							value: modelData.width + " × " + modelData.height
						}
					}
				}
				Group {
					title: "Brightness"
					Row_ {
						first: true; label: "Brightness"
						Slider_ { value: win.brightness; onMoved: v => { win.brightness = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) } }
					}
				}
			}
		}
		Component {
			id: wallPage
			ColumnLayout {
				id: wpg
				spacing: 0
				property var pictures: []
				Process {
					running: true
					command: ["sh", "-c", "ls -1 /usr/share/wacos/wallpapers/*.jpg /usr/share/wacos/wallpapers/*.png \"$HOME\"/Pictures/*.jpg \"$HOME\"/Pictures/*.png 2>/dev/null"]
					stdout: StdioCollector { onStreamFinished: wpg.pictures = text.split("\n").filter(l => l.length > 0) }
				}
				Note { Layout.topMargin: 0; text: "Pictures from your Pictures folder appear here too." }
				Flow {
					Layout.fillWidth: true
					Layout.topMargin: 12
					spacing: 12
					Repeater {
						model: [""].concat(wpg.pictures)
						Rectangle {
							id: thumb
							required property string modelData
							width: 188; height: 118; radius: 12
							color: win.card
							border.width: Prefs.wallpaper === modelData ? 3 : 0
							border.color: Theme.accent
							clip: true
							Image {
								anchors { fill: parent; margins: 3 }
								source: thumb.modelData === "" ? Qt.resolvedUrl("assets/wallpaper.jpg") : "file://" + thumb.modelData
								fillMode: Image.PreserveAspectCrop
								sourceSize.width: 376
								asynchronous: true
							}
							MouseArea { anchors.fill: parent; onClicked: Prefs.wallpaper = thumb.modelData }
						}
					}
				}
			}
		}
		Component {
			id: notifPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ {
						first: true; label: "Do Not Disturb"
						detail: "Notifications are kept but no banners are shown."
						Switch_ { on: Shell.doNotDisturb; onToggled: v => Shell.doNotDisturb = v }
					}
					Row_ {
						label: "Waiting notifications"; value: String(Shell.notifications.length)
						Button_ { text: "Clear All"; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
					}
				}
			}
		}
		Component {
			id: soundPage
			ColumnLayout {
				id: sp
				spacing: 0
				readonly property var sink: Pipewire.defaultAudioSink
				readonly property var source: Pipewire.defaultAudioSource
				Group {
					title: ""
					Row_ {
						first: true; label: "Output volume"
						Slider_ { value: sp.sink && sp.sink.audio ? sp.sink.audio.volume : 0; onMoved: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.volume = v } }
					}
					Row_ { label: "Mute"; Switch_ { on: sp.sink && sp.sink.audio ? sp.sink.audio.muted : false; onToggled: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.muted = v } } }
				}
				Group {
					title: "Output"
					Repeater {
						model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
						Row_ {
							id: or_
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.description || modelData.nickname || modelData.name
							Ico { visible: or_.modelData === sp.sink; name: "check"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
							Button_ { visible: or_.modelData !== sp.sink; text: "Use"; onClicked: Pipewire.preferredDefaultAudioSink = or_.modelData }
						}
					}
					Row_ { visible: !sp.sink; first: true; label: "No sound output was found" }
				}
				Group {
					title: "Input"
					Row_ {
						first: true; label: sp.source ? (sp.source.description || sp.source.name) : "No microphone was found"
						Slider_ { visible: sp.source !== null && sp.source.audio !== null; value: sp.source && sp.source.audio ? sp.source.audio.volume : 0; onMoved: v => { if (sp.source && sp.source.audio) sp.source.audio.volume = v } }
					}
				}
			}
		}
		Component {
			id: lockPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Lock the screen now"; detail: "You can also press Super + L."; Button_ { text: "Lock Now"; onClicked: Shell.locked = true } }
				}
			}
		}
		Component {
			id: macPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Mac app layer"; value: win.facts.darling ? "Installed (" + win.facts.darling + ")" : "Not installed" }
					Row_ { label: "Install an app"; detail: "Open a .dmg file and drag the app to Applications, as on a Mac. It then appears in Applications and Spotlight."; Button_ { text: "Open Applications Folder"; onClicked: Shell.run(["wacos-open", "--mac-applications"]) } }
					Row_ { label: "Refresh the list of installed Mac apps"; Button_ { text: "Refresh"; onClicked: Shell.run(["wacos-mac", "sync"]) } }
				}
				Note { text: "Apps made for Intel Macs run directly. Apps made only for Apple silicon are translated, which is slower. Some apps do not run yet." }
			}
		}
		Component {
			id: winPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Windows app layer"; value: win.facts.wine || "Not installed" }
					Row_ { label: "Install an app"; detail: "Open a .exe or .msi file. It is installed and added to Applications."; }
					Row_ { label: "Windows settings"; Button_ { text: "Open"; onClicked: Shell.run(["winecfg"]) } }
				}
			}
		}
		Component {
			id: androidPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Android app layer"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
					Row_ {
						label: "Android system"; value: win.facts.waydroidInit === "yes" ? "Ready" : "Not downloaded yet"
						detail: win.facts.waydroidInit === "yes" ? "" : "The Android system is about 1 GB and is downloaded once."
						Button_ { visible: win.facts.waydroidInit !== "yes"; text: "Set Up…"; onClicked: Shell.run(["wacos-android", "setup"]) }
					}
					Row_ { label: "Install an app"; detail: "Open an .apk file. It is installed and added to Applications."; }
				}
			}
		}
		Component {
			id: aboutPage
			ColumnLayout {
				spacing: 0
				Item {
					Layout.fillWidth: true
					implicitHeight: 120
					Column {
						anchors.centerIn: parent
						spacing: 6
						Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "logo"; size: 54; color: Theme.text; stroke: 1.5 }
						Text { anchors.horizontalCenter: parent.horizontalCenter; text: "WacOS"; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.Bold } }
						Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.facts.os || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					}
				}
				Group {
					Row_ { first: true; label: "Name"; value: win.facts.host || "" }
					Row_ { label: "Processor"; value: (win.facts.cpu || "") + (win.facts.cores ? " (" + win.facts.cores + " cores)" : "") }
					Row_ { label: "Graphics"; value: win.facts.gpu || "" }
					Row_ { label: "Memory"; value: win.facts.mem || "" }
					Row_ { label: "Storage"; value: win.facts.disk || "" }
					Row_ { label: "Kernel"; value: win.facts.kernel || "" }
				}
				Group {
					title: "App Support"
					Row_ { first: true; label: "Mac apps"; value: win.facts.darling || "Not installed" }
					Row_ { label: "Windows apps"; value: win.facts.wine || "Not installed" }
					Row_ { label: "Android apps"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
				}
			}
		}
	}
}
