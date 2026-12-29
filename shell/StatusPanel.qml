import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Networking
import "controls"

// The menu bar's own menus, as in MacDock: one glass panel under the status icon that was clicked
// (Wi-Fi, Bluetooth, Sound, Battery, Calendar, Weather, World Clock), and the "are you sure?" alert
// used by Restart, Shut Down and Log Out. Clicking anywhere else or pressing Escape closes it.
PanelWindow {
	id: sp
	property string kind: ""         // what is open, "" when closed
	property string shown: ""        // stays while the panel fades out
	property real anchorX: 0         // middle of the icon that was clicked
	property var ask: null           // { title, text, button, run } for the alert

	function toggle(name, x) { if (kind === name) { close(); return } Shell.close(); ask = null; anchorX = x; shown = name; kind = name }
	function confirm(title, text, button, run) { Shell.close(); ask = { title: title, text: text, button: button, run: run }; shown = "ask"; kind = "ask" }
	function close() { kind = "" }
	function openSettings(page) { close(); Shell.openSettings(page) }
	function openApp(name) { close(); Shell.run(["wacos-app", name]) }

	Connections { target: Shell; function onPanelChanged() { if (Shell.panel !== "") sp.close() } }

	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	visible: kind !== "" || card.opacity > 0.01
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-status"
	WlrLayershell.keyboardFocus: kind !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: kind !== "" ? cardBlur : null   // none while leaving: the glass effect fades it out
	Region { id: cardBlur; item: card; radius: card.radius }

	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: sp.close() }
	Shortcut { sequence: "Escape"; onActivated: sp.close() }
	PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio) }

	// ---------- pieces ----------
	component Title: Item {
		id: tt
		property string text
		property string value: ""
		property bool switchable: false
		property bool on: false
		signal flipped(bool v)
		width: parent.width; height: 30
		Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: tt.text; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
		Text { visible: tt.value !== ""; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: tt.value; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		WSwitch { visible: tt.switchable; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } on: tt.on; onToggled: v => tt.flipped(v) }
	}
	component Sep: Item {
		width: parent.width; height: 11
		Rectangle { anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
	}
	component Head: Text {
		x: 8; topPadding: 2; bottomPadding: 3
		color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
	}
	component Info: Item {
		id: inf
		property string label
		property string value
		width: parent.width; height: 22
		Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: inf.label; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		Text {
			anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
			width: Math.min(implicitWidth, inf.width - 110); elide: Text.ElideRight
			textFormat: Text.PlainText; text: inf.value; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
		}
	}
	// A row that does something. With an icon it wears a round badge that fills with the accent when on.
	component Row_: Rectangle {
		id: rw
		property string text
		property string detail: ""
		property string icon: ""
		property bool on: false
		property bool check: false
		property string draw: ""      // an outline of its own, for symbols the shared set lacks
		signal picked()
		width: parent.width; height: icon !== "" ? 34 : 26; radius: 8
		color: ma.containsMouse ? Theme.fill : "transparent"
		Ico { visible: rw.check && rw.icon === ""; x: 6; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 12; stroke: 2.2 }
		Rectangle {
			visible: rw.icon !== ""
			x: 6; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: 13
			color: rw.on ? Theme.accent : Theme.fillStrong
			Ico { visible: rw.draw === ""; anchors.centerIn: parent; name: rw.icon; size: 14; color: rw.on ? "#ffffff" : Theme.text }
			Shape {
				visible: rw.draw !== ""
				anchors.centerIn: parent; width: 24; height: 24; scale: 14 / 24
				preferredRendererType: Shape.CurveRenderer
				ShapePath { strokeColor: rw.on ? "#ffffff" : Theme.text; strokeWidth: 2; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"; PathSvg { path: rw.draw } }
			}
		}
		Text {
			x: rw.icon !== "" ? 40 : 24; anchors.verticalCenter: parent.verticalCenter
			width: rw.width - x - (det.visible ? det.width + 14 : 8); elide: Text.ElideRight
			textFormat: Text.PlainText; text: rw.text; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
		}
		Text {
			id: det; visible: rw.detail !== ""
			anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
			text: rw.detail; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
		}
		MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: rw.picked() }
	}
	component Level: Item {
		id: lv
		property string low
		property string high
		property real value: 0
		signal moved(real v)
		width: parent.width; height: 30
		Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: lv.low; size: 14; color: Theme.text2 }
		WSlider { x: 28; width: parent.width - 58; anchors.verticalCenter: parent.verticalCenter; value: lv.value; onMoved: v => lv.moved(v) }
		Ico { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: lv.high; size: 15; color: Theme.text2 }
	}

	Glass {
		id: card
		strong: true
		radius: sp.shown === "ask" ? 20 : 16
		width: sp.shown === "ask" ? 280 : 280
		height: Math.min(sp.height - Theme.barHeight - 20, (body.item ? body.item.implicitHeight : 0) + 16)
		x: sp.shown === "ask" ? Math.round((sp.width - width) / 2) : Math.max(8, Math.min(Math.round(sp.anchorX - width / 2), sp.width - width - 8))
		y: sp.shown === "ask" ? Math.round((sp.height - height) / 3) : Theme.barHeight + 4
		opacity: sp.kind !== "" ? 1 : 0
		scale: sp.kind !== "" || !Theme.menuAnim ? 1 : 0.97
		property real slide: sp.kind !== "" ? 0 : -Theme.popSlide
		transform: Translate { y: sp.shown === "ask" ? 0 : card.slide }
		Behavior on slide { NumberAnimation { duration: sp.kind !== "" ? Theme.popOpen : Theme.popClose; easing.type: sp.kind !== "" ? Easing.OutCubic : Easing.Linear } }
		transformOrigin: sp.shown === "ask" ? Item.Center : Item.Top
		Behavior on opacity { NumberAnimation { duration: sp.kind !== "" ? Theme.popOpen : Theme.popClose; easing.type: sp.kind !== "" ? Easing.OutCubic : Easing.Linear } }
		Behavior on scale { NumberAnimation { duration: sp.kind !== "" ? Theme.popOpen : Theme.popClose; easing.type: sp.kind !== "" ? Easing.OutCubic : Easing.Linear } }
		MouseArea { anchors.fill: parent }
		Flickable {
			anchors { fill: parent; margins: 8 }
			contentHeight: body.item ? body.item.implicitHeight : 0
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			Loader {
				id: body
				width: parent.width
				active: sp.visible
				sourceComponent: ({ wifi: wifiPanel, bt: btPanel, sound: soundPanel, battery: batteryPanel, calendar: calendarPanel, weather: weatherPanel, worldclock: clockPanel, ask: askPanel })[sp.shown] || null
			}
		}
	}

	// ---------- Wi-Fi ----------
	Component {
		id: wifiPanel
		Column {
			id: wf
			readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
			readonly property var wired: Networking.devices.values.find(d => d.type !== DeviceType.Wifi && d.connected) || null
			readonly property var nets: device ? [...device.networks.values].sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)).slice(0, 10) : []
			readonly property var current: nets.find(n => n.connected) || null
			property var asking: null
			Component.onCompleted: if (device) device.scannerEnabled = true
			Component.onDestruction: if (device) device.scannerEnabled = false
			Title { text: "Wi-Fi"; switchable: wf.device !== null; on: Networking.wifiEnabled; onFlipped: v => Networking.wifiEnabled = v }
			Info { visible: wf.wired !== null; label: "Ethernet"; value: "Connected" }
			Info {
				label: wf.device ? (wf.current ? "Connected" : "Status") : "Wi-Fi"
				value: !wf.device ? "Not available" : wf.current ? wf.current.name : Networking.wifiEnabled ? "Not connected" : "Off"
			}
			Sep { visible: list.visible }
			Head { visible: list.visible; text: "NETWORKS" }
			Column {
				id: list
				width: parent.width
				visible: wf.device !== null && Networking.wifiEnabled
				Repeater {
					model: wf.nets
					Row_ {
						required property var modelData
						text: modelData.name
						check: modelData.connected
						detail: modelData.connected ? "Disconnect" : modelData.stateChanging ? "Connecting…"
							: (modelData.known ? "Saved  " : modelData.security === WifiSecurityType.Open ? "Open  " : "Secured  ") + Math.round(modelData.signalStrength * 100) + "%"
						onPicked: {
							if (modelData.connected) modelData.disconnect()
							else if (modelData.known || modelData.security === WifiSecurityType.Open) modelData.connect()
							else wf.asking = modelData
						}
					}
				}
				Info { visible: wf.nets.length === 0; label: "Networks"; value: "Scanning…" }
			}
			Column {
				width: parent.width
				visible: wf.asking !== null
				spacing: 6
				Sep {}
				Head { text: wf.asking ? "Password for “" + wf.asking.name + "”" : "" }
				Row {
					x: 8; spacing: 6
					WField { id: psk; width: parent.parent.width - 82; secret: true; placeholder: "Password"; onVisibleChanged: if (visible) input.forceActiveFocus(); onAccepted: join.clicked() }
					WButton { id: join; primary: true; text: "Join"; enabled: psk.text.length >= 8; onClicked: if (psk.text.length >= 8) { wf.asking.connectWithPsk(psk.text); psk.text = ""; wf.asking = null } }
				}
			}
			Sep {}
			Row_ { text: "Wi-Fi Settings…"; onPicked: sp.openSettings("wifi") }
		}
	}

	// ---------- Bluetooth ----------
	Component {
		id: btPanel
		Column {
			id: bt
			readonly property var adapter: Bluetooth.defaultAdapter
			readonly property var devices: adapter ? adapter.devices.values : []
			readonly property var mine: devices.filter(d => d.paired)
			readonly property var near: devices.filter(d => !d.paired && d.name && d.name.replace(/[-:]/g, "") !== (d.address || "").replace(/:/g, "")).slice(0, 8)
			Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false
			Title { text: "Bluetooth"; switchable: bt.adapter !== null; on: !!bt.adapter && bt.adapter.enabled; onFlipped: v => bt.adapter.enabled = v }
			Info { visible: !bt.adapter || !bt.adapter.enabled; label: bt.adapter ? "Status" : "Bluetooth"; value: bt.adapter ? "Off" : "Not available" }
			Column {
				width: parent.width
				visible: !!bt.adapter && bt.adapter.enabled
				Sep {}
				Head { text: "MY DEVICES" }
				Repeater {
					model: bt.mine
					Row_ {
						required property var modelData
						icon: "bt"; on: modelData.connected
						text: modelData.name || modelData.address
						detail: modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%  " : "") + "Disconnect" : "Connect"
						onPicked: modelData.connected ? modelData.disconnect() : modelData.connect()
					}
				}
				Info { visible: bt.mine.length === 0; label: "Devices"; value: "None paired" }
				Head { visible: bt.near.length > 0; text: "NEARBY DEVICES"; topPadding: 8 }
				Repeater {
					model: bt.near
					Row_ {
						required property var modelData
						icon: "bt"
						text: modelData.name
						detail: modelData.pairing ? "Pairing…" : "Pair"
						onPicked: modelData.pair()
					}
				}
				Row_ { text: bt.adapter && bt.adapter.discovering ? "Scanning…" : "Scan for Devices"; onPicked: bt.adapter.discovering = !bt.adapter.discovering }
			}
			Sep {}
			Row_ { text: "Bluetooth Settings…"; onPicked: sp.openSettings("bluetooth") }
		}
	}

	// ---------- Sound ----------
	Component {
		id: soundPanel
		Column {
			id: sd
			readonly property var sink: Pipewire.defaultAudioSink
			readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
			readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
			readonly property var apps: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio).slice(0, 6)
			function title(n) { return n.description || n.nickname || n.name }
			Title { text: "Sound"; value: sd.sink && sd.sink.audio ? Math.round(sd.sink.audio.volume * 100) + "%" : "" }
			Level {
				visible: !!sd.sink && !!sd.sink.audio
				low: "mute"; high: "vol"
				value: sd.sink && sd.sink.audio ? sd.sink.audio.volume : 0
				onMoved: v => { sd.sink.audio.muted = false; sd.sink.audio.volume = v }
			}
			Info { visible: !sd.sink; label: "Output"; value: "No audio device" }
			Row_ { visible: !!sd.sink && !!sd.sink.audio; text: "Mute"; check: !!sd.sink && !!sd.sink.audio && sd.sink.audio.muted; onPicked: sd.sink.audio.muted = !sd.sink.audio.muted }
			Sep { visible: sd.apps.length > 0 }
			Head { visible: sd.apps.length > 0; text: "APPS" }
			Repeater {
				model: sd.apps
				Column {
					id: av
					required property var modelData
					width: parent.width
					Text { x: 8; width: parent.width - 16; elide: Text.ElideRight; text: av.modelData.properties["application.name"] || sd.title(av.modelData); color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Level { low: "mute"; high: "vol"; value: av.modelData.audio ? av.modelData.audio.volume : 0; onMoved: v => av.modelData.audio.volume = v }
				}
			}
			Sep {}
			Head { text: "OUTPUT" }
			Repeater {
				model: sd.outputs
				Row_ { required property var modelData; icon: "vol"; on: modelData === sd.sink; text: sd.title(modelData); onPicked: Pipewire.preferredDefaultAudioSink = modelData }
			}
			Info { visible: sd.outputs.length === 0; label: "Devices"; value: "None found" }
			Head { visible: sd.inputs.length > 0; text: "INPUT"; topPadding: 8 }
			Repeater {
				model: sd.inputs
				Row_ { required property var modelData; check: modelData === Pipewire.defaultAudioSource; text: sd.title(modelData); onPicked: Pipewire.preferredDefaultAudioSource = modelData }
			}
			Sep {}
			Row_ { text: "Sound Settings…"; onPicked: sp.openSettings("sound") }
		}
	}

	// ---------- Battery ----------
	Component {
		id: batteryPanel
		Column {
			id: bp
			readonly property var dev: UPower.displayDevice
			readonly property bool here: !!dev && dev.isLaptopBattery
			readonly property var others: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.devices.values.filter(d => d.connected && d.batteryAvailable) : []
			function span(s) { const m = Math.round(s / 60); return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min" }
			Title { text: "Battery"; value: bp.here ? Math.round(bp.dev.percentage * 100) + "%" : "" }
			Info { visible: !bp.here; label: "Battery"; value: "None detected" }
			Info {
				visible: bp.here
				label: "Status"
				value: !bp.here ? "" : bp.dev.state === UPowerDeviceState.Charging ? "Charging" : UPower.onBattery ? "On battery"
					: bp.dev.percentage >= 0.995 ? "Fully charged" : "Not charging"
			}
			Info { label: "Power Source"; value: UPower.onBattery ? "Battery" : "Power Adapter" }
			Info {
				readonly property real secs: bp.here ? (UPower.onBattery ? bp.dev.timeToEmpty : bp.dev.timeToFull) : 0
				visible: secs > 0
				label: UPower.onBattery ? "Time remaining" : "Time to full"
				value: bp.span(secs)
			}
			// Laptops with charging modes get MacDock's three tiles; the rest get the Low Power Mode switch.
			readonly property bool modes: (Battery.canConserve || Battery.canRapid) && Prefs.opt("bar-lenovo", true) === true
			Component.onCompleted: { Battery.refresh(); Battery.refreshPhones() }
			Sep {}
			Row_ {
				visible: bp.modes && Battery.canConserve
				text: "Conservation Mode"; icon: "leaf"; on: Battery.conserving; detail: on ? "On" : "Off"
				onPicked: Battery.setMode(Battery.conserving ? "Standard" : "Long_Life")
			}
			Row_ {
				visible: bp.modes && Battery.canRapid
				text: "Rapid Charge"; icon: "bolt"; draw: "M13.5 2L6 13.5h4.6L9.5 22 18 10h-4.8z"; on: Battery.rapid; detail: on ? "On" : "Off"
				onPicked: Battery.setMode(Battery.rapid ? "Standard" : "Fast")
			}
			Row_ {
				visible: bp.modes
				text: "Battery Saver"; icon: "leaf"; draw: "M3 8.5h15v7H3zM20.5 10.5v3M7.5 12h6M10.5 9v6"
				on: PowerProfiles.profile === PowerProfile.PowerSaver; detail: on ? "On" : "Off"
				onPicked: PowerProfiles.profile = on ? PowerProfile.Balanced : PowerProfile.PowerSaver
			}
			Title {
				visible: !bp.modes
				text: "Low Power Mode"; switchable: true
				on: PowerProfiles.profile === PowerProfile.PowerSaver
				onFlipped: v => PowerProfiles.profile = v ? PowerProfile.PowerSaver : PowerProfile.Balanced
			}
			Row_ {
				visible: bp.here
				text: "Extreme Saver"; icon: "batt"; on: Battery.extreme; detail: on ? "On" : "Off"
				onPicked: Battery.setExtreme(!Battery.extreme)
			}
			Sep { visible: bp.others.length + Battery.phones.length > 0 }
			Repeater {
				model: bp.others
				Info { required property var modelData; label: modelData.name; value: Math.round(modelData.battery * 100) + "%" }
			}
			Repeater {
				model: Battery.phones
				Info { required property var modelData; label: modelData.name; value: modelData.battery + "%" }
			}
			Sep {}
			Row_ { text: "Battery Settings…"; onPicked: sp.openSettings("battery") }
		}
	}

	// ---------- Calendar ----------
	Component {
		id: calendarPanel
		Column {
			id: cal
			readonly property date today: new Date()
			property int year: today.getFullYear()
			property int month: today.getMonth()
			readonly property int first: 0   // Sunday, as in the calendar widget
			readonly property int lead: (new Date(year, month, 1).getDay() - first + 7) % 7
			function step(n) { const d = new Date(year, month + n, 1); year = d.getFullYear(); month = d.getMonth() }
			Item {
				width: parent.width; height: 30
				Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: Qt.locale().standaloneMonthName(cal.month) + " " + cal.year; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
				Row {
					anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
					Repeater {
						model: [{ icon: "back", go: -1 }, { icon: "fwd", go: 1 }]
						Rectangle {
							id: nav
							required property var modelData
							width: 26; height: 22; radius: 7; color: nm.containsMouse ? Theme.fill : "transparent"
							Ico { anchors.centerIn: parent; name: nav.modelData.icon; size: 13 }
							MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; onClicked: cal.step(nav.modelData.go) }
						}
					}
				}
			}
			Grid {
				x: (parent.width - width) / 2
				columns: 7
				Repeater {
					model: 7
					Text { required property int index; width: 36; height: 20; horizontalAlignment: Text.AlignHCenter; text: "SMTWTFS".charAt((cal.first + index) % 7); color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
				}
				Repeater {
					model: 42
					Item {
						id: day
						required property int index
						readonly property date d: new Date(cal.year, cal.month, index - cal.lead + 1)
						readonly property bool mine: d.getMonth() === cal.month
						readonly property bool now: mine && d.toDateString() === cal.today.toDateString()
						width: 36; height: 28
						Rectangle { visible: day.now; anchors.centerIn: parent; width: 24; height: 24; radius: 12; color: "#ff453a" }
						Text { anchors.centerIn: parent; text: day.d.getDate(); color: day.now ? "#ffffff" : Theme.text; opacity: day.mine ? 1 : 0.3; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: ({ tnum: 1 }) } }
					}
				}
			}
			Sep {}
			Row_ { text: "Open Calendar"; onPicked: sp.openApp("calendar") }
		}
	}

	// ---------- Weather ----------
	Component {
		id: weatherPanel
		Column {
			id: wx
			readonly property var now: WeatherFeed.now
			Component.onCompleted: { if (WeatherFeed.wanted && !now) WeatherFeed.refresh(); WeatherFeed.wanted = true }
			Title { text: wx.now ? WeatherFeed.city : "Weather"; value: wx.now ? Math.round(wx.now.current.temperature_2m) + "°" : "" }
			Info { visible: !wx.now; label: "Status"; value: WeatherFeed.note }
			Info { visible: !!wx.now; label: wx.now ? WeatherFeed.sky(wx.now.current.weather_code) : ""; value: wx.now ? "H:" + Math.round(wx.now.daily.temperature_2m_max[0]) + "°  L:" + Math.round(wx.now.daily.temperature_2m_min[0]) + "°" : "" }
			Sep { visible: !!wx.now }
			Repeater {
				model: wx.now ? wx.now.daily.time : []
				Info {
					required property string modelData
					required property int index
					label: index === 0 ? "Today" : Qt.formatDate(new Date(modelData + "T12:00:00"), "dddd")
					value: WeatherFeed.sky(wx.now.daily.weather_code[index]) + "   " + Math.round(wx.now.daily.temperature_2m_min[index]) + "° – " + Math.round(wx.now.daily.temperature_2m_max[index]) + "°"
				}
			}
			Sep {}
			Row_ { text: "Open Weather"; onPicked: sp.openApp("weather") }
		}
	}

	// ---------- World Clock ----------
	Component {
		id: clockPanel
		Column {
			id: wc
			property var times: []
			readonly property var zones: Prefs.opt("worldclock-zones", ["America/Los_Angeles", "America/New_York", "Europe/London", "Asia/Kolkata", "Asia/Tokyo"])
			Process {
				id: ask
				command: ["sh", "-c", "for z in \"$@\"; do TZ=\"$z\" date \"+$z|%H:%M|%I:%M %p|%a %z\"; done", "sh"].concat(wc.zones)
				stdout: StdioCollector { onStreamFinished: wc.times = text.trim().split("\n").filter(l => l !== "").map(l => l.split("|")) }
			}
			Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ask.running = true }
			Title { text: "World Clock" }
			Repeater {
				model: wc.times
				Info {
					required property var modelData
					label: modelData[0].split("/").pop().replace(/_/g, " ")
					value: modelData[Prefs.opt("clock-24h", false) === true ? 1 : 2] + "   " + modelData[3].slice(0, 3)
				}
			}
			Sep {}
			Row_ { text: "Open Clock"; onPicked: sp.openApp("clock") }
		}
	}

	// ---------- are you sure? ----------
	Component {
		id: askPanel
		Column {
			spacing: 8
			topPadding: 10
			Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "logo"; size: 40; stroke: 1.5 }
			Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: sp.ask ? sp.ask.title : ""; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
			Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: sp.ask ? sp.ask.text : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Row {
				anchors.horizontalCenter: parent.horizontalCenter
				spacing: 10
				topPadding: 4
				Repeater {
					model: [false, true]
					Rectangle {
						id: ab
						required property bool modelData
						width: 118; height: 30; radius: 15
						color: modelData ? Theme.accent : Theme.fillStrong
						opacity: am.pressed ? 0.8 : 1
						Text { anchors.centerIn: parent; text: ab.modelData ? (sp.ask ? sp.ask.button : "") : "Cancel"; color: ab.modelData ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
						MouseArea { id: am; anchors.fill: parent; onClicked: { const run = ab.modelData && sp.ask ? sp.ask.run : null; sp.close(); if (run) run() } }
					}
				}
			}
		}
	}
	// Return presses the default button of the alert.
	Shortcut { sequences: ["Return", "Enter"]; enabled: sp.kind === "ask"; onActivated: { const run = sp.ask ? sp.ask.run : null; sp.close(); if (run) run() } }
}
