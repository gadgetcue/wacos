//@ pragma UseQApplication
//@ pragma AppId org.wacos.Calendar
import Quickshell
import Quickshell.Io
import QtQuick
import "lib/Dates.js" as Dates

// Calendar: Day, Week, Month and Year views, events with time, place, notes, repeat and alert in coloured
// calendars, search, and .ics import and export. Alerts are announced by wacos-clockd.
ShellRoot {
	AppWindow {
		id: win
		title: "Calendar"
		implicitWidth: 980
		implicitHeight: 640
		minimumSize: Qt.size(760, 500)

		AppStore { id: db; name: "calendar" }
		readonly property var calendars: (db.extra || {}).calendars || [{ name: "Home", tint: "#3b8dff" }, { name: "Work", tint: "#b46bff" }]
		readonly property var hidden: (db.extra || {}).hidden || []
		property int view: (db.extra || {}).view === undefined ? 2 : db.extra.view   // Day, Week, Month, Year
		property string picked: Dates.key(new Date())
		property string today: Dates.key(new Date())
		property int minute: 0
		property string query: ""
		Timer { interval: 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { const n = new Date(); win.today = Dates.key(n); win.minute = n.getHours() * 60 + n.getMinutes() } }
		readonly property date shown: Dates.date(picked)
		function keep(k, v) { const e = Object.assign({}, db.extra || {}); e[k] = v; db.extra = e; db.save() }
		function setView(v) { view = v; keep("view", v) }
		function tintOf(e) { for (const c of calendars) if (c.name === e.cal) return c.tint; return calendars[0].tint }
		function visibleEvent(e) { return hidden.indexOf(e.cal || calendars[0].name) < 0 }
		function eventsOn(k, list) {
			return (list || db.items).filter(e => visibleEvent(e) && Dates.occurs(e, k)).sort((a, b) => (a.start || "") < (b.start || "") ? -1 : 1)
		}
		function move(by) {
			picked = view === 0 ? Dates.addDays(picked, by) : view === 1 ? Dates.addDays(picked, 7 * by) : Dates.addMonths(picked, view === 2 ? by : 12 * by)
		}
		function weekStart(k) { return Dates.addDays(k, -Dates.date(k).getDay()) }
		readonly property string heading: {
			if (view === 0) return Qt.formatDate(shown, "d MMMM yyyy")
			if (view === 3) return String(shown.getFullYear())
			return Qt.formatDate(view === 1 ? Dates.date(Dates.addDays(weekStart(picked), 6)) : shown, "MMMM yyyy")
		}
		function put(e) { const l = db.items.filter(x => x.id !== e.id); l.push(e); db.items = l }
		function remove(id) { db.items = db.items.filter(e => e.id !== id) }
		function create(day, start) {
			const end = start ? (Math.min(23, +start.slice(0, 2) + 1) + "").padStart(2, "0") + start.slice(2) : ""
			sheet.edit({ id: Date.now(), text: "", day: day, endDay: day, start: start || "", end: end, repeat: 0, alert: -1, cal: calendars[0].name }, true)
		}
		function eventMenu(e, day, at) {
			const items = [["Edit…", () => sheet.edit(e)], ["Duplicate", () => put(Object.assign({}, e, { id: Date.now() }))], null]
			if (e.repeat) items.push(["Delete This Day Only", () => put(Object.assign({}, e, { skip: (e.skip || []).concat([Dates.startOf(e, day)]) }))], ["Delete All Repeats", () => remove(e.id)])
			else items.push(["Delete", () => remove(e.id)])
			menu.popup(at.x, at.y, items)
		}
		readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/wacos"
		property string note: ""
		Timer { id: noteOff; interval: 3500; onTriggered: win.note = "" }
		function say(t) { note = t; noteOff.restart() }
		FileView {
			id: opener
			blockLoading: false; printErrors: false
			onLoadFailed: if (path.toString() !== "") win.say("Could not read that file")
			onLoaded: {
				const found = Dates.fromIcs(text())
				const l = db.items.slice()
				let n = Date.now(), added = 0
				for (const e of found) {
					if (l.some(x => x.day === e.day && x.text === e.text && (x.start || "") === (e.start || ""))) continue
					l.push(Object.assign({ id: n++, cal: win.calendars[0].name, alert: -1 }, e)); added++
				}
				db.items = l
				win.say("Imported " + added + (added === 1 ? " event" : " events"))
			}
		}
		FileView { id: writer; printErrors: false; onSaved: win.say("Exported to " + path.toString().split("/").pop()); onSaveFailed: win.say("Could not export") }
		Component.onCompleted: {
			Quickshell.execDetached(["wacos-clockd", "--ensure"])
			const open = Quickshell.env("WACOS_OPEN")
			if (open) opener.path = open
		}

		// ---- an event's coloured chip, used by the month and the all-day rows ----
		component Chip: Rectangle {
			id: chip
			property var event: ({})
			property string day: ""
			height: 17; radius: 6
			color: Qt.alpha(win.tintOf(event), 0.32)
			Text { anchors { fill: parent; leftMargin: 6; rightMargin: 3 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: (chip.event.start ? chip.event.start + " " : "") + (chip.event.text || ""); color: Theme.text; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
			MouseArea {
				anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
				onClicked: m => { win.picked = chip.day; if (m.button === Qt.RightButton) win.eventMenu(chip.event, chip.day, mapToItem(menu, m.x, m.y)); else sheet.edit(chip.event) }
			}
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				if (e.key === Qt.Key_Left) win.move(-1)
				else if (e.key === Qt.Key_Right) win.move(1)
				else if (e.key === Qt.Key_T) win.picked = win.today
				else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_4) win.setView(e.key - Qt.Key_1)
				else return
				e.accepted = true
			}
			Shortcut { sequences: [StandardKey.New]; onActivated: win.create(win.picked, "") }

			// ---- sidebar: a small month and the calendars ----
			Item {
				id: side
				width: 236; height: parent.height
				SidePanel {}
				SideSearch { id: search; onEdited: t => win.query = t }
				Column {
					x: 27; y: 96; width: 182; spacing: 6
					Text { text: Qt.formatDate(win.shown, "MMMM yyyy"); color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.ExtraBold } }
					Grid {
						columns: 7
						Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; Text { required property string modelData; width: 26; height: 18; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.text2; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } } }
						Repeater {
							model: 42
							Rectangle {
								id: mini
								required property int index
								readonly property string k: Dates.addDays(win.weekStart(win.picked.slice(0, 8) + "01"), index)
								width: 26; height: 22; radius: 11
								color: k === win.today ? "#ff453a" : k === win.picked ? Theme.fillStrong : "transparent"
								Text { anchors.centerIn: parent; text: +mini.k.slice(8); color: mini.k === win.today ? "#ffffff" : Theme.text; opacity: mini.k.slice(0, 7) === win.picked.slice(0, 7) ? 1 : 0.35; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
								MouseArea { anchors.fill: parent; onClicked: win.picked = mini.k }
							}
						}
					}
				}
				Flickable {
					anchors { fill: parent; topMargin: 96 + 6 * 22 + 46; bottomMargin: 56 }
					contentHeight: calList.height; clip: true; boundsBehavior: Flickable.StopAtBounds
					Column {
						id: calList
						width: parent.width
						SideHead { text: "Calendars"; topPadding: 6 }
						Repeater {
							model: win.calendars
							SideRow {
								required property var modelData
								label: modelData.name; ring: modelData.tint
								checked: win.hidden.indexOf(modelData.name) < 0
								onClicked: win.keep("hidden", checked ? win.hidden.concat([modelData.name]) : win.hidden.filter(n => n !== modelData.name))
							}
						}
						SideRow {
							id: addCal
							icon: "plus"
							TextInput {
								x: addCal.textX; width: parent.width - x - 18; height: parent.height; verticalAlignment: TextInput.AlignVCenter; clip: true
								color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
								onAccepted: {
									const name = text.trim()
									if (name === "" || win.calendars.some(c => c.name === name)) return
									const tints = ["#28c840", "#ff9f0a", "#ff453a", "#5ed1ff", "#ff5fa2"]
									win.keep("calendars", win.calendars.concat([{ name: name, tint: tints[win.calendars.length % tints.length] }])); text = ""; focus = false
								}
								Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Add Calendar"; color: Theme.text2; font: parent.font }
							}
						}
					}
				}
				Row {
					x: 18; anchors { bottom: parent.bottom; bottomMargin: 18 } spacing: 6
					UiButton { text: "Import…"; height: 28; fontSize: 11; onClicked: files.open(["ics"], p => { opener.path = ""; opener.path = p }) }
					UiButton { text: "Export…"; height: 28; fontSize: 11; enabled: db.items.length > 0; onClicked: files.save("Calendar.ics", "", ["ics"], p => { writer.path = p; writer.setText(Dates.toIcs(db.items)) }) }
				}
			}

			Item {
				id: main
				anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; topMargin: 14; bottomMargin: 14 }
				Text { height: 30; verticalAlignment: Text.AlignVCenter; width: Math.max(0, parent.width - tools.width - 12); elide: Text.ElideRight; text: win.query.trim() !== "" ? "Search" : win.heading; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.ExtraBold } }
				Row {
					id: tools
					anchors.right: parent.right; spacing: 6
					UiButton { round: true; icon: "plus"; onClicked: win.create(win.picked, "") }
					UiSeg { model: ["Day", "Week", "Month", "Year"]; current: win.view; segHeight: 26; pad: 11; onPicked: i => { win.setView(i); current = Qt.binding(() => win.view) } }
					UiButton { round: true; icon: "back"; onClicked: win.move(-1) }
					UiButton { text: "Today"; onClicked: win.picked = win.today }
					UiButton { round: true; icon: "fwd"; onClicked: win.move(1) }
				}

				Item {
					id: body
					anchors { fill: parent; topMargin: 42 }

					// ---- Month ----
					Item {
						anchors.fill: parent
						visible: win.view === 2 && win.query.trim() === ""
						readonly property string start: win.weekStart(win.picked.slice(0, 8) + "01")
						readonly property int rows: Math.ceil((Dates.date(win.picked.slice(0, 8) + "01").getDay() + new Date(win.shown.getFullYear(), win.shown.getMonth() + 1, 0).getDate()) / 7)
						id: month
						Row {
							Repeater {
								model: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
								Text { required property string modelData; width: month.width / 7; text: modelData; horizontalAlignment: Text.AlignRight; rightPadding: 8; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
							}
						}
						Grid {
							y: 20; columns: 7
							Repeater {
								model: month.rows * 7
								Rectangle {
									id: cell
									required property int index
									readonly property string k: Dates.addDays(month.start, index)
									readonly property bool real: k.slice(0, 7) === win.picked.slice(0, 7)
									readonly property var list: win.eventsOn(k, db.items)
									readonly property int fits: Math.max(1, Math.floor((height - 34) / 19))
									width: month.width / 7; height: (month.height - 20) / month.rows
									color: k === win.picked ? Theme.fill : "transparent"
									border { width: 0.5; color: win.sep }
									MouseArea { anchors.fill: parent; onClicked: win.picked = cell.k; onDoubleClicked: win.create(cell.k, "") }
									Rectangle { visible: cell.k === win.today; anchors { right: parent.right; top: parent.top; margins: 4 } width: 22; height: 22; radius: 11; color: "#ff453a" }
									Text { anchors { right: parent.right; top: parent.top; margins: 4 } width: 22; height: 22; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: +cell.k.slice(8); color: cell.k === win.today ? "#ffffff" : Theme.text; opacity: cell.real ? 1 : 0.35; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
									Column {
										x: 3; y: 29; width: parent.width - 6; spacing: 2
										Repeater {
											model: cell.list.slice(0, cell.list.length > cell.fits ? cell.fits - 1 : cell.fits)
											Chip { required property var modelData; width: parent.width; event: modelData; day: cell.k }
										}
										Text {
											visible: cell.list.length > cell.fits
											x: 6; text: "+" + (cell.list.length - cell.fits + 1) + " more"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 }
											MouseArea { anchors.fill: parent; onClicked: { win.picked = cell.k; win.setView(0) } }
										}
									}
								}
							}
						}
					}

					// ---- Day and Week ----
					Item {
						id: timed
						anchors.fill: parent
						visible: win.view < 2 && win.query.trim() === ""
						readonly property int count: win.view === 0 ? 1 : 7
						readonly property string start: win.view === 0 ? win.picked : win.weekStart(win.picked)
						readonly property real colWidth: (width - 46) / count
						readonly property int hour: 44
						function minutes(t) { return +t.slice(0, 2) * 60 + +t.slice(3, 5) }
						// Events that overlap in time share the column's width.
						function placed(day, list) {
							const l = win.eventsOn(day, list).filter(e => e.start).map(e => {
								const from = minutes(e.start), to = Math.max(from + 25, e.end ? minutes(e.end) : from + 60)
								return { e: e, from: from, to: to, lane: 0, of: 1 }
							})
							let group = [], end = -1
							const close = () => { const n = Math.max(...group.map(g => g.lane)) + 1; group.forEach(g => g.of = n); group = [] }
							for (const item of l) {
								if (group.length && item.from >= end) close()
								const busy = group.filter(g => g.to > item.from).map(g => g.lane)
								while (busy.indexOf(item.lane) >= 0) item.lane++
								group.push(item); end = Math.max(end, item.to)
							}
							if (group.length) close()
							return l
						}
						Row {
							x: 46
							Repeater {
								model: timed.count
								Column {
									id: hd
									required property int index
									readonly property string k: Dates.addDays(timed.start, index)
									width: timed.colWidth; spacing: 2
									Row {
										anchors.horizontalCenter: parent.horizontalCenter; spacing: 5
										Text { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(Dates.date(hd.k), "ddd"); color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
										Rectangle { width: 22; height: 22; radius: 11; color: hd.k === win.today ? "#ff453a" : "transparent"; Text { anchors.centerIn: parent; text: +hd.k.slice(8); color: hd.k === win.today ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } } }
									}
									Repeater {
										model: win.eventsOn(hd.k, db.items).filter(e => !e.start).slice(0, 3)
										Chip { required property var modelData; x: 2; width: hd.width - 4; event: modelData; day: hd.k }
									}
								}
							}
						}
						Flickable {
							id: hours
							anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: 82 }
							clip: true; contentHeight: 24 * timed.hour; boundsBehavior: Flickable.StopAtBounds
							Component.onCompleted: contentY = 7 * timed.hour - 8
							Repeater {
								model: 24
								Item {
									required property int index
									y: index * timed.hour; width: hours.width; height: timed.hour
									Rectangle { x: 46; width: parent.width - 46; height: 1; color: win.sep }
									Text { visible: parent.index > 0; width: 40; y: -7; horizontalAlignment: Text.AlignRight; text: String(parent.index).padStart(2, "0") + ":00"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 } }
								}
							}
							Repeater {
								model: timed.count
								Item {
									id: col
									required property int index
									readonly property string k: Dates.addDays(timed.start, index)
									x: 46 + index * timed.colWidth; width: timed.colWidth; height: hours.contentHeight
									Rectangle { width: 1; height: parent.height; color: win.sep }
									MouseArea { anchors.fill: parent; onClicked: win.picked = col.k; onDoubleClicked: m => win.create(col.k, String(Math.floor(m.y / timed.hour)).padStart(2, "0") + ":00") }
									Repeater {
										model: timed.placed(col.k, db.items)
										Rectangle {
											id: block
											required property var modelData
											x: 2 + modelData.lane * (col.width - 4) / modelData.of; width: (col.width - 4) / modelData.of - 2
											y: modelData.from / 60 * timed.hour; height: (modelData.to - modelData.from) / 60 * timed.hour - 2
											radius: 8; color: Qt.alpha(win.tintOf(modelData.e), 0.34); clip: true
											Rectangle { x: 3; y: 3; width: 3; height: parent.height - 6; radius: 1.5; color: win.tintOf(block.modelData.e) }
											Column {
												x: 10; y: 3; width: parent.width - 14
												Text { width: parent.width; elide: Text.ElideRight; text: block.modelData.e.text; color: Theme.text; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
												Text { visible: block.height > 30; width: parent.width; elide: Text.ElideRight; text: block.modelData.e.start + (block.modelData.e.loc ? " · " + block.modelData.e.loc : ""); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 } }
											}
											MouseArea {
												anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
												onClicked: m => { if (m.button === Qt.RightButton) win.eventMenu(block.modelData.e, col.k, mapToItem(menu, m.x, m.y)); else sheet.edit(block.modelData.e) }
											}
										}
									}
									Rectangle { visible: col.k === win.today; y: win.minute / 60 * timed.hour; width: parent.width; height: 2; color: "#ff453a"; Rectangle { x: -3; y: -3; width: 8; height: 8; radius: 4; color: "#ff453a" } }
								}
							}
						}
					}

					// ---- Year ----
					Grid {
						id: year
						anchors.fill: parent
						visible: win.view === 3 && win.query.trim() === ""
						columns: 4
						Repeater {
							model: 12
							Item {
								id: mo
								required property int index
								readonly property string first: win.picked.slice(0, 4) + "-" + String(index + 1).padStart(2, "0") + "-01"
								width: year.width / 4; height: year.height / 3
								readonly property real day: Math.min((width - 12) / 7, (height - 24) / 6)
								Text { x: 6; text: Qt.formatDate(Dates.date(mo.first), "MMMM"); color: "#ff453a"; font { family: Theme.font; pixelSize: 12; weight: Font.ExtraBold } }
								Repeater {
									model: 42
									Rectangle {
										id: yd
										required property int index
										readonly property string k: Dates.addDays(win.weekStart(mo.first), index)
										readonly property bool real: k.slice(0, 7) === mo.first.slice(0, 7)
										visible: real
										x: 6 + (index % 7) * mo.day; y: 22 + Math.floor(index / 7) * mo.day; width: mo.day; height: mo.day; radius: width / 2
										color: k === win.today ? "#ff453a" : real && win.eventsOn(k, db.items).length > 0 ? Theme.fillStrong : "transparent"
										Text { anchors.centerIn: parent; text: +yd.k.slice(8); color: yd.k === win.today ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: Math.max(8, Math.round(mo.day * 0.45)) } }
										MouseArea { anchors.fill: parent; onClicked: { win.picked = yd.k; win.setView(0) } }
									}
								}
							}
						}
					}

					// ---- Search results ----
					ListView {
						anchors.fill: parent
						visible: win.query.trim() !== ""
						clip: true; spacing: 4
						model: {
							const q = win.query.trim().toLowerCase()
							return q === "" ? [] : db.items.filter(e => (e.text + " " + (e.loc || "") + " " + (e.notes || "")).toLowerCase().indexOf(q) >= 0).sort((a, b) => a.day < b.day ? -1 : 1)
						}
						delegate: Rectangle {
							id: sr
							required property var modelData
							width: ListView.view.width; height: 46; radius: 16; color: sm.containsMouse ? Theme.fill : win.card
							Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: win.tintOf(sr.modelData) }
							Text { x: 32; y: 6; width: parent.width - 44; elide: Text.ElideRight; text: sr.modelData.text; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
							Text { x: 32; y: 25; text: Qt.formatDate(Dates.date(sr.modelData.day), "ddd d MMM yyyy") + (sr.modelData.start ? "  " + sr.modelData.start : "  all-day"); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
							MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.picked = sr.modelData.day; sheet.edit(sr.modelData) } }
						}
					}
				}
				Rectangle {
					anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
					width: toast.implicitWidth + 28; height: 30; radius: 15; color: Theme.dark ? "#3a3a3c" : "#ffffff"
					opacity: win.note !== "" ? 1 : 0; visible: opacity > 0
					Behavior on opacity { NumberAnimation { duration: Theme.normal } }
					Text { id: toast; anchors.centerIn: parent; text: win.note; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
			}

			UiSheet {
				id: sheet
				cardWidth: 420; cardHeight: 470
				property var draft: ({})
				property bool fresh: false
				property string wrong: ""
				readonly property var alerts: [-1, 0, 5, 15, 60, 1440]
				function edit(e, isNew) {
					draft = Object.assign({}, e); fresh = !!isNew; wrong = ""
					title.text = e.text; place.text = e.loc || ""; notes.text = e.notes || ""
					from.text = e.day; to.text = e.endDay || e.day; at.text = e.start || ""; till.text = e.end || ""
					allDay.on = !e.start
					every.current = e.repeat || 0; warn.current = Math.max(0, alerts.indexOf(e.alert === undefined ? -1 : e.alert))
					cals.current = Math.max(0, win.calendars.findIndex(c => c.name === e.cal))
					open = true; title.input.forceActiveFocus()
				}
				function done() {
					const time = /^([01]?\d|2[0-3]):[0-5]\d$/
					if (!Dates.valid(from.text) || !Dates.valid(to.text) || to.text < from.text) { wrong = "Write dates like 2026-12-31, the end not before the start."; return }
					if (!allDay.on && (!time.test(at.text) || !time.test(till.text))) { wrong = "Write times like 18:00."; return }
					if (!allDay.on && from.text === to.text && till.text.padStart(5, "0") < at.text.padStart(5, "0")) { wrong = "The end time is before the start."; return }
					win.put(Object.assign({}, draft, {
						text: title.text.trim() || "New Event", loc: place.text.trim(), notes: notes.text.trim(), day: from.text, endDay: to.text,
						start: allDay.on ? "" : at.text.padStart(5, "0"), end: allDay.on ? "" : till.text.padStart(5, "0"),
						repeat: every.current, alert: alerts[warn.current], cal: win.calendars[cals.current].name }))
					win.picked = from.text
					close(); root.forceActiveFocus()
				}
				Column {
					x: 20; y: 16; width: parent.width - 40; spacing: 9
					Text { text: sheet.fresh ? "New Event" : "Edit Event"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
					UiField { id: title; width: parent.width; hint: "Title"; onAccepted: sheet.done() }
					UiField { id: place; width: parent.width; icon: "location"; hint: "Location"; onAccepted: sheet.done() }
					Row {
						spacing: 8
						Text { text: "All-day"; color: Theme.text; height: 26; verticalAlignment: Text.AlignVCenter; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						UiSwitch { id: allDay; anchors.verticalCenter: parent.verticalCenter; onToggled: v => { if (!v && at.text === "") { at.text = "09:00"; till.text = "10:00" } } }
					}
					Row {
						spacing: 8
						UiField { id: from; width: 186; icon: "cal"; hint: "Starts" }
						UiField { id: at; width: 186; visible: !allDay.on; icon: "alarm"; hint: "09:00" }
					}
					Row {
						spacing: 8
						UiField { id: to; width: 186; icon: "cal"; hint: "Ends" }
						UiField { id: till; width: 186; visible: !allDay.on; icon: "alarm"; hint: "10:00" }
					}
					UiSeg { id: every; model: ["Never", "Daily", "Weekly", "Monthly", "Yearly"]; fontSize: 11; pad: 13 }
					Text { text: "Alert"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
					UiSeg { id: warn; model: ["None", "At start", "5 min", "15 min", "1 hour", "1 day"]; fontSize: 11; pad: 10 }
					UiSeg { id: cals; model: win.calendars.map(c => c.name); fontSize: 11; pad: 12 }
					UiField { id: notes; width: parent.width; hint: "Notes"; onAccepted: sheet.done() }
					Text { width: parent.width; visible: sheet.wrong !== ""; wrapMode: Text.WordWrap; text: sheet.wrong; color: "#ff453a"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				}
				UiButton {
					visible: !sheet.fresh
					anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
					text: "Delete"; kind: "tint"; tint: "#ff453a"
					onClicked: { win.remove(sheet.draft.id); sheet.close() }
				}
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: sheet.close() }
					UiButton { text: "Done"; kind: "accent"; onClicked: sheet.done() }
				}
			}
			UiFilePanel { id: files }
			UiMenu { id: menu }
		}
	}
}
