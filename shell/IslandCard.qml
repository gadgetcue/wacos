import "lib/Paths.js" as Paths
import QtQuick
import Quickshell
import Quickshell.Widgets
import "lib/Dates.js" as Dates
import "lib/IslandLines.js" as Lines
import Quickshell.Io
import Quickshell.Services.UPower

// One card of the Island: the Smart Stack shows one at a time, the tabs show them in pairs.
// The card is a rounded tile; what is inside depends on its id.
Item {
	id: card
	property string cid: ""
	property real w: 408
	property bool pinnable: false
	readonly property string tint: Isle.cardTint(cid)
	width: w
	height: body.item ? body.item.implicitHeight : 96

	Rectangle {
		anchors.fill: parent
		radius: 28
		color: card.tint !== "" ? Qt.tint("#1c1c1c", Qt.alpha(card.tint, 0.30)) : "#1c1c1c"
	}
	Loader {
		id: body
		anchors.fill: parent
		sourceComponent: {
			const own = ({ media: mediaC, activities: activitiesC, calendar: calendarC, weather: weatherC, reminders: remindersC, worldclock: clockC,
				screenshot: shotC, rings: ringsC, tools: toolsC, battery: batteryC, system: systemC, storage: storageC, calculator: calcC, network: networkC,
				month: monthC, sun: sunC, moonphase: moonC, note: noteC, yearprogress: yearC, countdown: countdownC, converter: convertC, recentfiles: recentC,
				liveactivity: liveC, multitimer: timersC, shotstrip: stripC, controls: controlsC, siri: siriC, search: searchC, translate: translateC, grab: moreC, prompter: moreC, sports: moreC, watchlist: moreC, recentplayed: playedC, photo: pictureC, memories: pictureC,
				quote: wordsC, word: wordsC, tips: wordsC, aiapps: aiC })[card.cid]
			return own || faceC
		}
	}

	Component { id: moreC; IslandMoreCard { cid: card.cid } }
	// Drag a card out of the Island to keep it on the desktop.
	DragHandler {
		enabled: card.pinnable && Isle.open && Isle.on("island-pinout") && Isle.view === ""
		target: null
		property point last
		onActiveChanged: {
			if (active) return
			if (Math.abs(last.x) > 150 || last.y > 120) { const at = card.mapToItem(null, 0, 0); Isle.pin(card.cid, Isle.winLeft + at.x + last.x, at.y + last.y); Isle.close() }
		}
		onActiveTranslationChanged: if (active) last = Qt.point(activeTranslation.x, activeTranslation.y)
	}

	// Every card starts the same way: its symbol and name in the card's colour.
	component Head: Item {
		property string symbol: ""
		property string text: ""
		property color tone: "#ffffff"
		x: 18; y: 6; height: 18; width: parent ? parent.width - 36 : 0
		Ico { anchors.verticalCenter: parent.verticalCenter; name: parent.symbol; size: 14; color: parent.tone }
		IslandText { x: 20; anchors.verticalCenter: parent.verticalCenter; text: parent.text; size: 12; bold: true; color: parent.tone }
	}
	component Title: IslandText { size: 11; dim: true; bold: true; font.capitalization: Font.AllUppercase; font.letterSpacing: 0.4 }
	component Bar: Rectangle {
		property real value: 0
		property color tone: "#ffffff"
		height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.16)
		Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.value)); height: parent.height; radius: 2.5; color: parent.tone }
	}

	// ---- a desktop widget drawn on the card (Screen Time, AI Usage: their numbers belong to the widgets) ----
	Component {
		id: faceC
		Item {
			implicitHeight: 96
			readonly property var def: Isle.cardDef(card.cid)
			Loader {
				id: fl
				anchors.centerIn: parent
				scale: 96 / 164
				Component.onCompleted: if (Isle.hasFaces && parent.def && parent.def.face) setSource(Qt.resolvedUrl("widgets/Face.qml"), { type: parent.def.face, size: 1, conf: "", width: 344, height: 164 })
			}
			Column {
				visible: fl.status !== Loader.Ready
				anchors.centerIn: parent; spacing: 3
				IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.def ? parent.parent.def.name : ""; bold: true; size: 14 }
				IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: "Shown once its widget is installed"; dim: true; size: 12 }
			}
		}
	}

	Component { id: mediaC; IslandMedia { compact: !Isle.on("island-lyrics") || Isle.lyricLines.length === 0 } }

	// ---- live activities: one row each, with its buttons ----
	Component {
		id: activitiesC
		Item {
			implicitHeight: Math.max(96, col.implicitHeight + 24)
			// Nothing running: start a timer or the stopwatch from here.
			Row {
				visible: Isle.activities.length === 0
				anchors.centerIn: parent; spacing: 6
				Rectangle { width: 30; height: 30; radius: 15; color: Qt.rgba(1, 0.62, 0.04, 0.22); Ico { anchors.centerIn: parent; name: "stopwatch"; size: 16; color: "#ff9f0a" } }
				Repeater {
					model: [1, 5, 10, 25]
					IslandButton { required property int modelData; size: 30; width: 60; label: modelData + " min"; onClicked: Isle.addTimer(modelData, "") }
				}
				IslandButton { size: 30; label: "Stopwatch"; onClicked: Isle.stopwatchToggle() }
			}
			Column {
				id: col
				x: 14; y: 12; width: parent.width - 28; spacing: 10
				Repeater {
					model: Isle.activities
					Item {
						id: row
						required property var modelData
						width: col.width; height: 40
						Rectangle { id: well; width: 36; height: 36; radius: 18; y: 2; color: Qt.alpha(row.modelData.tint || "#ffffff", 0.2)
							Ico { anchors.centerIn: parent; name: row.modelData.icon || "info"; size: 17; color: row.modelData.tint || "#ffffff" } }
						Column {
							anchors { left: well.right; leftMargin: 10; right: acts.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
							spacing: 3
							IslandText { width: parent.width; text: row.modelData.title || ""; bold: true }
							IslandText { visible: text !== ""; width: parent.width; size: 12; dim: true
								text: row.modelData.value || row.modelData.sub || (row.modelData.clock ? Isle.mmss((clock.date.getTime() - row.modelData.clock) / 1000) : "") }
							Bar { visible: row.modelData.progress !== undefined && row.modelData.progress >= 0; width: parent.width; value: row.modelData.progress || 0; tone: row.modelData.tint || "#ffffff" }
						}
						Row {
							id: acts
							anchors { right: parent.right; verticalCenter: parent.verticalCenter }
							spacing: 6
							Repeater {
								model: row.modelData.actions || []
								IslandButton { required property var modelData; label: modelData.label; size: 28; onClicked: Isle.activityAct(row.modelData, modelData) }
							}
						}
					}
				}
			}
			SystemClock { id: clock; precision: SystemClock.Seconds }
		}
	}

	// ---- calendar: today, and what is next from an .ics file ----
	Component {
		id: calendarC
		Item {
			id: cal
			implicitHeight: 96
			property var events: []
			readonly property string ics: Isle.on("island-ics", false) ? Isle.str("island-ics-path", "") : ""
			SystemClock { id: now; precision: SystemClock.Minutes }
			FileView {
				path: cal.ics
				onLoaded: {
					const out = [], t0 = new Date(); t0.setHours(0, 0, 0, 0)
					for (const block of text().split("BEGIN:VEVENT").slice(1)) {
						const s = /\nSUMMARY[^:\n]*:(.*)/.exec(block), d = /\nDTSTART[^:\n]*:(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d))?/.exec(block)
						if (!s || !d) continue
						const at = new Date(Number(d[1]), Number(d[2]) - 1, Number(d[3]), Number(d[4] || 0), Number(d[5] || 0))
						if (at >= t0) out.push({ at: at, allDay: d[4] === undefined, text: s[1].trim().replace(/\\,/g, ",") })
					}
					out.sort((a, b) => a.at - b.at); cal.events = out.slice(0, 3)
				}
			}
			Head { symbol: "cal"; text: Qt.formatDate(now.date, "MMMM"); tone: "#ff453a" }
			IslandText { x: 18; y: 28; text: Qt.formatDate(now.date, "d"); size: 27; bold: true }
			IslandText { x: 18; y: 66; text: Qt.formatDate(now.date, "dddd"); size: 12; dim: true }
			Column {
				x: 116; y: 14; width: parent.width - 134; spacing: 6
				IslandText { visible: cal.events.length === 0; width: parent.width; dim: true; size: 12; wrapMode: Text.WordWrap; maximumLineCount: 3
					text: cal.ics === "" ? "No events today. Add a calendar file in Settings to see what is next." : "No more events" }
				Repeater {
					model: cal.events
					Row {
						required property var modelData
						spacing: 7
						Rectangle { width: 3; height: 18; radius: 1.5; color: "#ff453a" }
						IslandText { width: card.w - 160; size: 12
							text: (Qt.formatDate(modelData.at, "yyyyMMdd") === Qt.formatDate(now.date, "yyyyMMdd") ? "" : Qt.formatDate(modelData.at, "ddd") + " ") + (modelData.allDay ? "" : Qt.formatTime(modelData.at, "h:mm") + "  ") + modelData.text }
					}
				}
			}
			MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["wacos-app", "calendar"]); Isle.close() } }
		}
	}

	// ---- weather ----
	Component {
		id: weatherC
		Item {
			implicitHeight: 96
			Component.onCompleted: Isle.wantWeather()
			readonly property var wx: Isle.weather
			Rectangle {
				anchors.fill: parent
				radius: 28
				gradient: Gradient {
					GradientStop { position: 0; color: "#1f5fae" }
					GradientStop { position: 1; color: "#3f8fd6" }
				}
			}
			IslandText { x: 18; y: 8; width: 130; text: wx ? wx.city : (Prefs.weatherCity || "Weather"); bold: true; size: 12 }
			IslandText { x: 18; y: 24; text: wx ? Math.round(wx.temp) + "°" : "--"; size: 34; font.weight: Font.Light }
			IslandText { x: 18; y: 70; width: 130; size: 12; text: wx ? Isle.weatherWord(wx.code) : (Isle.weatherState === "error" ? "No connection" : "Loading") }
			IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 8; visible: !!wx; size: 12; text: wx ? "H " + Math.round(wx.hi) + "°   L " + Math.round(wx.lo) + "°" : "" }
			Row {
				anchors { right: parent.right; rightMargin: 14 }
				y: 30; spacing: 4
				Repeater {
					model: wx && wx.hourly ? wx.hourly : []
					Column {
						required property var modelData
						width: 40; spacing: 4
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 11; opacity: 0.8 }
						Ico { anchors.horizontalCenter: parent.horizontalCenter; name: Isle.weatherIcon(modelData.code); size: 17; color: "#ffffff" }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.temp) + "°"; size: 12; bold: true }
					}
				}
			}
		}
	}

	// ---- reminders: the next few from the Reminders app, tick to finish ----
	Component {
		id: remindersC
		Item {
			id: rem
			implicitHeight: 96
			AppStore { id: db; name: "reminders" }
			readonly property var all: db.items.filter(r => !r.done)
			property bool adding: false
			function setDone(id) { db.items = Dates.tick(db.items, id, Dates.key(new Date()), Date.now()); db.save() }
			Rectangle {
				x: 18; y: 8; width: 28; height: 28; radius: 14; color: pa.containsMouse ? "#0a84ff" : "#dc0a84ff"
				Ico { anchors.centerIn: parent; name: "plus"; size: 16; color: "#ffffff" }
				MouseArea { id: pa; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; onClicked: { rem.adding = !rem.adding; if (rem.adding) nf.focusNow() } }
			}
			IslandText { x: 46; y: 8; width: 44; horizontalAlignment: Text.AlignHCenter; text: rem.all.length; size: 22; bold: true }
			IslandText { x: 18; y: 68; text: "Reminders"; size: 12; color: "#0a84ff"
				MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { Quickshell.execDetached(["wacos-app", "reminders"]); Isle.close() } } }
			IslandText { visible: rem.all.length === 0 && !rem.adding; x: 98; width: parent.width - 112; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; text: "No reminders"; dim: true }
			Column {
				visible: !rem.adding
				x: 98; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 112
				Repeater {
					model: rem.all.slice(0, 3)
					Item {
						required property var modelData
						width: parent.width; height: 27
						Rectangle { x: 2; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; radius: 8.5; color: tick.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"; border { width: 1.5; color: Qt.rgba(1, 1, 1, 0.47) }
							MouseArea { id: tick; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; onClicked: rem.setDone(modelData.id) } }
						IslandText { x: 28; width: parent.width - 30; anchors.verticalCenter: parent.verticalCenter; text: modelData.text }
					}
				}
			}
			IslandField {
				id: nf
				visible: rem.adding; x: 98; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 112; hint: "New reminder"
				onAccepted: t => { if (t.trim() !== "") { db.items = db.items.concat([{ id: Date.now(), text: t.trim(), done: false, flag: false, due: "", list: "Reminders" }]); db.save() } text = ""; rem.adding = false }
			}
		}
	}

	// ---- world clock ----
	Component {
		id: clockC
		Item {
			id: wc
			implicitHeight: 96
			readonly property var zones: Isle.str("island-clocks", "London=Europe/London,New York=America/New_York,Tokyo=Asia/Tokyo").split(",").map(s => s.split("=")).filter(z => z.length === 2).slice(0, 3)
			property var times: []
			SystemClock { id: tick; precision: SystemClock.Minutes; onDateChanged: zp.running = true }
			Process {
				id: zp
				running: true
				command: ["sh", "-c", 'for z in "$@"; do TZ="$z" date "+%H:%M|%a"; done', "sh"].concat(wc.zones.map(z => z[1]))
				stdout: StdioCollector { onStreamFinished: { wc.times = text.trim().split("\n"); face.requestPaint() } }
			}
			Canvas {
				id: face
				x: 18; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72
				onPaint: {
					const g = getContext("2d"), t = ((wc.times[0] || "10:10").split("|")[0]).split(":"), h = Number(t[0]), m = Number(t[1])
					g.reset(); g.translate(36, 36)
					g.fillStyle = "#ffffff"; g.beginPath(); g.arc(0, 0, 36, 0, 2 * Math.PI); g.fill()
					g.strokeStyle = "#1c1c1c"; g.lineCap = "round"
					for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; g.lineWidth = 1.5; g.beginPath(); g.moveTo(30 * Math.sin(a), -30 * Math.cos(a)); g.lineTo(33 * Math.sin(a), -33 * Math.cos(a)); g.stroke() }
					function hand(a, len, w) { g.lineWidth = w; g.beginPath(); g.moveTo(0, 0); g.lineTo(len * Math.sin(a), -len * Math.cos(a)); g.stroke() }
					hand((h % 12 + m / 60) * Math.PI / 6, 18, 3.5); hand(m * Math.PI / 30, 27, 2.5)
					g.fillStyle = "#ff9f0a"; g.beginPath(); g.arc(0, 0, 3, 0, 2 * Math.PI); g.fill()
				}
			}
			Column {
				x: 108; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 126; spacing: 3
				Repeater {
					model: wc.zones
					Item {
						required property var modelData
						required property int index
						width: parent.width; height: 24
						IslandText { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; bold: true; width: parent.width - 110 }
						IslandText { anchors { right: time.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: (wc.times[index] || "|").split("|")[1]; size: 11; dim: true }
						IslandText { id: time; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: (wc.times[index] || "--:--|").split("|")[0]; size: 17; font.weight: Font.Light; font.features: ({ tnum: 1 }) }
					}
				}
			}
		}
	}

	// ---- screenshot and recording ----
	Component {
		id: shotC
		Item {
			id: sh
			implicitHeight: 96
			readonly property int delay: Isle.num("capture-delay", 0)
			function run(what) { Isle.close(); Quickshell.execDetached(["sh", "-c", "sleep \"$1\"; exec wacos-capture \"$2\"", "sh", String(Math.max(0.5, what === "record" ? 0.5 : sh.delay)), what]) }
			Row {
				x: 12; y: 6
				Repeater {
					model: [{ i: "display", t: "Screen", c: "full" }, { i: "window", t: "Window", c: "window" }, { i: "viewfinder", t: "Area", c: "area" }, { i: "record", t: Isle.recording ? "Stop" : "Record", c: Isle.recording ? "stop" : "record" }]
					Column {
						required property var modelData
						width: (card.w - 24) / 4; spacing: 4
						IslandButton { anchors.horizontalCenter: parent.horizontalCenter; size: 34; icon: modelData.i; tint: modelData.i === "record" ? "#ff453a" : "#ffffff"; onClicked: sh.run(modelData.c) }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 11; dim: true }
					}
				}
			}
			Row {
				anchors.horizontalCenter: parent.horizontalCenter; y: 66; spacing: 8
				IslandButton { size: 22; label: sh.delay === 0 ? "No delay" : "Delay " + sh.delay + " s"; lit: sh.delay !== 0; onClicked: Prefs.setOpt("capture-delay", sh.delay === 0 ? 3 : sh.delay < 5 ? 5 : sh.delay < 10 ? 10 : 0) }
				IslandButton { size: 22; label: "Capture toolbar"; onClicked: sh.run("toolbar") }
			}
		}
	}

	// ---- focus and habit rings ----
	Component {
		id: ringsC
		Item {
			id: rg
			implicitHeight: 96
			readonly property var list: [{ k: "focus", t: "Focus", c: "#ff375f", goal: Isle.num("island-focus-goal", 120), unit: " min" },
				{ k: "water", t: "Water", c: "#0a84ff", goal: Isle.num("island-water-goal", 8), unit: "" },
				{ k: "stand", t: "Stand", c: "#ff9f0a", goal: Isle.num("island-stand-goal", 12), unit: "" }]
			readonly property bool started: Isle.pomoRunning || Isle.pomoLeft < Isle.pomoTotal || Isle.pomoBreak
			Repeater {
				model: rg.list
				IslandRing {
					required property var modelData
					required property int index
					readonly property real d: 86 - index * 22
					x: 22 + index * 11; y: 5 + index * 11; size: d; line: 9; color: modelData.c
					value: (Isle.day[modelData.k] || 0) / Math.max(1, modelData.goal)
				}
			}
			Column {
				x: 122; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 222
				Repeater {
					model: rg.list
					IslandText {
						required property var modelData
						width: parent.width; height: 29; verticalAlignment: Text.AlignVCenter; size: 12; color: modelData.c
						text: (modelData.k === "focus" && rg.started ? (Isle.pomoBreak ? "Break" : "Focus") + "  " + Isle.mmss(Isle.pomoLeft) + (Isle.pomoRunning ? "" : "  paused") : modelData.t + "  " + (Isle.day[modelData.k] || 0) + " / " + modelData.goal + modelData.unit)
					}
				}
			}
			Column {
				anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
				spacing: 4
				IslandButton { width: 76; size: 25; label: Isle.pomoRunning ? "Pause" : rg.started ? "Resume" : "Start"; tint: rg.started ? "#ffffff" : "#30d158"; wash: tint; onClicked: Isle.pomoToggle() }
				IslandButton { width: 76; size: 25; label: "+ Glass"; onClicked: { Isle.dayAdd("water", 1); Isle.lastWater = Date.now() } }
				IslandButton { width: 76; size: 25; label: rg.started ? "Stop" : "Stood up"; tint: rg.started ? "#ff453a" : "#ffffff"; wash: tint; onClicked: { if (rg.started) Isle.pomoReset(); else { Isle.dayAdd("stand", 1); Isle.lastStand = Date.now() } } }
			}
		}
	}

	// ---- tools: quick switches ----
	Component {
		id: toolsC
		Item {
			id: tl
			implicitHeight: 96
			Row {
				anchors.centerIn: parent
				Repeater {
					model: [{ i: "note", t: "Note", c: "#ffd60a", on: Isle.on("island-notes"), run: () => Isle.tab = "note" },
						{ i: "calc", t: "Calculate", c: "#ff9f0a", on: Isle.on("island-calc"), run: () => Isle.view = "calc" },
						{ i: "viewfinder", t: "Screenshot", c: "#0a84ff", on: Isle.on("island-screenshot"), run: () => { Isle.close(); Quickshell.execDetached(["sh", "-c", "sleep 0.5; exec wacos-capture toolbar"]) } },
						{ i: Isle.recording ? "stop" : "record", t: Isle.recording ? "Stop" : "Record", c: "#ff453a", on: true, run: () => { Isle.close(); Quickshell.execDetached(["sh", "-c", "sleep 0.5; exec wacos-capture \"$1\"", "sh", Isle.recording ? "stop" : "record"]) } }].filter(e => e.on)
					Rectangle {
						id: tile
						required property var modelData
						width: 86; height: 80; radius: 20; color: ta.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : "transparent"
						scale: ta.pressed ? 0.95 : 1
						Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 40; height: 40; radius: 20; color: Qt.alpha(tile.modelData.c, 0.22)
							Ico { anchors.centerIn: parent; name: tile.modelData.i; size: 20; color: tile.modelData.c } }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; y: 56; text: tile.modelData.t; size: 12; bold: true }
						MouseArea { id: ta; anchors.fill: parent; hoverEnabled: true; onClicked: tile.modelData.run() }
					}
				}
			}
		}
	}

	// ---- batteries: this computer and wireless devices ----
	Component {
		id: batteryC
		Item {
			id: bat
			implicitHeight: 96
			readonly property var list: {
				const out = []
				if (Isle.battery) out.push({ name: "This computer", v: Isle.batteryLevel, charging: Isle.charging, icon: "laptop" })
				for (const d of UPower.devices.values) if (d !== Isle.battery && !d.isLaptopBattery && d.percentage > 0 && d.model !== "") out.push({ name: d.model, v: d.percentage, charging: false, icon: "headphones" })
				return out.slice(0, 4)
			}
			Head { symbol: "batt"; text: "Batteries"; tone: "#30d158" }
			IslandText { visible: bat.list.length === 0; x: 18; y: 44; text: "No battery devices"; dim: true }
			Row {
				x: (parent.width - bat.list.length * (parent.width - 36) / 4) / 2; y: 28
				Repeater {
					model: bat.list
					Column {
						required property var modelData
						width: (card.w - 36) / 4; spacing: 3
						Item { width: 42; height: 42; anchors.horizontalCenter: parent.horizontalCenter
							IslandRing { size: 42; line: 4.5; value: modelData.v; color: modelData.v <= 0.2 && !modelData.charging ? "#ff453a" : "#30d158" }
							Ico { anchors.centerIn: parent; name: modelData.charging ? "bolt" : modelData.icon; size: 17; color: "#ffffff" } }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.v * 100) + "%"; size: 12 }
					}
				}
			}
		}
	}

	// ---- system activity, and what is using the microphone, camera or screen ----
	Component {
		id: systemC
		Item {
			id: sy
			implicitHeight: 96 + (Isle.uses.length > 0 && Isle.on("island-privacy") ? 26 : 0)
			readonly property var rows: [{ t: "CPU", v: Shell.cpu, c: "#ff375f" }, { t: "Memory", v: Shell.mem, c: "#30d158" }, { t: "System disk", v: Shell.disk, c: "#64d2ff" }]
			Repeater {
				model: sy.rows
				IslandRing {
					required property var modelData
					required property int index
					x: 22 + index * 10; y: 7 + index * 10; size: 82 - index * 20; line: 8.5; color: modelData.c; value: modelData.v / 100
				}
			}
			Column {
				x: 120; y: 14; width: parent.width - 138
				Repeater {
					model: sy.rows
					Item {
						required property var modelData
						width: parent.width; height: 22
						IslandText { anchors.verticalCenter: parent.verticalCenter; text: modelData.t; size: 12; color: modelData.c }
						IslandText { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(modelData.v) + "%"; bold: true; font.features: ({ tnum: 1 }) }
					}
				}
			}
			Row {
				x: 18; y: 96; spacing: 12
				visible: Isle.uses.length > 0 && Isle.on("island-privacy")
				Repeater {
					model: Isle.uses
					Row {
						required property var modelData
						spacing: 5
						Rectangle { width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: modelData.kind === "mic" ? "#ff9f0a" : modelData.kind === "camera" ? "#30d158" : "#bf5af2" }
						IslandText { size: 12; text: (Isle.on("island-privacy-apps") && modelData.app ? modelData.app + ": " : "") + (modelData.kind === "mic" ? "microphone" : modelData.kind === "camera" ? "camera" : "screen") }
					}
				}
			}
			MouseArea { anchors.fill: parent; z: -1; onClicked: { Quickshell.execDetached(["wacos-app", "activity"]); Isle.close() } }
		}
	}

	Component {
		id: storageC
		Item {
			id: st
			implicitHeight: 96
			property var parts: []                 // [{ name, kb }]
			property string total: ""
			Process {
				running: true
				command: ["sh", "-c", 'df -h --output=used,size,avail "$HOME" | tail -1; cd "$HOME" && du -sk Documents Downloads Pictures Music Videos 2>/dev/null']
				stdout: StdioCollector { onStreamFinished: {
					const l = text.trim().split("\n"), d = l[0].trim().split(/\s+/)
					st.total = d[2] + "B free of " + d[1] + "B"
					st.parts = l.slice(1).map(s => s.split(/\s+/)).map(p => ({ name: p[1], kb: Number(p[0]) })).filter(p => p.kb > 0).sort((a, b) => b.kb - a.kb).slice(0, 3)
				} }
			}
			Head { symbol: "disk"; text: "Storage"; tone: "#64d2ff" }
			IslandText { x: 18; y: 28; width: parent.width - 36; text: st.total; bold: true }
			Bar { x: 18; y: 52; width: parent.width - 36; height: 6; radius: 3; value: Shell.disk / 100; tone: "#64d2ff" }
			IslandText { x: 18; y: 68; width: parent.width - 36; size: 12; dim: true; text: st.parts.map(p => p.name + " " + Isle.human(p.kb * 1024)).join("   ") }
		}
	}

	Component {
		id: networkC
		Item {
			id: nw
			implicitHeight: 96
			property string name: ""
			property string type: ""
			Process {
				running: true
				command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | grep -v loopback | head -1"]
				stdout: StdioCollector { onStreamFinished: { const l = text.trim().split(":"); nw.name = l[0] || ""; nw.type = l[1] || "" } }
			}
			readonly property var bt: UPower.devices.values.filter(d => d !== Isle.battery && !d.isLaptopBattery && d.model !== "" && d.percentage > 0)
			Head { symbol: "globe"; text: "Connectivity"; tone: "#0a84ff" }
			Rectangle { x: 18; y: 30; width: 32; height: 32; radius: 16; color: nw.name === "" ? Qt.rgba(1, 1, 1, 0.2) : "#0a84ff"
				Ico { anchors.centerIn: parent; name: nw.name === "" ? "wifioff" : nw.type.indexOf("ethernet") >= 0 ? "ethernet" : "wifi"; size: 17; color: "#ffffff" } }
			IslandText { x: 60; y: 29; width: parent.width - 180; bold: true; text: nw.name === "" ? "Offline" : nw.type.indexOf("wireless") >= 0 ? "Wi-Fi" : "Ethernet" }
			IslandText { x: 60; y: 47; width: parent.width - 180; size: 12; dim: true; text: nw.name === "" ? "Not connected" : nw.name }
			IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 29; size: 12; color: "#30d158"; text: "↓ " + Shell.speed(Shell.netDown) }
			IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 47; size: 12; color: "#ff9f0a"; text: "↑ " + Shell.speed(Shell.netUp) }
			IslandText { x: 18; y: 69; width: parent.width - 36; size: 12; dim: true; text: nw.bt.length === 0 ? "No Bluetooth battery devices connected" : "Bluetooth: " + nw.bt.map(d => d.model).join(", ") }
			Component.onCompleted: Isle.wantNet += 1
			Component.onDestruction: Isle.wantNet -= 1
		}
	}

	// ---- calculator: type a sum, the answer shows as you type; Return copies it ----
	Component {
		id: calcC
		Item {
			id: cc
			implicitHeight: 96
			property string answer: ""
			Head { symbol: "calc"; text: "Calculator"; tone: "#ff9f0a" }
			IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 4; width: parent.width - 150; horizontalAlignment: Text.AlignRight; text: cc.answer === "" ? "" : "= " + cc.answer; size: 17; bold: true }
			IslandField {
				id: cf
				x: 18; y: 40; width: parent.width - 36; height: 34; hint: "12 * (3 + 4), sqrt(2), 5 km in mi"
				onEdited: t => cc.answer = Isle.calc(t)
				onAccepted: { if (cc.answer !== "") { Isle.copy(cc.answer); Isle.showToastLine("Copied " + cc.answer) } }
				Component.onCompleted: if (Isle.view === "calc") focusNow()
			}
		}
	}

	Component {
		id: convertC
		Item {
			id: cv
			implicitHeight: 96
			readonly property var kinds: ["km mi", "kg lb", "c f", "l gal", "m ft", "cm in", "g oz", "mb gb"]
			property int kind: 0
			property bool flip: false
			property int amount: 1
			readonly property var pair: { const p = kinds[kind].split(" "); return flip ? [p[1], p[0]] : p }
			readonly property string result: Isle.calc(amount + " " + pair[0] + " in " + pair[1])
			Head { symbol: "repeat"; text: "Unit converter"; tone: "#30d158" }
			IslandText { x: 18; y: 27; width: parent.width - 36; size: 24; bold: true; text: cv.amount + " " + cv.pair[0] + "  =  " + (isNaN(parseFloat(cv.result)) ? "" : Number(parseFloat(cv.result).toFixed(2))) + " " + cv.pair[1] }
			Row {
				x: 18; y: 63; spacing: 6
				Repeater {
					model: [{ t: "−10", run: () => cv.amount -= 10 }, { t: "−1", run: () => cv.amount -= 1 }, { t: "+1", run: () => cv.amount += 1 }, { t: "+10", run: () => cv.amount += 10 },
						{ t: "Swap", run: () => cv.flip = !cv.flip }, { t: "Unit", run: () => { cv.kind = (cv.kind + 1) % cv.kinds.length; cv.flip = false } }]
					IslandButton { required property var modelData; width: (card.w - 66) / 6; size: 24; label: modelData.t; onClicked: modelData.run() }
				}
			}
		}
	}

	// ---- month ----
	Component {
		id: monthC
		Item {
			id: mo
			implicitHeight: 96
			SystemClock { id: mnow; precision: SystemClock.Hours }
			readonly property date first: new Date(mnow.date.getFullYear(), mnow.date.getMonth(), 1)
			readonly property int lead: first.getDay()
			readonly property int days: new Date(mnow.date.getFullYear(), mnow.date.getMonth() + 1, 0).getDate()
			readonly property real rh: 86 / (Math.ceil((lead + days) / 7) + 1)
			Head { symbol: "cal"; text: Qt.formatDate(mnow.date, "MMMM"); tone: "#ff453a" }
			IslandText { x: 18; y: 28; text: mnow.date.getDate(); size: 27; bold: true }
			IslandText { x: 18; y: 66; text: Qt.formatDate(mnow.date, "dddd"); size: 12; dim: true }
			Grid {
				x: 112; y: 5; columns: 7
				Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; IslandText { required property string modelData; width: (card.w - 130) / 7; height: mo.rh; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; size: 10; dim: true } }
				Repeater {
					model: mo.lead + mo.days
					Item {
						required property int index
						readonly property int d: index - mo.lead + 1
						width: (card.w - 130) / 7; height: mo.rh
						Rectangle { anchors.centerIn: parent; visible: parent.d === mnow.date.getDate(); width: mo.rh + 2; height: width; radius: width / 2; color: "#ff453a" }
						IslandText { anchors.centerIn: parent; visible: parent.d > 0; text: parent.d; size: 10 }
					}
				}
			}
		}
	}

	// ---- sunrise and sunset ----
	Component {
		id: sunC
		Item {
			id: su
			implicitHeight: 96
			Component.onCompleted: Isle.wantWeather()
			readonly property var wx: Isle.weather
			SystemClock { id: snow; precision: SystemClock.Minutes }
			function mins(s) { const p = String(s).split(":"); return Number(p[0]) * 60 + Number(p[1]) }
			readonly property int rise: wx ? mins(wx.sunrise) : 0
			readonly property int set: wx ? mins(wx.sunset) : 0
			Head { symbol: "sunrise"; text: "Sunrise and sunset"; tone: "#ff9f0a" }
			IslandText { visible: !su.wx; x: 18; y: 44; dim: true; text: Isle.weatherState === "error" ? "No connection" : "Loading" }
			Item {
				visible: !!su.wx; width: parent.width; height: parent.height
				IslandText { x: 18; y: 27; text: su.wx ? su.wx.sunrise : ""; size: 24; bold: true }
				IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 27; text: su.wx ? su.wx.sunset : ""; size: 24; bold: true }
				Bar { x: 18; y: 63; width: parent.width - 36; value: (snow.date.getHours() * 60 + snow.date.getMinutes() - su.rise) / Math.max(1, su.set - su.rise); tone: "#ffd60a" }
				IslandText { x: 18; y: 72; size: 11; dim: true; text: "Sunrise" }
				IslandText { anchors.horizontalCenter: parent.horizontalCenter; y: 72; size: 11; dim: true; text: Math.floor((su.set - su.rise) / 60) + " h " + (su.set - su.rise) % 60 + " min of daylight" }
				IslandText { anchors.right: parent.right; anchors.rightMargin: 18; y: 72; size: 11; dim: true; text: "Sunset" }
			}
		}
	}

	// ---- moon phase, worked out from the date ----
	Component {
		id: moonC
		Item {
			id: mn
			implicitHeight: 96
			readonly property real age: (((Date.now() / 86400000 - 10962.26) % 29.530589) + 29.530589) % 29.530589    // days since new moon
			readonly property real phase: age / 29.530589
			readonly property real lit: (1 - Math.cos(2 * Math.PI * phase)) / 2
			readonly property string name: ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"][Math.floor(phase * 8 + 0.5) % 8]
			readonly property real toFull: (29.530589 / 2 - age + 29.530589) % 29.530589
			Head { symbol: "moon"; text: "Moon"; tone: "#7d7aff" }
			Canvas {
				x: 20; y: 30; width: 54; height: 54
				onPaint: {
					const g = getContext("2d"), r = 27, k = Math.cos(2 * Math.PI * mn.phase), side = mn.phase < 0.5 ? 1 : -1
					g.reset(); g.translate(r, r)
					g.fillStyle = "rgba(255,255,255,0.2)"; g.beginPath(); g.arc(0, 0, r, 0, 2 * Math.PI); g.fill()
					g.fillStyle = "#ebe8da"; g.beginPath()
					for (let i = 0; i <= 32; i++) { const a = Math.PI * i / 32 - Math.PI / 2; g.lineTo(side * r * Math.cos(a), r * Math.sin(a)) }
					for (let j = 32; j >= 0; j--) { const b = Math.PI * j / 32 - Math.PI / 2; g.lineTo(side * k * r * Math.cos(b), r * Math.sin(b)) }
					g.fill()
				}
			}
			IslandText { x: 88; y: 31; text: mn.name; bold: true; size: 14 }
			IslandText { x: 88; y: 51; text: Math.round(mn.lit * 100) + "% lit"; dim: true; size: 12 }
			IslandText { x: 88; y: 68; text: mn.toFull < 1 || mn.toFull > 28.5 ? "Full moon now" : "Full moon in " + Math.round(mn.toFull) + " days"; dim: true; size: 12 }
		}
	}

	// ---- quick note ----
	Component {
		id: noteC
		Item {
			implicitHeight: 96
			property bool copied: false
			Timer { id: cp; interval: 1200; onTriggered: parent.copied = false }
			Head { symbol: "note"; text: "Quick Note"; tone: "#ffd60a" }
			Row {
				anchors { right: parent.right; rightMargin: 18 }
				y: 5; spacing: 6
				IslandButton { width: 58; size: 24; label: parent.parent.copied ? "Copied" : "Copy"; onClicked: if (Isle.note !== "") { Isle.copy(Isle.note); parent.parent.copied = true; cp.restart() } }
				IslandButton { id: clr; property string undo: ""; width: 58; size: 24; label: undo !== "" && Isle.note === "" ? "Undo" : "Clear"
					onClicked: { if (undo !== "" && Isle.note === "") { Isle.note = undo; undo = "" } else { undo = Isle.note; Isle.note = "" } } }
			}
			IslandText { visible: ne.text === "" && !ne.activeFocus; x: 18; y: 34; text: "Click to type a note"; dim: true }
			Flickable {
				id: fk
				x: 18; y: 33; width: parent.width - 36; height: 56; clip: true
				contentHeight: ne.implicitHeight
				TextEdit {
					id: ne
					width: parent.width
					wrapMode: TextEdit.Wrap; selectByMouse: true
					color: "#ffffff"; selectionColor: Theme.accent
					font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					text: Isle.note
					onTextChanged: if (text !== Isle.note) Isle.note = text
					onCursorRectangleChanged: fk.contentY = Math.max(0, Math.min(cursorRectangle.y, Math.max(fk.contentY, cursorRectangle.y + cursorRectangle.height - fk.height)))
					Component.onCompleted: if (Isle.tab === "note") forceActiveFocus()
				}
			}
		}
	}

	// ---- how far through the day, week, month and year ----
	Component {
		id: yearC
		Item {
			id: yr
			implicitHeight: 96
			SystemClock { id: ynow; precision: SystemClock.Minutes }
			readonly property var rows: {
				const d = ynow.date, y = d.getFullYear()
				const dayV = (d.getHours() * 60 + d.getMinutes()) / 1440
				const yearV = (d - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1))
				return [{ t: "Today", v: dayV, c: "#ff9f0a" }, { t: "Week", v: (d.getDay() + dayV) / 7, c: "#30d158" }, { t: String(y), v: yearV, c: "#0a84ff" }]
			}
			Head { symbol: "clock"; text: "Time progress"; tone: "#ff9f0a" }
			Column {
				x: 18; y: 29; width: parent.width - 36
				Repeater {
					model: yr.rows
					Item {
						required property var modelData
						width: parent.width; height: 19
						IslandText { anchors.verticalCenter: parent.verticalCenter; text: modelData.t; size: 12 }
						Bar { x: 56; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 108; height: 6; radius: 3; value: modelData.v; tone: modelData.c }
						IslandText { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.floor(modelData.v * 100) + "%"; size: 12; dim: true }
					}
				}
			}
		}
	}

	// ---- countdown to a day you choose ----
	Component {
		id: countdownC
		Item {
			id: cd
			implicitHeight: 96
			property bool editing: false
			readonly property string saved: Isle.str("island-countdown-date", "")
			readonly property string day: /^\d{4}-\d\d-\d\d$/.test(saved) ? saved : (new Date().getFullYear() + 1) + "-01-01"
			readonly property string title: saved === "" ? "New Year" : Isle.str("island-countdown-title", "the day")
			readonly property int days: { const t = new Date(); t.setHours(0, 0, 0, 0); return Math.round((new Date(day + "T00:00:00") - t) / 86400000) }
			Head { symbol: "cal"; text: "Countdown"; tone: "#ff375f" }
			IslandButton { anchors { right: parent.right; rightMargin: 18 } y: 5; width: 58; size: 24; label: cd.editing ? "Done" : "Edit"
				onClicked: { if (cd.editing && /^\d{4}-\d\d-\d\d$/.test(cdt.text)) { Prefs.setOpt("island-countdown-title", ct.text || "the day"); Prefs.setOpt("island-countdown-date", cdt.text) } cd.editing = !cd.editing } }
			IslandText { visible: !cd.editing; x: 18; y: 29; text: Math.abs(cd.days); size: 27; bold: true }
			IslandText { visible: !cd.editing; x: 18; y: 68; width: parent.width - 36
				text: cd.days === 0 ? "Today: " + cd.title : (Math.abs(cd.days) === 1 ? "day " : "days ") + (cd.days > 0 ? "until " : "since ") + cd.title }
			Row {
				visible: cd.editing; x: 18; y: 42; spacing: 8
				IslandField { id: ct; width: (card.w - 44) * 0.55; hint: "What for"; text: cd.title }
				IslandField { id: cdt; width: (card.w - 44) * 0.45; hint: "YYYY-MM-DD"; text: cd.day }
			}
		}
	}

	// ---- recent files ----
	Component {
		id: recentC
		Item {
			id: rf
			implicitHeight: 96
			property var files: []
			Process {
				running: true
				command: ["sh", "-c", 'cd "$HOME" && find Documents Downloads Desktop Pictures -maxdepth 2 -type f -not -name ".*" -printf "%T@ %p\\n" 2>/dev/null | sort -rn | head -3 | cut -d" " -f2-']
				stdout: StdioCollector { onStreamFinished: rf.files = text.trim() === "" ? [] : text.trim().split("\n") }
			}
			Head { symbol: "doc"; text: "Recent files"; tone: "#0a84ff" }
			IslandText { visible: rf.files.length === 0; x: 18; y: 44; text: "No recent files"; dim: true }
			Column {
				x: 18; y: 27; width: parent.width - 36
				Repeater {
					model: rf.files
					IslandText {
						required property string modelData
						width: parent.width; height: 21; verticalAlignment: Text.AlignVCenter
						text: modelData.split("/").pop().replace(/(.)\.[^.]*$/, "$1")
						color: ra.containsMouse ? "#0a84ff" : "#ffffff"
						MouseArea { id: ra; anchors.fill: parent; hoverEnabled: true; onClicked: { Quickshell.execDetached(["sh", "-c", 'exec wacos-open "$HOME/$1"', "sh", modelData]); Isle.close() } }
					}
				}
			}
		}
	}

	// ---- your own live activity: a title and how long ----
	Component {
		id: liveC
		Item {
			id: lv
			implicitHeight: 96
			readonly property var act: Isle.activities.find(a => a.id === "manual") || null
			property bool adding: false
			Head { symbol: "clock"; text: "Live activity"; tone: "#30d158" }
			IslandText { visible: !lv.act && !lv.adding; x: 18; y: 40; width: parent.width - 110; text: "Track a score, ride or delivery"; dim: true }
			IslandButton { visible: !lv.act && !lv.adding; anchors { right: parent.right; rightMargin: 18 } y: 38; width: 62; size: 24; label: "New"; onClicked: { lv.adding = true; lt.focusNow() } }
			Row {
				visible: !lv.act && lv.adding; x: 18; y: 38; spacing: 8
				IslandField { id: lt; width: card.w - 180; hint: "What are you doing?" }
				IslandField { id: lm; width: 60; hint: "min" }
				IslandButton { size: 32; label: "Start"; onClicked: { if (lt.text.trim() !== "") Isle.manualActivity(lt.text.trim(), Number(lm.text) || 0); lv.adding = false } }
			}
			IslandText { visible: !!lv.act; x: 18; y: 28; width: parent.width - 36; bold: true; size: 14; text: lv.act ? lv.act.title : "" }
			Bar { visible: !!lv.act && lv.act.progress >= 0; x: 18; y: 52; width: parent.width - 36; height: 6; radius: 3; value: lv.act ? Math.max(0, lv.act.progress || 0) : 0; tone: "#30d158" }
			IslandButton { visible: !!lv.act; anchors { right: parent.right; rightMargin: 18 } y: 66; width: 58; size: 22; label: "End"; tint: "#ff453a"; wash: tint; onClicked: Isle.manualActivity("", 0) }
		}
	}

	// ---- several timers, and a stopwatch with laps ----
	Component {
		id: timersC
		Item {
			implicitHeight: 96
			Head { symbol: "stopwatch"; text: "Timers and laps"; tone: "#ff9f0a" }
			IslandText { x: 18; y: 29; text: Isle.mmss(Isle.stopwatch); bold: true; size: 17; dim: !Isle.stopwatchOn; font.features: ({ tnum: 1 }) }
			IslandText { visible: Isle.laps.length > 0; x: 90; y: 32; size: 12; dim: true; text: "Lap " + Isle.laps.length + "  " + Isle.mmss(Isle.laps[0] - (Isle.laps[1] || 0)) }
			Row {
				anchors { right: parent.right; rightMargin: 18 }
				y: 27; spacing: 6; layoutDirection: Qt.RightToLeft
				IslandButton { width: 56; size: 24; label: Isle.stopwatchOn ? "Stop" : "Start"; tint: Isle.stopwatchOn ? "#ff453a" : "#30d158"; wash: tint; onClicked: Isle.stopwatchToggle() }
				IslandButton { visible: Isle.stopwatchOn; width: 56; size: 24; label: "Lap"; onClicked: Isle.lap() }
				IslandButton { visible: !Isle.stopwatchOn && Isle.stopwatch > 0; width: 56; size: 24; label: "Reset"; onClicked: Isle.stopwatchReset() }
			}
			Row {
				x: 18; y: 62; spacing: 6
				Repeater {
					model: Isle.timers.slice(0, 2)
					IslandButton { required property var modelData; width: 66; size: 24; label: Isle.mmss(modelData.left) + " ×"; tint: "#ff9f0a"; wash: tint; onClicked: Isle.removeTimer(modelData.id) }
				}
			}
			Row {
				anchors { right: parent.right; rightMargin: 18 }
				y: 62; spacing: 6
				Repeater { model: Isle.timers.length >= 2 ? [1, 5, 10] : [1, 5, 10, 25]; IslandButton { required property int modelData; width: 46; size: 24; label: "+" + modelData; onClicked: Isle.addTimer(modelData, "") } }
			}
		}
	}

	// ---- recent screenshots ----
	Component {
		id: stripC
		Item {
			implicitHeight: 96
			Head { symbol: "image"; text: "Recent screenshots"; tone: "#0a84ff" }
			IslandText { visible: Isle.shots.length === 0; x: 18; y: 44; text: "Screenshots you take show here"; dim: true }
			ListView {
				x: 16; y: 29; width: parent.width - 32; height: 58
				orientation: ListView.Horizontal; spacing: 8; clip: true
				model: Isle.shots
				delegate: ClippingRectangle {
					required property string modelData
					width: 96; height: 58; radius: 10; color: "#2c2c2e"
					Image { anchors.fill: parent; source: Paths.url(parent.modelData); fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(192, 116) }
					MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
						onClicked: e => { if (e.button === Qt.RightButton) Isle.shelve([parent.modelData]); else { Quickshell.execDetached(["wacos-open", parent.modelData]); Isle.close() } } }
				}
			}
		}
	}

	// ---- controls: volume and brightness ----
	Component {
		id: controlsC
		Item {
			id: ct
			implicitHeight: 96
			property bool wifi: false
			property bool bt: false
			function refresh() { rp.running = true }
			Component.onCompleted: refresh()
			Process {
				id: rp
				command: ["sh", "-c", "nmcli radio wifi 2>/dev/null; bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'"]
				stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); ct.wifi = l[0] === "enabled"; ct.bt = Number(l[l.length - 1]) > 0 } }
			}
			Timer { id: again; interval: 900; onTriggered: ct.refresh() }
			function flip(cmd) { Quickshell.execDetached(cmd); again.restart() }
			Row {
				x: 18; y: 4
				Repeater {
					model: [{ i: "wifi", t: "Wi-Fi", on: ct.wifi, c: "#0a84ff", run: () => ct.flip(["nmcli", "radio", "wifi", ct.wifi ? "off" : "on"]) },
						{ i: "bt", t: "Bluetooth", on: ct.bt, c: "#0a84ff", run: () => ct.flip(["bluetoothctl", "power", ct.bt ? "off" : "on"]) },
						{ i: "sun", t: "Night Light", on: Prefs.nightLight, c: "#ff9f0a", run: () => Prefs.nightLight = !Prefs.nightLight },
						{ i: "moon", t: "Focus", on: Shell.doNotDisturb, c: "#7d7aff", run: () => Shell.doNotDisturb = !Shell.doNotDisturb }]
					Column {
						required property var modelData
						width: (card.w - 36) / 4; spacing: 2
						Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 27; height: 27; radius: 13.5; color: modelData.on ? modelData.c : Qt.rgba(1, 1, 1, 0.18)
							Ico { anchors.centerIn: parent; name: modelData.i; size: 15; color: "#ffffff" }
							MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: modelData.run() } }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 10; dim: !modelData.on }
					}
				}
			}
			IslandSlider { x: 18; y: 48; width: parent.width - 36; height: 20; icon: "sun"; value: Math.max(0, Isle.brightness); opacity: Isle.brightness < 0 ? 0.4 : 1; enabled: Isle.brightness >= 0; onMoved: v => Isle.setBrightness(v) }
			IslandSlider { x: 18; y: 71; width: parent.width - 36; height: 20; icon: Isle.muted ? "mute" : "vol"; value: Isle.muted ? 0 : Isle.volume; onMoved: v => Isle.setVolume(v) }
		}
	}

	Component {
		id: siriC
		Item {
			implicitHeight: 96
			Rectangle {
				x: 22; anchors.verticalCenter: parent.verticalCenter; width: 50; height: 50; radius: 25
				gradient: Gradient {
					GradientStop { position: 0; color: "#64d2ff" }
					GradientStop { position: 0.55; color: "#7d5cff" }
					GradientStop { position: 1; color: "#ff5fa2" }
				}
				Ico { anchors.centerIn: parent; name: "sparkle"; size: 24; color: "#ffffff" }
			}
			IslandText { x: 86; y: 26; text: "Siri" }
			IslandText { x: 86; y: 48; width: parent.width - 100; text: "Ask or give a command"; dim: true }
			MouseArea { anchors.fill: parent; onClicked: { Isle.open = false; Isle.view = "siri" } }
		}
	}

	Component {
		id: searchC
		Item {
			implicitHeight: 96
			Head { symbol: "search"; text: "Search"; tone: "#0a84ff" }
			IslandField { x: 18; y: 38; width: parent.width - 36; height: 34; hint: "Apps, files, maths and units"
				onEdited: t => { if (t !== "") { Isle.query = t; Isle.view = "search" } } }
		}
	}

	// ---- translate and currency (asks the internet: only with internet features on) ----
	Component {
		id: translateC
		Item {
			id: tr
			implicitHeight: 110
			property string out: ""
			function go(t) {
				t = t.trim(); if (t === "") { out = ""; return }
				if (!Isle.net) { out = "Turn on internet features in Settings to use this."; return }
				const m = /^([\d.,]+)\s*([a-z]{3})\s+(?:to|in)\s+([a-z]{3})$/i.exec(t)
				const url = m ? "https://api.frankfurter.dev/v1/latest?amount=" + m[1].replace(",", "") + "&base=" + m[2].toUpperCase() + "&symbols=" + m[3].toUpperCase()
					: "https://api.mymemory.translated.net/get?q=" + encodeURIComponent(t) + "&langpair=" + encodeURIComponent(Isle.str("island-translate-from", "en") + "|" + Isle.str("island-translate-to", "es"))
				out = "…"
				const x = new XMLHttpRequest()
				x.onreadystatechange = () => {
					if (x.readyState !== XMLHttpRequest.DONE) return
					try {
						const j = JSON.parse(x.responseText)
						tr.out = m ? Object.values(j.rates)[0].toFixed(2) + " " + m[3].toUpperCase() : j.responseData.translatedText
					} catch (e) { tr.out = "Could not reach the service" }
				}
				x.open("GET", url); x.send()
			}
			Column {
				x: 14; y: 12; width: parent.width - 28; spacing: 8
				Row {
					spacing: 8
					IslandText { text: "Translate"; size: 12; bold: true; color: "#64d2ff"; anchors.verticalCenter: parent.verticalCenter }
					IslandButton { size: 22; label: Isle.str("island-translate-from", "en") + " → " + Isle.str("island-translate-to", "es")
						onClicked: { const a = Isle.str("island-translate-from", "en"), b = Isle.str("island-translate-to", "es"); Prefs.setOpt("island-translate-from", b); Prefs.setOpt("island-translate-to", a) } }
				}
				IslandField { width: parent.width; icon: "translate"; hint: "Words to translate, or 100 usd in eur"; onAccepted: t => tr.go(t) }
				IslandText { width: parent.width; text: tr.out; size: 14 }
			}
		}
	}

	Component {
		id: playedC
		Item {
			implicitHeight: 96
			Head { symbol: "music"; text: "Recently played"; tone: "#ff375f" }
			IslandText { visible: Isle.played.length === 0; x: 18; y: 44; text: "Nothing played yet"; dim: true }
			Column {
				x: 18; y: 29; width: parent.width - 36
				Repeater { model: Isle.played; IslandText { required property string modelData; width: parent.width; height: 19; text: modelData } }
			}
		}
	}

	Component {
		id: pictureC
		Item {
			id: pc
			implicitHeight: 96
			readonly property bool memory: card.cid === "memories"
			property string path: ""
			property string taken: ""
			SystemClock { id: pnow; precision: SystemClock.Hours }
			Process {
				running: true
				command: pc.memory ? ["sh", "-c", 'f=$(find "$HOME/Pictures" -maxdepth 2 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \\) -not -path "*/Screenshots/*" -size +50k 2>/dev/null | shuf -n 1); [ -n "$f" ] && { echo "$f"; date -r "$f" "+%-d %B %Y"; }'] : ["true"]
				stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); if (l.length < 2) return; pc.path = l[0]; pc.taken = l[1] } }
			}
			readonly property string source: memory ? (path === "" ? "" : Paths.url(path)) : String(Shell.wallpaper)
			Head { visible: shot.status !== Image.Ready; symbol: "image"; text: pc.memory ? "Memories" : "Wallpaper"; tone: pc.memory ? "#ff9f0a" : "#64d2ff" }
			IslandText { visible: shot.status !== Image.Ready; x: 18; y: 44; dim: true; text: pc.memory ? "No photos in your Pictures folder" : "No wallpaper picture" }
			ClippingRectangle {
				x: 12; y: 2; width: parent.width - 24; height: parent.height - 4; radius: 16; color: "transparent"
				visible: shot.status === Image.Ready
				Image { id: shot; anchors.fill: parent; source: pc.source; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 800 }
				Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 40
					gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#aa000000" } } }
				Ico { x: 10; y: parent.height - 21; name: "image"; size: 13; color: "#ffffff" }
				IslandText { x: 28; y: parent.height - 23; bold: true; text: pc.memory ? "Memory from " + pc.taken : Qt.formatDate(pnow.date, "dddd, d MMMM") }
				MouseArea { anchors.fill: parent; enabled: pc.source !== ""; onClicked: { Quickshell.execDetached(["wacos-open", decodeURIComponent(pc.source.replace("file://", ""))]); Isle.close() } }
			}
		}
	}

	Component {
		id: wordsC
		Item {
			id: wd
			implicitHeight: 96
			property int skip: 0
			SystemClock { id: dnow; precision: SystemClock.Hours }
			readonly property int today: Math.floor((dnow.date - new Date(dnow.date.getFullYear(), 0, 0)) / 86400000)
			readonly property var item: {
				const l = card.cid === "quote" ? Lines.quotes : card.cid === "word" ? Lines.words : Lines.tips
				return l[(today + skip) % l.length].split("|")
			}
			Head { symbol: card.cid === "quote" ? "quote" : card.cid === "word" ? "book" : "bulb"
				text: card.cid === "quote" ? "Daily quote" : card.cid === "word" ? "Word of the day" : "Tips"
				tone: card.cid === "quote" ? "#7d7aff" : card.cid === "word" ? "#64d2ff" : "#ffd60a" }
			IslandButton { visible: card.cid === "tips"; anchors { right: parent.right; rightMargin: 18 } y: 5; width: 58; size: 24; label: "Next"; onClicked: wd.skip++ }
			IslandText { visible: card.cid === "quote"; x: 18; y: 28; width: parent.width - 36; height: 42; wrapMode: Text.WordWrap; maximumLineCount: 2; bold: true; size: 14; text: wd.item[0] }
			IslandText { visible: card.cid === "quote"; x: 18; y: 73; dim: true; size: 12; text: wd.item[1] || "" }
			IslandText { visible: card.cid !== "quote"; x: 18; y: 29; width: parent.width - 36; bold: true; size: 14; text: wd.item[0] }
			IslandText { visible: card.cid !== "quote"; x: 18; y: 50; width: parent.width - 36; wrapMode: Text.WordWrap; maximumLineCount: card.cid === "tips" ? 2 : 1; text: wd.item[1] || "" }
			IslandText { visible: card.cid === "word"; x: 18; y: 69; dim: true; size: 12; text: wd.item[2] || "" }
		}
	}

	Component {
		id: aiC
		Item {
			implicitHeight: 96
			Head { symbol: "sparkle"; text: "AI Apps"; tone: "#7d7aff" }
			IslandText { anchors { right: parent.right; rightMargin: 18 } y: 7; size: 12; dim: true; text: "Tap to ask" }
			Row {
				x: 10; y: 29
				Repeater {
					model: [{ t: "Claude", u: "https://claude.ai", c: "#c96442" }, { t: "ChatGPT", u: "https://chatgpt.com", c: "#10a37f" }, { t: "Gemini", u: "https://gemini.google.com", c: "#4285f4" },
						{ t: "Copilot", u: "https://copilot.microsoft.com", c: "#2870c8" }, { t: "Perplexity", u: "https://www.perplexity.ai", c: "#20808d" }, { t: "Grok", u: "https://grok.com", c: "#3a3a3c" }]
					Item {
						required property var modelData
						width: (card.w - 20) / 6; height: 62
						Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; radius: 11; color: modelData.c; scale: am.pressed ? 0.93 : am.containsMouse ? 1.06 : 1
							Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
							IslandText { anchors.centerIn: parent; text: modelData.t.charAt(0); size: 18; bold: true } }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; y: 45; text: modelData.t; size: 10 }
						MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: { Quickshell.execDetached(["wacos-open", modelData.u]); Isle.close() } }
					}
				}
			}
		}
	}
}
