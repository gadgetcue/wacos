//@ pragma UseQApplication
//@ pragma AppId org.wacos.Clock
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import "lib/WorldMap.js" as WorldMap

// Clock: World Clock (map with day and night, a face for each city), Alarms, Stopwatch and Timers.
// Alarms and timers ring through wacos-clockd, so they also ring with this window closed.
ShellRoot {
	AppWindow {
		id: win
		title: "Clock"
		implicitWidth: 880
		implicitHeight: 640
		minimumSize: Qt.size(640, 480)

		AppStore { id: db; name: "clock" }
		property int tab: 0
		onTabChanged: if (db.extra.tab !== tab) set("tab", tab)
		function set(key, value) { const e = Object.assign({}, db.extra); e[key] = value; db.extra = e }
		readonly property bool h24: Prefs.opt("clock-24h", false)

		// Cities: name, time zone, latitude, longitude.
		readonly property var allCities: [
			["New Delhi", "Asia/Kolkata", 28.61, 77.21], ["Mumbai", "Asia/Kolkata", 19.07, 72.88], ["Bengaluru", "Asia/Kolkata", 12.97, 77.59], ["Kolkata", "Asia/Kolkata", 22.57, 88.36],
			["London", "Europe/London", 51.51, -0.13], ["Dublin", "Europe/Dublin", 53.35, -6.26], ["Lisbon", "Europe/Lisbon", 38.72, -9.14], ["Reykjavik", "Atlantic/Reykjavik", 64.15, -21.94],
			["Paris", "Europe/Paris", 48.86, 2.35], ["Madrid", "Europe/Madrid", 40.42, -3.70], ["Berlin", "Europe/Berlin", 52.52, 13.41], ["Rome", "Europe/Rome", 41.90, 12.50],
			["Amsterdam", "Europe/Amsterdam", 52.37, 4.90], ["Stockholm", "Europe/Stockholm", 59.33, 18.07], ["Zurich", "Europe/Zurich", 47.38, 8.54], ["Athens", "Europe/Athens", 37.98, 23.73],
			["Cairo", "Africa/Cairo", 30.04, 31.24], ["Johannesburg", "Africa/Johannesburg", -26.20, 28.05], ["Lagos", "Africa/Lagos", 6.52, 3.38], ["Nairobi", "Africa/Nairobi", -1.29, 36.82],
			["Istanbul", "Europe/Istanbul", 41.01, 28.98], ["Moscow", "Europe/Moscow", 55.76, 37.62], ["Riyadh", "Asia/Riyadh", 24.71, 46.68], ["Dubai", "Asia/Dubai", 25.20, 55.27],
			["Tehran", "Asia/Tehran", 35.69, 51.39], ["Karachi", "Asia/Karachi", 24.86, 67.01], ["Kathmandu", "Asia/Kathmandu", 27.72, 85.32], ["Dhaka", "Asia/Dhaka", 23.81, 90.41],
			["Colombo", "Asia/Colombo", 6.93, 79.85], ["Bangkok", "Asia/Bangkok", 13.76, 100.50], ["Jakarta", "Asia/Jakarta", -6.21, 106.85], ["Singapore", "Asia/Singapore", 1.35, 103.82],
			["Hong Kong", "Asia/Hong_Kong", 22.32, 114.17], ["Beijing", "Asia/Shanghai", 39.90, 116.41], ["Shanghai", "Asia/Shanghai", 31.23, 121.47], ["Perth", "Australia/Perth", -31.95, 115.86],
			["Tokyo", "Asia/Tokyo", 35.68, 139.69], ["Seoul", "Asia/Seoul", 37.57, 126.98], ["Adelaide", "Australia/Adelaide", -34.93, 138.60], ["Sydney", "Australia/Sydney", -33.87, 151.21],
			["Melbourne", "Australia/Melbourne", -37.81, 144.96], ["Brisbane", "Australia/Brisbane", -27.47, 153.03], ["Auckland", "Pacific/Auckland", -36.85, 174.76],
			["New York", "America/New_York", 40.71, -74.01], ["Washington", "America/New_York", 38.91, -77.04], ["Toronto", "America/Toronto", 43.65, -79.38], ["Miami", "America/New_York", 25.76, -80.19],
			["Chicago", "America/Chicago", 41.88, -87.63], ["Mexico City", "America/Mexico_City", 19.43, -99.13], ["Denver", "America/Denver", 39.74, -104.99], ["Phoenix", "America/Phoenix", 33.45, -112.07],
			["Los Angeles", "America/Los_Angeles", 34.05, -118.24], ["San Francisco", "America/Los_Angeles", 37.77, -122.42], ["Seattle", "America/Los_Angeles", 47.61, -122.33],
			["Vancouver", "America/Vancouver", 49.28, -123.12], ["Anchorage", "America/Anchorage", 61.22, -149.90], ["Honolulu", "Pacific/Honolulu", 21.31, -157.86],
			["Sao Paulo", "America/Sao_Paulo", -23.55, -46.63], ["Buenos Aires", "America/Argentina/Buenos_Aires", -34.60, -58.38], ["Santiago", "America/Santiago", -33.45, -70.67],
			["Lima", "America/Lima", -12.05, -77.04], ["Bogota", "America/Bogota", 4.71, -74.07]
		]
		readonly property var cityNames: db.extra.cities || ["London", "New York", "Tokyo"]
		readonly property var cities: cityNames.map(n => allCities.find(c => c[0] === n)).filter(c => !!c)
		property var offsets: ({})   // minutes east of UTC by zone
		Process {
			id: zoneProc
			running: true
			command: ["python3", "-c", "import json,sys,datetime,zoneinfo\nprint(json.dumps({z:int(datetime.datetime.now(zoneinfo.ZoneInfo(z)).utcoffset().total_seconds()//60) for z in sys.argv[1:]}))"]
				.concat(win.allCities.map(c => c[1]).filter((z, i, a) => a.indexOf(z) === i))
			stdout: StdioCollector { onStreamFinished: { try { win.offsets = JSON.parse(text) } catch (e) {} } }
		}
		Timer { interval: 1800000; running: true; repeat: true; onTriggered: zoneProc.running = true }

		property date now: new Date()
		Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { win.now = new Date(); win.sweep() } }
		readonly property int localOff: -now.getTimezoneOffset()
		function offOf(c) { const o = offsets[c[1]]; return o === undefined ? localOff : o }
		function cityDate(c) { return new Date(now.getTime() + (offOf(c) - localOff) * 60000) }
		function secsOfDay(d) { return d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds() }
		function clockText(h, m) {
			const mm = (m < 10 ? "0" : "") + m
			return h24 ? (h < 10 ? "0" : "") + h + ":" + mm : ((h + 11) % 12 + 1) + ":" + mm
		}
		function ampm(h) { return h24 ? "" : h < 12 ? "AM" : "PM" }
		function dayWord(c) {
			const d = cityDate(c), t = now
			const a = new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime(), b = new Date(t.getFullYear(), t.getMonth(), t.getDate()).getTime()
			const diff = offOf(c) - localOff
			const hrs = (diff >= 0 ? "+" : "−") + (Math.abs(diff) % 60 === 0 ? Math.abs(diff) / 60 : (Math.abs(diff) / 60).toFixed(1)) + (Math.abs(diff) === 60 ? "HR" : "HRS")
			return (a > b ? "Tomorrow" : a < b ? "Yesterday" : "Today") + ", " + hrs
		}

		// ---- Alarms and timers -------------------------------------------------------------------
		readonly property var alarms: db.extra.alarms || []
		readonly property var timers: db.extra.timers || []
		readonly property var recents: db.extra.recents || [300, 600, 900]
		readonly property var sounds: ["Radar", "Chime", "Bells", "Pulse", "None"]
		readonly property var dayNames: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
		function repeatText(days) {
			if (!days || days.length === 0) return "Once"
			if (days.length === 7) return "Every day"
			const s = days.slice().sort()
			if (s.join() === "1,2,3,4,5") return "Weekdays"
			if (s.join() === "0,6") return "Weekends"
			return s.map(d => dayNames[d]).join(" ")
		}
		function saveAlarm(a) {
			const l = alarms.slice(); const i = l.findIndex(x => x.id === a.id)
			if (a.on) a.armed = Date.now()
			if (i >= 0) l[i] = a; else l.push(a)
			l.sort((x, y) => x.h * 60 + x.m - y.h * 60 - y.m)
			set("alarms", l); daemon()
		}
		// An alarm without repeat days rings once; after that it shows as off.
		function live(a) {
			if (!a.on) return false
			if (a.days && a.days.length > 0) return true
			const d = new Date(a.armed || 0); const at = new Date(d.getFullYear(), d.getMonth(), d.getDate(), a.h, a.m, 0)
			if (at.getTime() <= d.getTime()) at.setDate(at.getDate() + 1)
			return now.getTime() < at.getTime() + 60000
		}
		function dropAlarm(id) { set("alarms", alarms.filter(a => a.id !== id)) }
		function startTimer(secs, label, sound) {
			if (secs <= 0) return
			const l = timers.slice()
			l.push({ id: Date.now(), label: label || "", total: secs, end: Date.now() + secs * 1000, left: 0, sound: sound || "Radar" })
			const e = Object.assign({}, db.extra); e.timers = l
			e.recents = [secs].concat(recents.filter(r => r !== secs)).slice(0, 6)
			db.extra = e; daemon()
		}
		function patchTimer(id, patch) { set("timers", timers.map(t => t.id === id ? Object.assign({}, t, patch) : t)) }
		function toggleTimer(t) {
			if (t.end > 0) patchTimer(t.id, { end: 0, left: Math.max(0, Math.ceil((t.end - Date.now()) / 1000)) })
			else patchTimer(t.id, { end: Date.now() + t.left * 1000, left: 0 })
		}
		function dropTimer(id) { set("timers", timers.filter(t => t.id !== id)) }
		function leftOf(t) { return t.end > 0 ? Math.max(0, (t.end - now.getTime()) / 1000) : t.left }
		// Finished timers leave the list a moment after they ring.
		function sweep() { if (timers.some(t => t.end > 0 && t.end < Date.now() - 1500)) set("timers", timers.filter(t => !(t.end > 0 && t.end < Date.now() - 1500))) }
		function span(secs) {
			secs = Math.ceil(secs)
			const h = Math.floor(secs / 3600), m = Math.floor(secs % 3600 / 60), s = secs % 60
			const p = v => (v < 10 ? "0" : "") + v
			return h > 0 ? h + ":" + p(m) + ":" + p(s) : p(m) + ":" + p(s)
		}
		function spanWords(secs) {
			const h = Math.floor(secs / 3600), m = Math.floor(secs % 3600 / 60), s = secs % 60
			return [h ? h + " hr" : "", m ? m + " min" : "", s ? s + " sec" : ""].filter(x => x).join(" ")
		}
		function daemon() { Quickshell.execDetached(["wacos-clockd", "--ensure"]) }
		Component.onCompleted: { tab = db.extra.tab || 0; daemon() }

		// What is ringing now, written by wacos-clockd.
		FileView {
			id: ringFile
			path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wacos-clock-ring.json"
			watchChanges: true; printErrors: false
			onFileChanged: reload()
			onLoaded: win.readRing()
			onLoadFailed: win.ringing = null
		}
		property var ringing: null
		function readRing() { try { const r = JSON.parse(ringFile.text()); ringing = r && r.label !== undefined ? r : null } catch (e) { ringing = null } }
		function stopRing(snooze) { Quickshell.execDetached(["wacos-clockd", snooze ? "--snooze" : "--stop"]); ringing = null }

		// ---- Stopwatch ---------------------------------------------------------------------------
		property bool swRunning: false
		property real swStart: 0
		property real swBase: 0
		property real swNow: 0
		property var laps: []
		property real lapBase: 0
		property bool swAnalog: db.extra.analog || false
		FrameAnimation { running: win.swRunning && win.tab === 2; onTriggered: win.swNow = win.swBase + Date.now() - win.swStart }
		function swToggle() {
			if (swRunning) { swBase += Date.now() - swStart; swNow = swBase; swRunning = false }
			else { swStart = Date.now(); swRunning = true }
		}
		function swLap() {
			if (swRunning) { const t = swBase + Date.now() - swStart; laps = [t - lapBase].concat(laps); lapBase = t }
			else { swBase = 0; swNow = 0; laps = []; lapBase = 0 }
		}
		function swText(ms) {
			const cs = Math.floor(ms / 10) % 100, s = Math.floor(ms / 1000) % 60, m = Math.floor(ms / 60000)
			const p = v => (v < 10 ? "0" : "") + v
			return p(m) + ":" + p(s) + "." + p(cs)
		}

		// A clock face.
		component Face: Item {
			id: face
			property real secs: 0
			property bool night: false
			property bool seconds: true
			width: 96; height: width
			readonly property real c: width / 2
			readonly property color ink: night ? "#f5f5f7" : "#1c1c1f"
			Rectangle { anchors.fill: parent; radius: width / 2; color: face.night ? "#1b1c20" : "#fbfbfd"; border { width: 1; color: face.night ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10) } }
			Repeater {
				model: 12
				Text {
					required property int index
					readonly property real a: (index + 1) * Math.PI / 6
					x: face.c + Math.sin(a) * face.c * 0.76 - width / 2; y: face.c - Math.cos(a) * face.c * 0.76 - height / 2
					text: index + 1; color: face.ink; opacity: 0.85
					font { family: Theme.font; pixelSize: Math.max(7, face.width * 0.115); weight: Font.Bold }
				}
			}
			Repeater {
				model: [[face.secs / 43200 * 360, 0.46, 0.045, face.ink], [face.secs / 3600 * 360, 0.68, 0.035, face.ink], [face.secs / 60 * 360, 0.76, 0.014, "#ff9f0a"]]
				Rectangle {
					required property var modelData
					required property int index
					visible: index < 2 || face.seconds
					width: Math.max(1, face.width * modelData[2]); height: face.c * modelData[1]
					x: face.c - width / 2; y: face.c - height
					radius: width / 2; color: modelData[3]; antialiasing: true
					transformOrigin: Item.Bottom; rotation: modelData[0]
				}
			}
			Rectangle { anchors.centerIn: parent; width: face.width * 0.06; height: width; radius: width / 2; color: "#ff9f0a" }
		}
		// A number that is typed or stepped, for hours, minutes and seconds.
		component NumBox: Rectangle {
			id: nb
			property int value: 0
			property int max: 59
			property int min: 0
			property string unit: ""
			signal moved(int value)
			width: 86; height: 64; radius: 16; color: Theme.fill
			border { width: ti.activeFocus ? 2 : 0; color: Theme.accent }
			function setTo(v) { moved(Math.max(min, Math.min(max, v))) }     // value stays bound to what it shows
			TextInput {
				id: ti
				anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 6 }
				width: parent.width - 30; horizontalAlignment: TextInput.AlignHCenter
				text: (nb.value < 10 ? "0" : "") + nb.value
				color: Theme.text; selectByMouse: true; selectionColor: Theme.accent
				validator: IntValidator { bottom: 0; top: 99 }
				font { family: Theme.font; pixelSize: 30; weight: Font.Light; features: { "tnum": 1 } }
				onTextEdited: { const v = parseInt(text); if (!isNaN(v) && v >= nb.min && v <= nb.max) nb.moved(v) }
				onEditingFinished: text = Qt.binding(() => (nb.value < 10 ? "0" : "") + nb.value)
				onActiveFocusChanged: if (activeFocus) selectAll()
				Keys.onUpPressed: nb.setTo(nb.value >= nb.max ? nb.min : nb.value + 1)
				Keys.onDownPressed: nb.setTo(nb.value <= nb.min ? nb.max : nb.value - 1)
			}
			Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 } text: nb.unit; color: Theme.text2; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
			Column {
				anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
				Repeater {
					model: [1, -1]
					Item {
						required property int modelData
						width: 18; height: 22
						Ico { anchors.centerIn: parent; name: "caret"; size: 12; stroke: 2; rotation: parent.modelData > 0 ? 180 : 0; color: Theme.text2 }
						MouseArea { anchors.fill: parent; onClicked: nb.setTo(parent.modelData > 0 ? (nb.value >= nb.max ? nb.min : nb.value + 1) : (nb.value <= nb.min ? nb.max : nb.value - 1)) }
					}
				}
			}
			WheelHandler { onWheel: e => nb.setTo(nb.value + (e.angleDelta.y > 0 ? 1 : -1)) }
		}
		// One page of the window; pages cross-fade and slide a little when the tab changes.
		component Page: Item {
			property int index: 0
			readonly property bool current: win.tab === index
			anchors { fill: parent; topMargin: 56 }
			visible: opacity > 0.01
			opacity: current ? 1 : 0
			transform: Translate { x: current ? 0 : (win.tab > index ? -24 : 24); Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } } }
			Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				if (win.tab === 2 && e.key === Qt.Key_Space) { win.swToggle(); e.accepted = true }
				else if (win.tab === 2 && e.key === Qt.Key_L) { win.swLap(); e.accepted = true }
				else if ((e.modifiers & Qt.ControlModifier) && e.key >= Qt.Key_1 && e.key <= Qt.Key_4) { win.tab = e.key - Qt.Key_1; e.accepted = true }
				else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_N) { win.addNew(); e.accepted = true }
			}

			// Toolbar: tabs in the middle, Add on the right.
			UiSeg { id: tabs; anchors.horizontalCenter: parent.horizontalCenter; y: 13; model: ["World Clock", "Alarms", "Stopwatch", "Timers"]; current: win.tab; onPicked: i => win.tab = i }
			UiButton {
				anchors { right: parent.right; rightMargin: 14 } y: 13; height: 32; round: true; icon: win.tab === 2 ? "dots" : "plus"
				onClicked: win.tab === 2 ? menu.popup(root.width - 230, 50, [["View Digital Stopwatch", () => win.set("analog", false), !win.swAnalog], ["View Analog Stopwatch", () => win.set("analog", true), win.swAnalog]]) : win.addNew()
			}

			// ---- World Clock ----
			Page {
				index: 0
				Flickable {
					anchors.fill: parent
					contentHeight: worldCol.height + 24; clip: true
					Column {
						id: worldCol
						x: 20; width: parent.width - 40; spacing: 18
						Rectangle {
							id: map
							width: Math.min(parent.width, 900); height: width / 2.35
							anchors.horizontalCenter: parent.horizontalCenter
							radius: 22; clip: true
							color: Theme.dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.04)
							readonly property real k: width / 360
							readonly property real cut: 6        // latitude 84 at the top edge
							function px(lon) { return (lon + 180) * k }
							function py(lat) { return (90 - lat - cut) * k }
							Shape {
								preferredRendererType: Shape.CurveRenderer
								ShapePath {
									strokeWidth: -1
									fillColor: Theme.dark ? Qt.rgba(1, 1, 1, 0.26) : Qt.rgba(0, 0, 0, 0.22)
									scale: Qt.size(map.k, map.k)
									PathSvg { path: WorldMap.land }
								}
								y: -map.cut * map.k
							}
							// Night: the half of the world facing away from the sun.
							Canvas {
								id: shade
								anchors.fill: parent
								property real stamp: Math.floor(win.now.getTime() / 60000)
								onStampChanged: requestPaint()
								onWidthChanged: requestPaint()
								onPaint: {
									const g = getContext("2d"); g.reset()
									const d = new Date(), start = Date.UTC(d.getUTCFullYear(), 0, 0)
									const n = (d.getTime() - start) / 86400000
									const decl = -23.44 * Math.cos(2 * Math.PI * (n + 10) / 365) * Math.PI / 180
									const sunLon = -((d.getUTCHours() + d.getUTCMinutes() / 60) - 12) * 15
									g.beginPath()
									for (let x = 0; x <= width; x += 4) {
										const lon = x / map.k - 180
										const lat = Math.atan(-Math.cos((lon - sunLon) * Math.PI / 180) / Math.tan(decl)) * 180 / Math.PI
										if (x === 0) g.moveTo(x, map.py(lat)); else g.lineTo(x, map.py(lat))
									}
									const edge = decl > 0 ? height : 0
									g.lineTo(width, edge); g.lineTo(0, edge); g.closePath()
									g.fillStyle = Theme.dark ? "rgba(0,0,0,0.42)" : "rgba(10,20,50,0.22)"
									g.fill()
								}
							}
							Repeater {
								model: win.cities
								Item {
									id: pin
									required property var modelData
									x: map.px(modelData[3]); y: map.py(modelData[2])
									Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 4.5; color: "#ff9f0a"; border { width: 1.5; color: "#ffffff" } }
									Rectangle {
										x: pin.x > map.width - 110 ? -width - 8 : 8; y: -height / 2
										width: pinText.implicitWidth + 14; height: 20; radius: 10
										color: Theme.dark ? Qt.rgba(0.1, 0.1, 0.12, 0.78) : Qt.rgba(1, 1, 1, 0.86)
										Text {
											id: pinText; anchors.centerIn: parent
											text: pin.modelData[0] + "  " + win.clockText(win.cityDate(pin.modelData).getHours(), win.cityDate(pin.modelData).getMinutes())
											color: Theme.text; font { family: Theme.font; pixelSize: 11; weight: Font.Bold; features: { "tnum": 1 } }
										}
									}
								}
							}
						}
						Text {
							visible: win.cities.length === 0
							anchors.horizontalCenter: parent.horizontalCenter
							text: "No cities. Press + to add one."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
						}
						Flow {
							id: cards
							width: Math.max(1, Math.min(win.cities.length, Math.floor((parent.width + 14) / 174))) * 174 - 14     // the row sits in the middle
							anchors.horizontalCenter: parent.horizontalCenter
							spacing: 14
							Repeater {
								model: win.cities
								Rectangle {
									id: card
									required property var modelData
									required property int index
									readonly property date at: win.cityDate(modelData)
									readonly property bool night: at.getHours() < 6 || at.getHours() >= 18
									width: 160; height: 196; radius: 20
									color: win.card
									z: drag.drag.active ? 10 : 0
									scale: drag.drag.active ? 1.04 : 1
									Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
									Face { anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: 104; night: card.night; secs: win.secsOfDay(card.at) }
									Text { anchors.horizontalCenter: parent.horizontalCenter; y: 126; text: card.modelData[0]; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
									Text { anchors.horizontalCenter: parent.horizontalCenter; y: 146; text: win.dayWord(card.modelData); color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
									Text {
										anchors.horizontalCenter: parent.horizontalCenter; y: 164
										text: win.clockText(card.at.getHours(), card.at.getMinutes()) + (win.h24 ? "" : " " + win.ampm(card.at.getHours()))
										color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13; features: { "tnum": 1 } }
									}
									MouseArea {
										id: drag
										anchors.fill: parent; hoverEnabled: true
										drag.target: card; drag.threshold: 6
										onReleased: {
											if (!drag.active) return
											const per = Math.max(1, Math.round((cards.width + 14) / 174))
											const col = Math.max(0, Math.min(per - 1, Math.round(card.x / 174))), row = Math.max(0, Math.round(card.y / 210))
											const to = Math.min(win.cityNames.length - 1, row * per + col)
											const l = win.cityNames.slice(); const [n] = l.splice(card.index, 1); l.splice(to, 0, n)
											win.set("cities", l); cards.forceLayout()
										}
									}
									Rectangle {
										anchors { right: parent.right; top: parent.top; margins: 8 }
										width: 20; height: 20; radius: 10; color: Theme.fillStrong
										opacity: drag.containsMouse || rm.containsMouse ? 1 : 0
										Behavior on opacity { NumberAnimation { duration: Theme.fast } }
										Ico { anchors.centerIn: parent; name: "x"; size: 10; stroke: 2.2 }
										MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; onClicked: win.set("cities", win.cityNames.filter(n => n !== card.modelData[0])) }
									}
								}
							}
							move: Transition { NumberAnimation { properties: "x,y"; duration: Theme.normal; easing.type: Easing.OutCubic } }
						}
					}
				}
			}

			// ---- Alarms ----
			Page {
				index: 1
				Text { visible: win.alarms.length === 0; anchors.centerIn: parent; text: "No alarms. Press + to add one."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Flickable {
					anchors.fill: parent; clip: true
					contentHeight: alarmFlow.height + 30
					Flow {
						id: alarmFlow
						x: 20; y: 6; width: parent.width - 40; spacing: 14
						Repeater {
							model: win.alarms
							Rectangle {
								id: al
								required property var modelData
								width: 196; height: 118; radius: 20; color: win.card
								opacity: win.live(modelData) ? 1 : 0.62
								Behavior on opacity { NumberAnimation { duration: Theme.normal } }
								MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, [["Edit", () => alarmSheet.edit(al.modelData)], ["Delete", () => win.dropAlarm(al.modelData.id)]]) } else alarmSheet.edit(al.modelData) } }
								Row {
									x: 16; y: 12; spacing: 4
									Text { text: win.clockText(al.modelData.h, al.modelData.m); color: Theme.text; font { family: Theme.font; pixelSize: 38; weight: Font.Light; features: { "tnum": 1 } } }
									Text { text: win.ampm(al.modelData.h); color: Theme.text; anchors.baseline: parent.children[0].baseline; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
								}
								Text { x: 16; y: 64; width: 120; elide: Text.ElideRight; text: al.modelData.label || "Alarm"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
								Text { x: 16; y: 84; width: 164; elide: Text.ElideRight; text: win.repeatText(al.modelData.days); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
								UiSwitch { anchors { right: parent.right; top: parent.top; margins: 14 } on: win.live(al.modelData); onToggled: v => win.saveAlarm(Object.assign({}, al.modelData, { on: v })) }
							}
						}
					}
				}
			}

			// ---- Stopwatch ----
			Page {
				index: 2
				Item {
					id: swTop
					anchors { top: parent.top; left: parent.left; right: parent.right }
					height: Math.max(200, parent.height * 0.5)
					Text {
						visible: opacity > 0.01; opacity: win.swAnalog ? 0 : 1
						Behavior on opacity { NumberAnimation { duration: Theme.normal } }
						anchors.centerIn: parent
						text: win.swText(win.swNow); color: Theme.text
						font { family: Theme.font; pixelSize: Math.min(110, swTop.width / 7); weight: Font.ExtraLight; features: { "tnum": 1 } }
					}
					Item {
						visible: opacity > 0.01; opacity: win.swAnalog ? 1 : 0
						Behavior on opacity { NumberAnimation { duration: Theme.normal } }
						anchors.centerIn: parent
						width: Math.min(swTop.height - 10, 300); height: width
						Rectangle { anchors.fill: parent; radius: width / 2; color: win.card }
						Repeater {
							model: 60
							Rectangle {
								required property int index
								readonly property bool big: index % 5 === 0
								width: big ? 2 : 1; height: big ? 12 : 6; color: Theme.text; opacity: big ? 0.9 : 0.4
								x: parent.width / 2 - width / 2; y: 8
								transform: Rotation { origin.x: width / 2; origin.y: parent.height / 2 - 8; angle: index * 6 }
							}
						}
						Repeater {
							model: 12
							Text {
								required property int index
								readonly property real a: (index + 1) * Math.PI / 6
								x: parent.width / 2 + Math.sin(a) * parent.width * 0.37 - width / 2; y: parent.height / 2 - Math.cos(a) * parent.height * 0.37 - height / 2
								text: (index + 1) * 5; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
							}
						}
						Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.64; text: win.swText(win.swNow); color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 16; features: { "tnum": 1 } } }
						// lap hand, then the main hand
						Rectangle { visible: win.laps.length > 0; width: 2; height: parent.height / 2 - 10; x: parent.width / 2 - 1; y: 10; radius: 1; color: "#3b8dff"; antialiasing: true; transformOrigin: Item.Bottom; rotation: (win.swNow - win.lapBase) / 60000 * 360 }
						Rectangle { width: 2; height: parent.height / 2 - 10; x: parent.width / 2 - 1; y: 10; radius: 1; color: "#ff9f0a"; antialiasing: true; transformOrigin: Item.Bottom; rotation: win.swNow / 60000 * 360 }
						Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: "#ff9f0a" }
					}
				}
				Row {
					id: swButtons
					anchors { top: swTop.bottom; horizontalCenter: parent.horizontalCenter }
					spacing: 180
					Repeater {
						model: 2
						Rectangle {
							id: sb
							required property int index
							readonly property bool go: index === 1
							readonly property color tint: !go ? Theme.text2 : win.swRunning ? "#ff453a" : "#30d158"
							readonly property bool off: !go && !win.swRunning && win.swNow === 0
							width: 76; height: 76; radius: 38
							color: Qt.rgba(tint.r, tint.g, tint.b, sbm.pressed ? 0.34 : 0.22); opacity: off ? 0.5 : 1
							Behavior on color { ColorAnimation { duration: Theme.fast } }
							scale: sbm.pressed ? 0.95 : 1
							Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
							Text { anchors.centerIn: parent; text: sb.go ? (win.swRunning ? "Stop" : "Start") : (win.swRunning || win.swNow === 0 ? "Lap" : "Reset"); color: sb.go ? (Theme.dark ? Qt.lighter(sb.tint, 1.2) : Qt.darker(sb.tint, 1.2)) : Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
							MouseArea { id: sbm; anchors.fill: parent; onClicked: sb.go ? win.swToggle() : (sb.off ? 0 : win.swLap()) }
						}
					}
				}
				ListView {
					id: lapList
					anchors { top: swButtons.bottom; topMargin: 18; bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
					width: Math.min(parent.width - 60, 420); clip: true
					readonly property real fastest: win.laps.length > 1 ? Math.min.apply(null, win.laps) : -1
					readonly property real slowest: win.laps.length > 1 ? Math.max.apply(null, win.laps) : -1
					model: (win.swNow > 0 ? [win.swNow - win.lapBase] : []).concat(win.laps)
					add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal } }
					delegate: Item {
						id: lapRow
						required property var modelData
						required property int index
						readonly property color tint: index === 0 ? Theme.text : modelData === lapList.fastest ? "#30d158" : modelData === lapList.slowest ? "#ff453a" : Theme.text
						width: lapList.width; height: 36
						Text { anchors.verticalCenter: parent.verticalCenter; text: "Lap " + (lapList.count - lapRow.index); color: lapRow.tint; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 } }
						Text { anchors { verticalCenter: parent.verticalCenter; right: parent.right } text: win.swText(lapRow.modelData); color: lapRow.tint; font { family: Theme.font; weight: Font.Medium; pixelSize: 14; features: { "tnum": 1 } } }
						Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.sep }
					}
				}
			}

			// ---- Timers ----
			Page {
				index: 3
				Flickable {
					anchors.fill: parent; clip: true
					contentHeight: timerCol.height + 30
					Column {
						id: timerCol
						x: 20; width: parent.width - 40; spacing: 16
						Text { visible: win.timers.length === 0; text: "No timers running. Press + or start a recent one."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						Flow {
							width: parent.width; spacing: 14
							add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal } NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Theme.normal; easing.type: Easing.OutCubic } }
							move: Transition { NumberAnimation { properties: "x,y"; duration: Theme.normal; easing.type: Easing.OutCubic } }
							Repeater {
								model: win.timers
								Rectangle {
									id: tm
									required property var modelData
									readonly property real remain: win.leftOf(modelData)
									readonly property bool paused: modelData.end === 0
									width: 196; height: 232; radius: 20; color: win.card
									Item {
										id: ring
										anchors.horizontalCenter: parent.horizontalCenter; y: 16; width: 136; height: 136
										Shape {
											anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
											ShapePath { strokeColor: Theme.fill; strokeWidth: 7; fillColor: "transparent"; PathAngleArc { centerX: 68; centerY: 68; radiusX: 62; radiusY: 62; startAngle: 0; sweepAngle: 360 } }
											ShapePath {
												strokeColor: "#ff9f0a"; strokeWidth: 7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
												PathAngleArc { centerX: 68; centerY: 68; radiusX: 62; radiusY: 62; startAngle: -90; sweepAngle: 360 * Math.max(0.001, tm.remain / tm.modelData.total); Behavior on sweepAngle { NumberAnimation { duration: 950 } } }
											}
										}
										Text { anchors.centerIn: parent; text: win.span(tm.remain); color: Theme.text; opacity: tm.paused ? 0.6 : 1; font { family: Theme.font; pixelSize: 28; weight: Font.Light; features: { "tnum": 1 } } }
										Row {
											anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 } spacing: 3
											visible: !tm.paused
											Ico { name: "bell"; size: 10; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
											Text { text: Qt.formatTime(new Date(tm.modelData.end), win.h24 ? "HH:mm" : "h:mm AP"); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 } }
										}
									}
									Text { anchors.horizontalCenter: parent.horizontalCenter; y: 158; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: tm.modelData.label || win.spanWords(tm.modelData.total); color: Theme.text2; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
									Row {
										anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 } spacing: 8
										UiButton { text: "Cancel"; height: 28; fontSize: 12; onClicked: win.dropTimer(tm.modelData.id) }
										UiButton { text: tm.paused ? "Resume" : "Pause"; height: 28; fontSize: 12; kind: "tint"; tint: tm.paused ? "#30d158" : "#ff9f0a"; onClicked: win.toggleTimer(tm.modelData) }
									}
								}
							}
						}
						Text { text: "Recents"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
						Column {
							width: Math.min(parent.width, 460)
							Repeater {
								model: win.recents
								Item {
									id: rc
									required property int modelData
									width: parent.width; height: 48
									Text { anchors.verticalCenter: parent.verticalCenter; text: win.span(rc.modelData); color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.Light; features: { "tnum": 1 } } }
									Text { x: 110; anchors.verticalCenter: parent.verticalCenter; text: win.spanWords(rc.modelData); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
									UiButton { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Start"; height: 28; fontSize: 12; kind: "tint"; tint: "#30d158"; onClicked: win.startTimer(rc.modelData, "", "Radar") }
									Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.sep }
								}
							}
						}
					}
				}
			}

			// ---- Sheets ----
			UiSheet {
				id: citySheet
				cardWidth: 340; cardHeight: 440
				property string query: ""
				onOpenChanged: if (open) { cityField.text = ""; query = ""; cityField.input.forceActiveFocus() }
				Text { x: 20; y: 16; text: "Choose a city"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				UiField { id: cityField; x: 16; y: 46; width: parent.width - 32; icon: "search"; hint: "Search"; onEdited: t => citySheet.query = t.toLowerCase() }
				ListView {
					anchors { fill: parent; topMargin: 86; bottomMargin: 56; leftMargin: 10; rightMargin: 10 }
					clip: true
					model: win.allCities.filter(c => win.cityNames.indexOf(c[0]) < 0 && c[0].toLowerCase().indexOf(citySheet.query) >= 0).sort((a, b) => a[0].localeCompare(b[0]))
					delegate: Rectangle {
						id: cr
						required property var modelData
						width: ListView.view.width; height: 32; radius: 8
						color: crm.containsMouse ? Theme.fill : "transparent"
						Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: cr.modelData[0]; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						Text { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: cr.modelData[1].split("/")[0]; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						MouseArea { id: crm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.set("cities", win.cityNames.concat([cr.modelData[0]])); citySheet.close() } }
					}
				}
				UiButton { anchors { right: parent.right; bottom: parent.bottom; margins: 14 } text: "Cancel"; onClicked: citySheet.close() }
			}

			UiSheet {
				id: alarmSheet
				cardWidth: 380; cardHeight: 452
				property var draft: ({ id: 0, h: 7, m: 0, label: "", days: [], sound: "Radar", snooze: true, on: true })
				property bool isNew: true
				function edit(a) {
					isNew = !a
					draft = a ? Object.assign({}, a) : { id: Date.now(), h: (win.now.getHours() + 1) % 24, m: 0, label: "", days: [], sound: "Radar", snooze: true, on: true }
					labelField.text = draft.label; open = true
				}
				function patch(p) { draft = Object.assign({}, draft, p) }
				Text { x: 20; y: 16; text: alarmSheet.isNew ? "Add Alarm" : "Edit Alarm"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Row {
					anchors.horizontalCenter: parent.horizontalCenter; y: 52; spacing: 8
					NumBox { unit: "hour"; min: win.h24 ? 0 : 1; max: win.h24 ? 23 : 12; value: win.h24 ? alarmSheet.draft.h : (alarmSheet.draft.h + 11) % 12 + 1; onMoved: v => alarmSheet.patch({ h: win.h24 ? v : (v % 12) + (alarmSheet.draft.h >= 12 ? 12 : 0) }) }
					Text { text: ":"; color: Theme.text; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; pixelSize: 28; weight: Font.Light } }
					NumBox { unit: "min"; value: alarmSheet.draft.m; onMoved: v => alarmSheet.patch({ m: v }) }
					UiSeg { visible: !win.h24; anchors.verticalCenter: parent.verticalCenter; model: ["AM", "PM"]; pad: 10; current: alarmSheet.draft.h >= 12 ? 1 : 0; onPicked: i => alarmSheet.patch({ h: alarmSheet.draft.h % 12 + i * 12 }) }
				}
				Column {
					x: 20; y: 136; width: parent.width - 40; spacing: 12
					Row {
						spacing: 10
						Text { width: 60; text: "Label"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						UiField { id: labelField; width: 270; hint: "Alarm"; onEdited: t => alarmSheet.patch({ label: t }) }
					}
					Row {
						spacing: 10
						Text { width: 60; text: "Repeat"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						Row {
							spacing: 5
							Repeater {
								model: 7
								Rectangle {
									id: dayDot
									required property int index
									readonly property bool on: (alarmSheet.draft.days || []).indexOf(index) >= 0
									width: 34; height: 34; radius: 17
									color: on ? Theme.accent : Theme.fill
									Behavior on color { ColorAnimation { duration: Theme.fast } }
									Text { anchors.centerIn: parent; text: win.dayNames[dayDot.index][0]; color: dayDot.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
									MouseArea { anchors.fill: parent; onClicked: { const d = (alarmSheet.draft.days || []).slice(); const i = d.indexOf(dayDot.index); if (i >= 0) d.splice(i, 1); else d.push(dayDot.index); alarmSheet.patch({ days: d }) } }
								}
							}
						}
					}
					Row {
						spacing: 10
						Text { width: 60; text: "Sound"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						UiSeg { model: win.sounds; pad: 9; fontSize: 11; current: Math.max(0, win.sounds.indexOf(alarmSheet.draft.sound)); onPicked: i => { alarmSheet.patch({ sound: win.sounds[i] }); Quickshell.execDetached(["wacos-clockd", "--preview", win.sounds[i]]) } }
					}
					Row {
						spacing: 10
						Text { width: 60; text: "Snooze"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						UiSwitch { on: alarmSheet.draft.snooze !== false; onToggled: v => alarmSheet.patch({ snooze: v }) }
						Text { text: "9 minutes"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					}
				}
				UiButton { visible: !alarmSheet.isNew; anchors { left: parent.left; bottom: parent.bottom; margins: 14 } text: "Delete Alarm"; kind: "tint"; tint: "#ff453a"; onClicked: { win.dropAlarm(alarmSheet.draft.id); alarmSheet.close() } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: alarmSheet.close() }
					UiButton { text: "Save"; kind: "accent"; onClicked: { win.saveAlarm(Object.assign({}, alarmSheet.draft, { on: true })); alarmSheet.close() } }
				}
			}

			UiSheet {
				id: timerSheet
				cardWidth: 400; cardHeight: 372
				property int h: 0
				property int m: 5
				property int s: 0
				property string sound: "Radar"
				onOpenChanged: if (open) timerLabel.text = ""
				Text { x: 20; y: 16; text: "Custom Timer"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Row {
					anchors.horizontalCenter: parent.horizontalCenter; y: 52; spacing: 8
					NumBox { unit: "hours"; max: 23; value: timerSheet.h; onMoved: v => timerSheet.h = v }
					NumBox { unit: "min"; value: timerSheet.m; onMoved: v => timerSheet.m = v }
					NumBox { unit: "sec"; value: timerSheet.s; onMoved: v => timerSheet.s = v }
				}
				Text { x: 20; y: 132; text: "Presets"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Flow {
					x: 20; y: 152; width: parent.width - 40; spacing: 6
					Repeater {
						model: [60, 180, 300, 600, 900, 1800, 3600]
						UiButton { required property int modelData; height: 26; fontSize: 11; text: win.spanWords(modelData); onClicked: { timerSheet.h = Math.floor(modelData / 3600); timerSheet.m = Math.floor(modelData % 3600 / 60); timerSheet.s = 0 } }
					}
				}
				Column {
					x: 20; y: 222; spacing: 10
					Row { spacing: 10
						Text { width: 110; text: "Label"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						UiField { id: timerLabel; width: 240; hint: "Timer" }
					}
					Row { spacing: 10
						Text { width: 110; text: "When timer ends"; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						UiSeg { model: win.sounds; pad: 7; fontSize: 11; current: Math.max(0, win.sounds.indexOf(timerSheet.sound)); onPicked: i => { timerSheet.sound = win.sounds[i]; Quickshell.execDetached(["wacos-clockd", "--preview", win.sounds[i]]) } }
					}
				}
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: timerSheet.close() }
					UiButton { text: "Start"; kind: "accent"; enabled: timerSheet.h + timerSheet.m + timerSheet.s > 0; onClicked: { win.startTimer(timerSheet.h * 3600 + timerSheet.m * 60 + timerSheet.s, timerLabel.text, timerSheet.sound); timerSheet.close() } }
				}
			}

			// Ringing alarm or finished timer.
			UiSheet {
				id: ringSheet
				open: win.ringing !== null
				cardWidth: 320; cardHeight: 230
				onDismissed: win.stopRing(false)
				Ico {
					id: bellIco
					anchors.horizontalCenter: parent.horizontalCenter; y: 24; name: "bell"; size: 40; color: "#ff9f0a"
					SequentialAnimation on rotation { running: ringSheet.open; loops: Animation.Infinite; NumberAnimation { to: 14; duration: 90 } NumberAnimation { to: -14; duration: 180 } NumberAnimation { to: 0; duration: 90 } PauseAnimation { duration: 500 } }
				}
				Text { anchors.horizontalCenter: parent.horizontalCenter; y: 78; text: win.ringing ? (win.ringing.label || (win.ringing.kind === "timer" ? "Timer" : "Alarm")) : ""; color: Theme.text; font { family: Theme.font; pixelSize: 18; weight: Font.Bold } }
				Text { anchors.horizontalCenter: parent.horizontalCenter; y: 106; text: win.ringing ? (win.ringing.kind === "timer" ? "Timer finished" : win.ringing.time || "") : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Row {
					anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 } spacing: 10
					UiButton { visible: !!win.ringing && win.ringing.kind === "alarm" && win.ringing.snooze !== false; text: "Snooze"; width: 110; height: 36; onClicked: win.stopRing(true) }
					UiButton { text: "Stop"; width: 110; height: 36; kind: "tint"; tint: "#ff9f0a"; onClicked: win.stopRing(false) }
				}
			}
			UiMenu { id: menu }
		}
		function addNew() {
			if (tab === 0) citySheet.open = true
			else if (tab === 1) alarmSheet.edit(null)
			else if (tab === 3) timerSheet.open = true
		}
	}
}
