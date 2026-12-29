import QtQuick
import Quickshell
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
		radius: 18
		color: card.tint !== "" ? Qt.alpha(card.tint, 0.30) : Qt.rgba(1, 1, 1, 0.08)
	}
	Loader {
		id: body
		anchors.fill: parent
		sourceComponent: {
			const own = ({ media: mediaC, activities: activitiesC, calendar: calendarC, weather: weatherC, reminders: remindersC, worldclock: clockC,
				screenshot: shotC, rings: ringsC, tools: toolsC, battery: batteryC, system: systemC, storage: storageC, calculator: calcC, network: networkC,
				month: monthC, sun: sunC, moonphase: moonC, note: noteC, yearprogress: yearC, countdown: countdownC, converter: convertC, recentfiles: recentC,
				liveactivity: liveC, multitimer: timersC, shotstrip: stripC, controls: controlsC, siri: siriC, search: searchC, translate: translateC, grab: moreC, prompter: moreC, sports: moreC, watchlist: moreC })[card.cid]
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
			implicitHeight: Math.max(64, col.implicitHeight + 24)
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
			Column {
				x: 16; anchors.verticalCenter: parent.verticalCenter; width: 92
				IslandText { text: Qt.formatDate(now.date, "dddd"); color: "#ff453a"; bold: true; size: 12; font.capitalization: Font.AllUppercase }
				IslandText { text: Qt.formatDate(now.date, "d"); size: 38; font.weight: Font.Light }
			}
			Column {
				anchors { left: parent.left; leftMargin: 116; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
				spacing: 5
				IslandText { visible: cal.events.length === 0; width: parent.width; text: Qt.formatDate(now.date, "MMMM yyyy"); bold: true }
				IslandText { visible: cal.events.length === 0; width: parent.width; dim: true; size: 12; wrapMode: Text.WordWrap; maximumLineCount: 2
					text: cal.ics === "" ? "No events today. Add a calendar file in Settings to see what is next." : "No more events" }
				Repeater {
					model: cal.events
					Row {
						required property var modelData
						spacing: 7
						Rectangle { width: 3; height: 16; radius: 1.5; color: "#ff453a" }
						IslandText { width: 250; size: 12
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
			Ico { id: wi; x: 18; anchors.verticalCenter: parent.verticalCenter; size: 40; name: wx ? Isle.weatherIcon(wx.code) : "cloud"; color: "#ffffff" }
			Column {
				anchors { left: wi.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
				IslandText { text: wx ? Math.round(wx.temp) + "°" : "--"; size: 30; font.weight: Font.Light }
				IslandText { text: wx ? Isle.weatherWord(wx.code) : (Isle.weatherState === "error" ? "No connection" : "Loading"); dim: true; size: 12 }
			}
			Column {
				anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
				spacing: 4
				IslandText { anchors.right: parent.right; text: wx ? wx.city : (Prefs.weatherCity || ""); bold: true }
				IslandText { anchors.right: parent.right; visible: !!wx; text: wx ? "H " + Math.round(wx.hi) + "°   L " + Math.round(wx.lo) + "°" : ""; dim: true; size: 12 }
			}
		}
	}

	// ---- reminders: the next few from the Reminders app, tick to finish ----
	Component {
		id: remindersC
		Item {
			id: rem
			implicitHeight: Math.max(96, rc.implicitHeight + 26)
			AppStore { id: db; name: "reminders" }
			readonly property var open: db.items.filter(r => !r.done).slice(0, 4)
			function setDone(id) { db.items = db.items.map(r => r.id === id ? Object.assign({}, r, { done: true }) : r); db.save() }
			Column {
				id: rc
				x: 16; y: 12; width: parent.width - 32; spacing: 7
				Title { text: "Reminders" }
				IslandText { visible: rem.open.length === 0; text: "All done"; dim: true }
				Repeater {
					model: rem.open
					Row {
						required property var modelData
						spacing: 9
						Rectangle { width: 16; height: 16; radius: 8; color: "transparent"; border { width: 1.5; color: Qt.rgba(1, 1, 1, 0.55) }
							MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: rem.setDone(modelData.id) } }
						IslandText { width: rc.width - 30; text: modelData.text }
					}
				}
				IslandField {
					width: parent.width; height: 28; hint: "New reminder"; icon: "plus"
					onAccepted: t => { if (t.trim() === "") return; db.items = db.items.concat([{ id: Date.now(), text: t.trim(), done: false, flag: false, due: "", list: "Reminders" }]); db.save(); text = "" }
				}
			}
		}
	}

	// ---- world clock ----
	Component {
		id: clockC
		Item {
			id: wc
			implicitHeight: 96
			readonly property var zones: Isle.str("island-clocks", "London=Europe/London,New York=America/New_York,Tokyo=Asia/Tokyo").split(",").map(s => s.split("=")).filter(z => z.length === 2).slice(0, 4)
			property var times: []
			SystemClock { id: tick; precision: SystemClock.Minutes; onDateChanged: zp.running = true }
			Process {
				id: zp
				running: true
				command: ["sh", "-c", 'for z in "$@"; do TZ="$z" date "+%H:%M|%a"; done', "sh"].concat(wc.zones.map(z => z[1]))
				stdout: StdioCollector { onStreamFinished: wc.times = text.trim().split("\n") }
			}
			Row {
				anchors.centerIn: parent
				spacing: (card.w - 40 - wc.zones.length * 84) / Math.max(1, wc.zones.length - 1)
				Repeater {
					model: wc.zones
					Column {
						required property var modelData
						required property int index
						width: 84; spacing: 2
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: (wc.times[index] || "--:--|").split("|")[0]; size: 24; font.weight: Font.Light }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; size: 12; bold: true }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: (wc.times[index] || "|").split("|")[1]; size: 11; dim: true }
					}
				}
			}
		}
	}

	// ---- screenshot and recording ----
	Component {
		id: shotC
		Item {
			implicitHeight: 96
			function run(args) { Isle.close(); Quickshell.execDetached(["sh", "-c", "sleep 0.5; exec \"$@\"", "sh"].concat(args)) }
			Row {
				anchors.centerIn: parent; spacing: 22
				Repeater {
					model: [{ i: "display", t: "Screen", c: ["wacos-screenshot"] }, { i: "win", t: "Window", c: ["wacos-screenshot", "window"] },
						{ i: "viewfinder", t: "Area", c: ["wacos-screenshot", "area"] }, { i: "record", t: Isle.recording ? "Stop" : "Record", c: ["wacos-screenshot", "record"] }]
					Column {
						required property var modelData
						spacing: 6
						IslandButton { anchors.horizontalCenter: parent.horizontalCenter; size: 44; icon: modelData.i; tint: modelData.i === "record" && Isle.recording ? "#ff453a" : "#ffffff"; onClicked: parent.parent.parent.run(modelData.c) }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 11; dim: true }
					}
				}
			}
		}
	}

	// ---- focus and habit rings ----
	Component {
		id: ringsC
		Item {
			implicitHeight: 96
			Row {
				anchors.centerIn: parent; spacing: 34
				Repeater {
					model: [{ k: "focus", t: "Focus", c: "#ff375f", goal: Isle.num("island-focus-goal", 120), unit: " min", by: 0 },
						{ k: "water", t: "Water", c: "#40c8e0", goal: Isle.num("island-water-goal", 8), unit: "", by: 1 },
						{ k: "stand", t: "Stand", c: "#30d158", goal: Isle.num("island-stand-goal", 12), unit: "", by: 1 }]
					Row {
						required property var modelData
						spacing: 9
						IslandRing { size: 46; line: 6; color: modelData.c; value: (Isle.day[modelData.k] || 0) / Math.max(1, modelData.goal)
							MouseArea { anchors.fill: parent; enabled: modelData.by > 0; onClicked: Isle.dayAdd(modelData.k, 1) } }
						Column {
							anchors.verticalCenter: parent.verticalCenter
							IslandText { text: modelData.t; size: 12; bold: true }
							IslandText { text: (Isle.day[modelData.k] || 0) + " / " + modelData.goal + modelData.unit; size: 11; dim: true }
						}
					}
				}
			}
		}
	}

	// ---- tools: quick switches ----
	Component {
		id: toolsC
		Item {
			implicitHeight: 96
			Row {
				anchors.centerIn: parent; spacing: 14
				Repeater {
					model: [{ i: "focus", t: "Focus", on: Shell.doNotDisturb, run: () => Shell.doNotDisturb = !Shell.doNotDisturb },
						{ i: "moon", t: "Dark", on: Prefs.dark, run: () => Prefs.dark = !Prefs.dark },
						{ i: "sun", t: "Night", on: Prefs.nightLight, run: () => Prefs.nightLight = !Prefs.nightLight },
						{ i: Isle.muted ? "mute" : "vol", t: "Mute", on: Isle.muted, run: () => { if (Isle.sink && Isle.sink.audio) Isle.sink.audio.muted = !Isle.muted } },
						{ i: Isle.micMuted ? "micoff" : "mic", t: "Mic", on: !Isle.micMuted, run: () => { if (Isle.source && Isle.source.audio) Isle.source.audio.muted = !Isle.micMuted } },
						{ i: "bulb", t: "Awake", on: Isle.keepAwake, run: () => Isle.keepAwake = !Isle.keepAwake },
						{ i: "lock", t: "Lock", on: false, run: () => { Isle.close(); Shell.locked = true } }]
					Column {
						required property var modelData
						spacing: 6
						IslandButton { anchors.horizontalCenter: parent.horizontalCenter; size: 40; icon: modelData.i; lit: modelData.on; onClicked: modelData.run() }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; size: 11; dim: true }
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
				if (Isle.battery) out.push({ name: "This computer", v: Isle.batteryLevel, charging: Isle.charging, icon: "display" })
				for (const d of UPower.devices.values) if (d !== Isle.battery && !d.isLaptopBattery && d.percentage > 0 && d.model !== "") out.push({ name: d.model, v: d.percentage, charging: false, icon: "bt" })
				return out.slice(0, 4)
			}
			IslandText { visible: bat.list.length === 0; anchors.centerIn: parent; text: "No battery. This computer is on mains power."; dim: true }
			Row {
				anchors.centerIn: parent; spacing: 26
				Repeater {
					model: bat.list
					Column {
						required property var modelData
						spacing: 5
						Item { width: 46; height: 46; anchors.horizontalCenter: parent.horizontalCenter
							IslandRing { size: 46; line: 5; value: modelData.v; color: modelData.v <= 0.2 && !modelData.charging ? "#ff453a" : "#30d158" }
							Ico { anchors.centerIn: parent; name: modelData.charging ? "bolt" : modelData.icon; size: 18; color: "#ffffff" } }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.v * 100) + "%"; size: 12; bold: true }
						IslandText { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 90); text: modelData.name; size: 11; dim: true }
					}
				}
			}
		}
	}

	// ---- system activity, and what is using the microphone, camera or screen ----
	Component {
		id: systemC
		Item {
			implicitHeight: 96 + (Isle.uses.length > 0 && Isle.on("island-privacy") ? 26 : 0)
			Row {
				x: 16; y: 14; spacing: 14
				Repeater {
					model: [{ t: "Processor", v: Shell.cpu / 100, s: Shell.cpu + "%", c: "#0a84ff" }, { t: "Memory", v: Shell.mem / 100, s: Shell.memUsedGb.toFixed(1) + " GB", c: "#30d158" },
						{ t: "Disk", v: Shell.disk / 100, s: Shell.disk + "%", c: "#ff9f0a" }].concat(Isle.on("island-gpu") && Shell.temp > 0 ? [{ t: "Heat", v: Shell.temp / 100, s: Shell.temp + "°", c: "#ff453a" }] : [])
					Column {
						required property var modelData
						width: (card.w - 32 - 14 * 3) / 4; spacing: 6
						Title { text: modelData.t }
						IslandText { text: modelData.s; size: 20; font.weight: Font.Light }
						Bar { width: parent.width; value: modelData.v; tone: modelData.c }
					}
				}
			}
			Row {
				x: 16; y: 92; spacing: 12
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
					st.total = d[0] + " used of " + d[1] + ", " + d[2] + " free"
					st.parts = l.slice(1).map(s => s.split(/\s+/)).map(p => ({ name: p[1], kb: Number(p[0]) })).filter(p => p.kb > 0)
				} }
			}
			Column {
				x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; spacing: 8
				Title { text: "Storage" }
				Bar { width: parent.width; height: 8; radius: 4; value: Shell.disk / 100; tone: "#0a84ff" }
				IslandText { text: st.total; size: 12 }
				IslandText { width: parent.width; size: 11; dim: true; text: st.parts.map(p => p.name + " " + Isle.human(p.kb * 1024)).join("   ") }
			}
		}
	}

	Component {
		id: networkC
		Item {
			id: nw
			implicitHeight: 96
			property string name: ""
			property string ip: ""
			Process {
				running: true
				command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | grep -v loopback | head -1; hostname -I 2>/dev/null"]
				stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); nw.name = (l[0] || "").split(":")[0]; nw.ip = (l[1] || "").trim().split(" ")[0] || "" } }
			}
			Ico { id: ni; x: 18; anchors.verticalCenter: parent.verticalCenter; name: nw.name === "" ? "wifioff" : "wifi"; size: 34; color: nw.name === "" ? Qt.rgba(1, 1, 1, 0.5) : "#0a84ff" }
			Column {
				anchors { left: ni.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
				spacing: 3
				IslandText { text: nw.name === "" ? "Not connected" : nw.name; bold: true; size: 14 }
				IslandText { text: nw.ip; dim: true; size: 12 }
			}
			Column {
				anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
				spacing: 3
				IslandText { anchors.right: parent.right; text: "↓ " + Shell.speed(Shell.netDown); size: 12 }
				IslandText { anchors.right: parent.right; text: "↑ " + Shell.speed(Shell.netUp); size: 12; dim: true }
			}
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
			Column {
				x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; spacing: 8
				IslandField {
					id: cf
					width: parent.width; icon: "calc"; hint: "12 * (3 + 4), sqrt(2), 5 km in mi"
					onEdited: t => cc.answer = Isle.calc(t)
					onAccepted: { if (cc.answer !== "") { Isle.copy(cc.answer); Isle.showToastLine("Copied " + cc.answer) } }
					Component.onCompleted: if (Isle.view === "calc") focusNow()
				}
				IslandText { width: parent.width; horizontalAlignment: Text.AlignRight; text: cc.answer === "" ? "0" : "= " + cc.answer; size: 24; font.weight: Font.Light; opacity: cc.answer === "" ? 0.4 : 1 }
			}
		}
	}

	Component {
		id: convertC
		Item {
			id: cv
			implicitHeight: 96
			readonly property var kinds: ["km mi", "m ft", "cm in", "kg lb", "g oz", "c f", "l gal", "mb gb"]
			property int kind: 0
			property bool flip: false
			readonly property var pair: { const p = kinds[kind].split(" "); return flip ? [p[1], p[0]] : p }
			Row {
				x: 14; y: 14; spacing: 6
				Repeater { model: cv.kinds; IslandButton { required property string modelData; required property int index; size: 24; label: modelData.replace(" ", "/"); lit: cv.kind === index; onClicked: cv.kind = index } }
			}
			Row {
				x: 14; y: 50; spacing: 10
				IslandField { id: vf; width: 130; hint: "Amount"; text: "1" }
				IslandButton { size: 32; label: cv.pair[0] + " → " + cv.pair[1]; onClicked: cv.flip = !cv.flip }
				IslandText { anchors.verticalCenter: parent.verticalCenter; size: 20; font.weight: Font.Light; text: { const r = Isle.calc((vf.text || "0") + " " + cv.pair[0] + " in " + cv.pair[1]); return r === "" ? "" : "= " + r } }
			}
		}
	}

	// ---- month ----
	Component {
		id: monthC
		Item {
			id: mo
			implicitHeight: 176
			SystemClock { id: mnow; precision: SystemClock.Hours }
			readonly property date first: new Date(mnow.date.getFullYear(), mnow.date.getMonth(), 1)
			readonly property int lead: first.getDay()
			readonly property int days: new Date(mnow.date.getFullYear(), mnow.date.getMonth() + 1, 0).getDate()
			IslandText { x: 16; y: 12; text: Qt.formatDate(mnow.date, "MMMM yyyy"); bold: true }
			Grid {
				x: 16; y: 36; columns: 7; columnSpacing: (card.w - 32 - 7 * 26) / 6; rowSpacing: 0
				Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; IslandText { required property string modelData; width: 26; height: 18; horizontalAlignment: Text.AlignHCenter; text: modelData; size: 10; dim: true; bold: true } }
				Repeater {
					model: mo.lead + mo.days
					Rectangle {
						required property int index
						readonly property int d: index - mo.lead + 1
						width: 26; height: 20; radius: 10
						color: d === mnow.date.getDate() ? "#ff453a" : "transparent"
						IslandText { anchors.centerIn: parent; visible: parent.d > 0; text: parent.d; size: 11 }
					}
				}
			}
		}
	}

	// ---- sunrise and sunset ----
	Component {
		id: sunC
		Item {
			implicitHeight: 96
			Component.onCompleted: Isle.wantWeather()
			readonly property var wx: Isle.weather
			IslandText { visible: !wx; anchors.centerIn: parent; dim: true; text: Isle.weatherState === "error" ? "No connection" : "Loading" }
			Row {
				visible: !!wx; anchors.centerIn: parent; spacing: 60
				Repeater {
					model: [{ i: "sun", t: "Sunrise", v: wx ? wx.sunrise : "" }, { i: "moon", t: "Sunset", v: wx ? wx.sunset : "" }]
					Row {
						required property var modelData
						spacing: 10
						Ico { name: modelData.i; size: 30; color: modelData.i === "sun" ? "#ffd60a" : "#ff9f0a"; anchors.verticalCenter: parent.verticalCenter }
						Column { IslandText { text: modelData.v; size: 22; font.weight: Font.Light } IslandText { text: modelData.t; size: 12; dim: true } }
					}
				}
			}
		}
	}

	// ---- moon phase, worked out from the date ----
	Component {
		id: moonC
		Item {
			id: mn
			implicitHeight: 96
			readonly property real age: (((Date.now() / 86400000 - 10957.76) % 29.530588) + 29.530588) % 29.530588    // days since new moon
			readonly property real lit: (1 - Math.cos(2 * Math.PI * age / 29.530588)) / 2
			readonly property string name: ["New Moon", "Waxing Crescent", "First Quarter", "Waxing Gibbous", "Full Moon", "Waning Gibbous", "Last Quarter", "Waning Crescent"][Math.floor((age / 29.530588) * 8 + 0.5) % 8]
			Rectangle {
				id: disc
				x: 22; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 28; color: "#2c2f3a"; clip: true
				Rectangle { anchors.fill: parent; radius: 28; color: "#e9e6d8"; opacity: mn.lit }
			}
			Column {
				anchors { left: disc.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
				spacing: 3
				IslandText { text: mn.name; bold: true; size: 15 }
				IslandText { text: Math.round(mn.lit * 100) + "% lit, day " + Math.floor(mn.age + 1) + " of 29"; dim: true; size: 12 }
			}
		}
	}

	// ---- quick note ----
	Component {
		id: noteC
		Item {
			implicitHeight: 120
			Title { x: 16; y: 12; text: "Quick Note" }
			IslandText { visible: ne.text === ""; x: 16; y: 34; text: "Type a note. It is kept for you."; dim: true }
			Flickable {
				x: 16; y: 32; width: parent.width - 32; height: parent.height - 44; clip: true
				contentHeight: ne.implicitHeight
				TextEdit {
					id: ne
					width: parent.width
					wrapMode: TextEdit.Wrap; selectByMouse: true
					color: "#ffffff"; selectionColor: Theme.accent
					font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					text: Isle.note
					onTextChanged: if (text !== Isle.note) Isle.note = text
					Component.onCompleted: if (Isle.tab === "note") forceActiveFocus()
				}
			}
		}
	}

	// ---- how far through the day, week, month and year ----
	Component {
		id: yearC
		Item {
			implicitHeight: 96
			SystemClock { id: ynow; precision: SystemClock.Minutes }
			readonly property var rows: {
				const d = ynow.date, y = d.getFullYear()
				const dayV = (d.getHours() * 60 + d.getMinutes()) / 1440
				const monthDays = new Date(y, d.getMonth() + 1, 0).getDate()
				const yearV = (d - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1))
				return [{ t: "Day", v: dayV }, { t: "Week", v: (d.getDay() + dayV) / 7 }, { t: "Month", v: (d.getDate() - 1 + dayV) / monthDays }, { t: "Year", v: yearV }]
			}
			Row {
				x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 14
				Repeater {
					model: parent.parent.rows
					Column {
						required property var modelData
						width: (card.w - 32 - 42) / 4; spacing: 6
						Title { text: modelData.t }
						IslandText { text: Math.floor(modelData.v * 100) + "%"; size: 20; font.weight: Font.Light }
						Bar { width: parent.width; value: modelData.v; tone: "#bf5af2" }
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
			readonly property string day: Isle.str("island-countdown-date", "")
			readonly property int days: day === "" ? 0 : Math.ceil((new Date(day + "T00:00:00") - new Date()) / 86400000)
			Column {
				visible: cd.day !== "" && !isNaN(cd.days); x: 18; anchors.verticalCenter: parent.verticalCenter
				IslandText { text: Math.abs(cd.days) + (Math.abs(cd.days) === 1 ? " day" : " days"); size: 30; font.weight: Font.Light }
				IslandText { text: (cd.days < 0 ? "since " : "until ") + Isle.str("island-countdown-title", "the day"); dim: true }
			}
			Column {
				visible: cd.day === "" || isNaN(cd.days); x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; spacing: 8
				Title { text: "Countdown" }
				Row {
					spacing: 8
					IslandField { id: ct; width: 170; hint: "What for" }
					IslandField { id: cdt; width: 130; hint: "2027-01-31" }
					IslandButton { size: 32; label: "Start"; onClicked: if (/^\d{4}-\d\d-\d\d$/.test(cdt.text)) { Prefs.setOpt("island-countdown-title", ct.text || "the day"); Prefs.setOpt("island-countdown-date", cdt.text) } }
				}
			}
			IslandButton { visible: cd.day !== ""; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } size: 28; icon: "x"; quiet: true; onClicked: Prefs.setOpt("island-countdown-date", "") }
		}
	}

	// ---- recent files ----
	Component {
		id: recentC
		Item {
			id: rf
			implicitHeight: 34 + Math.max(1, files.length) * 26 + 8
			property var files: []
			Process {
				running: true
				command: ["sh", "-c", 'cd "$HOME" && find Documents Downloads Desktop Pictures -maxdepth 2 -type f -not -name ".*" -printf "%T@ %p\\n" 2>/dev/null | sort -rn | head -4 | cut -d" " -f2-']
				stdout: StdioCollector { onStreamFinished: rf.files = text.trim() === "" ? [] : text.trim().split("\n") }
			}
			Title { x: 16; y: 12; text: "Recent files" }
			IslandText { visible: rf.files.length === 0; x: 16; y: 36; text: "Nothing yet"; dim: true }
			Column {
				x: 10; y: 32; width: parent.width - 20
				Repeater {
					model: rf.files
					Rectangle {
						required property string modelData
						width: parent.width; height: 26; radius: 8; color: ra.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
						Ico { x: 6; anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 14; color: "#ffffff" }
						IslandText { x: 28; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter; text: modelData.split("/").pop(); size: 12 }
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
			implicitHeight: 96
			readonly property bool running: Isle.activities.some(a => a.id === "manual")
			Column {
				x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; spacing: 8
				Title { text: "Live activity" }
				Row {
					spacing: 8
					IslandField { id: lt; width: 210; hint: "What are you doing?" }
					IslandField { id: lm; width: 70; hint: "min" }
					IslandButton { size: 32; label: parent.parent.parent.running ? "End" : "Start"
						onClicked: { if (parent.parent.parent.running) Isle.manualActivity("", 0); else if (lt.text.trim() !== "") Isle.manualActivity(lt.text.trim(), Number(lm.text) || 0) } }
				}
			}
		}
	}

	// ---- several timers, and a stopwatch with laps ----
	Component {
		id: timersC
		Item {
			implicitHeight: tc.implicitHeight + 26
			Column {
				id: tc
				x: 14; y: 12; width: parent.width - 28; spacing: 9
				Row {
					spacing: 6
					Title { text: "Timers"; anchors.verticalCenter: parent.verticalCenter; width: 60 }
					Repeater { model: [1, 5, 10, 15, 25, 45]; IslandButton { required property int modelData; size: 26; label: modelData + "m"; onClicked: Isle.addTimer(modelData, "") } }
				}
				Repeater {
					model: Isle.timers
					Row {
						required property var modelData
						spacing: 8
						IslandRing { size: 26; line: 3.5; color: "#ff9f0a"; value: 1 - modelData.left / modelData.total }
						IslandText { width: 70; anchors.verticalCenter: parent.verticalCenter; text: Isle.mmss(modelData.left); size: 18; font.weight: Font.Light }
						IslandText { width: tc.width - 190; anchors.verticalCenter: parent.verticalCenter; text: modelData.label; dim: true; size: 12 }
						IslandButton { size: 26; icon: modelData.running ? "pause" : "play"; onClicked: Isle.toggleTimer(modelData.id) }
						IslandButton { size: 26; icon: "x"; onClicked: Isle.removeTimer(modelData.id) }
					}
				}
				Row {
					spacing: 8
					Title { text: "Stopwatch"; anchors.verticalCenter: parent.verticalCenter; width: 78 }
					IslandText { width: 96; anchors.verticalCenter: parent.verticalCenter; text: Isle.mmss(Isle.stopwatch); size: 22; font.weight: Font.Light }
					IslandButton { size: 28; icon: Isle.stopwatchOn ? "pause" : "play"; onClicked: Isle.stopwatchToggle() }
					IslandButton { size: 28; icon: "laps"; visible: Isle.stopwatchOn; onClicked: Isle.lap() }
					IslandButton { size: 28; label: "Reset"; visible: !Isle.stopwatchOn && Isle.stopwatch > 0; onClicked: Isle.stopwatchReset() }
				}
				IslandText { visible: Isle.laps.length > 0; width: parent.width; size: 12; dim: true; wrapMode: Text.WordWrap; maximumLineCount: 2
					text: Isle.laps.map((l, i) => "Lap " + (Isle.laps.length - i) + "  " + Isle.mmss(l)).join("     ") }
			}
		}
	}

	// ---- recent screenshots ----
	Component {
		id: stripC
		Item {
			implicitHeight: 96
			IslandText { visible: Isle.shots.length === 0; anchors.centerIn: parent; text: "Screenshots you take show here"; dim: true }
			ListView {
				anchors { fill: parent; margins: 12 }
				orientation: ListView.Horizontal; spacing: 8; clip: true
				model: Isle.shots
				delegate: Rectangle {
					required property string modelData
					width: 116; height: 72; radius: 10; color: "#22242c"; clip: true
					Image { anchors.fill: parent; source: "file://" + parent.modelData; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(232, 144) }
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
			implicitHeight: 96
			Column {
				x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; spacing: 10
				IslandSlider { width: parent.width; icon: Isle.muted ? "mute" : "vol"; value: Isle.muted ? 0 : Isle.volume; onMoved: v => Isle.setVolume(v) }
				IslandSlider { width: parent.width; icon: "sun"; value: Math.max(0, Isle.brightness); opacity: Isle.brightness < 0 ? 0.4 : 1; enabled: Isle.brightness >= 0; onMoved: v => Isle.setBrightness(v) }
			}
		}
	}

	Component {
		id: siriC
		Item {
			implicitHeight: 96
			Row {
				anchors.centerIn: parent; spacing: 14
				IslandButton { size: 48; icon: "sparkle"; onClicked: { Isle.open = false; Isle.view = "siri" } }
				Column {
					anchors.verticalCenter: parent.verticalCenter; spacing: 3
					IslandText { text: "Ask Siri"; bold: true; size: 15 }
					IslandText { text: "Speak or type. Timers, settings, apps and questions."; dim: true; size: 12 }
				}
			}
			MouseArea { anchors.fill: parent; z: -1; onClicked: { Isle.open = false; Isle.view = "siri" } }
		}
	}

	Component {
		id: searchC
		Item {
			implicitHeight: 64
			IslandField { x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; icon: "search"; hint: "Search apps and files"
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
					Title { text: "Translate"; anchors.verticalCenter: parent.verticalCenter }
					IslandButton { size: 22; label: Isle.str("island-translate-from", "en") + " → " + Isle.str("island-translate-to", "es")
						onClicked: { const a = Isle.str("island-translate-from", "en"), b = Isle.str("island-translate-to", "es"); Prefs.setOpt("island-translate-from", b); Prefs.setOpt("island-translate-to", a) } }
				}
				IslandField { width: parent.width; icon: "translate"; hint: "Words to translate, or 100 usd in eur"; onAccepted: t => tr.go(t) }
				IslandText { width: parent.width; text: tr.out; size: 14 }
			}
		}
	}
}
