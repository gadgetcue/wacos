//@ pragma UseQApplication
//@ pragma AppId org.wacos.Reminders
import Quickshell
import QtQuick
import "lib/Dates.js" as Dates

// Reminders: smart lists and your own lists on the left, the reminders on the right. Due reminders are
// announced by wacos-clockd, also with this window closed.
ShellRoot {
	AppWindow {
		id: win
		title: "Reminders"
		implicitWidth: 760
		implicitHeight: 520
		minimumSize: Qt.size(560, 360)

		AppStore { id: db; name: "reminders" }
		readonly property var lists: db.extra.lists || [{ name: "Reminders", tint: "#3b8dff" }]
		property string view: "All" // Today, Scheduled, All, Flagged, Completed, or "list:<name>"
		property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
		Timer { interval: 60000; repeat: true; running: true; onTriggered: win.today = Qt.formatDate(new Date(), "yyyy-MM-dd") }
		property string query: ""
		property bool showDone: false
		function matches(r, v) {
			if (v === "Completed") return r.done
			if (r.done && !(showDone && v.startsWith("list:"))) return false
			if (v === "Today") return !!r.due && r.due <= today
			if (v === "Scheduled") return !!r.due
			if (v === "Flagged") return !!r.flag
			if (v.startsWith("list:")) return r.list === v.slice(5)
			return true
		}
		function count(v) { return db.items.filter(r => !r.done || v === "Completed").filter(r => matches(r, v)).length }
		function stampOf(r) { return (r.due || "9999") + " " + (r.time || "99") }
		readonly property var shown: {
			const q = query.trim().toLowerCase()
			const l = q !== "" ? db.items.filter(r => (r.text + " " + (r.notes || "")).toLowerCase().indexOf(q) >= 0) : db.items.filter(r => matches(r, view))
			return view === "Scheduled" || view === "Today" ? l.slice().sort((x, y) => stampOf(x) < stampOf(y) ? -1 : 1) : l
		}
		readonly property string heading: query.trim() !== "" ? "Search" : view.startsWith("list:") ? view.slice(5) : view
		function groupOf(r) { return !r.due ? "" : r.due < today ? "Past Due" : Dates.words(r.due, today) }
		function update(fn) { const l = db.items.slice(); fn(l); db.items = l }
		function change(id, patch) { update(l => { const i = l.findIndex(r => r.id === id); if (i >= 0) l[i] = Object.assign({}, l[i], patch) }) }
		function remove(id) { update(l => { const i = l.findIndex(r => r.id === id); if (i >= 0) l.splice(i, 1) }) }
		// Completing a repeating reminder leaves a finished copy and moves it to its next day.
		function tick(r) {
			if (r.done) { change(r.id, { done: false }); return }
			if (r.repeat && r.due) {
				update(l => {
					const i = l.findIndex(x => x.id === r.id); if (i < 0) return
					l.push(Object.assign({}, r, { id: Date.now(), done: true, repeat: 0 }))
					l[i] = Object.assign({}, r, { due: Dates.next(r.due, r.repeat, today > r.due ? today : r.due), anchor: r.anchor || r.due })
				})
			} else change(r.id, { done: true })
		}
		// "Call Sam tomorrow 5pm" sets the day and the time.
		function add(text) {
			if (text.trim() === "") return
			const p = Dates.parse(text, today)
			update(l => l.push({ id: Date.now(), text: p.text, done: false, flag: view === "Flagged", due: p.due || (view === "Today" || view === "Scheduled" ? today : ""), time: p.time,
				list: view.startsWith("list:") ? view.slice(5) : lists[0].name }))
		}
		function setLists(l) { const e = Object.assign({}, db.extra); e.lists = l; db.extra = e }
		function deleteList(name) {
			update(l => { for (let i = 0; i < l.length; i++) if (l[i].list === name) l[i] = Object.assign({}, l[i], { list: lists[0].name }) })
			setLists(lists.filter(l => l.name !== name)); view = "All"
		}
		function itemMenu(r, at) {
			const items = [["Edit…", () => sheet.edit(r)], [r.flag ? "Remove Flag" : "Flag", () => change(r.id, { flag: !r.flag })], null,
				["Due Today", () => change(r.id, { due: today })], ["Due Tomorrow", () => change(r.id, { due: Dates.addDays(today, 1) })],
				["Due This Weekend", () => change(r.id, { due: Dates.addDays(today, (6 - new Date().getDay() + 7) % 7) })]]
			if (r.due) items.push(["Remove Due Date", () => change(r.id, { due: "", time: "", repeat: 0 })])
			items.push(null, [r.indent ? "Outdent" : "Indent", () => change(r.id, { indent: r.indent ? 0 : 1 })])
			if (lists.length > 1) { items.push(null); for (const l of lists) if (l.name !== r.list) items.push(["Move to " + l.name, () => change(r.id, { list: l.name })]) }
			items.push(null, ["Delete", () => remove(r.id)])
			menu.popup(at.x, at.y, items)
		}
		Component.onCompleted: Quickshell.execDetached(["wacos-clockd", "--ensure"])
		function addList(name) {
			name = name.trim(); if (name === "" || lists.some(l => l.name === name)) return
			const tints = ["#28c840", "#ff9f0a", "#ff453a", "#b46bff", "#5ed1ff"]
			setLists(lists.concat([{ name: name, tint: tints[lists.length % tints.length] }]))
		}

		Rectangle {
			id: side
			anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
			width: 244; color: "transparent"
			SidePanel {}
			UiField { x: 18; y: 48; width: 210; icon: "search"; hint: "Search"; onEdited: t => win.query = t }
			Grid {
				id: smart
				x: 18; y: 88; columns: 2; spacing: 8
				Repeater {
					model: [["Today", "cal", "#3b8dff"], ["Scheduled", "cal", "#ff453a"], ["All", "list", "#8e919c"], ["Flagged", "flag", "#ff9f0a"], ["Completed", "check", "#8e919c"]]
					Rectangle {
						id: sm
						required property var modelData
						width: 101; height: 54; radius: 12
						color: win.view === modelData[0] ? Theme.fillStrong : Theme.fill
						Rectangle { x: 9; y: 8; width: 22; height: 22; radius: 11; color: sm.modelData[2]; Ico { anchors.centerIn: parent; name: sm.modelData[1]; size: 13; color: "#ffffff"; stroke: 2 } }
						Text { anchors { right: parent.right; rightMargin: 10 } y: 8; text: win.count(sm.modelData[0]); color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
						Text { x: 9; y: 34; text: sm.modelData[0]; color: Theme.text2; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea { anchors.fill: parent; onClicked: { win.query = ""; win.view = sm.modelData[0] } }
					}
				}
			}
			Text { id: mine; x: 24; anchors.top: smart.bottom; anchors.topMargin: 14; text: "My Lists"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
			Column {
				anchors { left: parent.left; right: parent.right; top: mine.bottom; margins: 8; leftMargin: 16 }
				spacing: 2
				Repeater {
					model: win.lists
					Rectangle {
						id: lr
						required property var modelData
						width: parent.width; height: 32; radius: 8
						color: win.view === "list:" + modelData.name ? Theme.fillStrong : (lma.containsMouse ? Theme.fill : "transparent")
						Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: lr.modelData.tint; Ico { anchors.centerIn: parent; name: "list"; size: 12; color: "#ffffff"; stroke: 2 } }
						Text { x: 38; anchors.verticalCenter: parent.verticalCenter; text: lr.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Medium } }
						Text { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: win.count("list:" + lr.modelData.name); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						MouseArea {
							id: lma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
							onClicked: m => {
								if (m.button === Qt.RightButton && lr.modelData.name !== win.lists[0].name) { const p = mapToItem(menu, m.x, m.y); menu.popup(p.x, p.y, [["Delete List (its reminders move to " + win.lists[0].name + ")", () => win.deleteList(lr.modelData.name)]]) }
								else win.view = "list:" + lr.modelData.name
							}
						}
					}
				}
			}
			Rectangle {
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16; rightMargin: 8 }
				height: 28; radius: 8; color: newList.activeFocus ? Theme.fill : "transparent"
				Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.text2; font { family: Theme.font; pixelSize: 15 } }
				TextInput {
					id: newList
					anchors { fill: parent; leftMargin: 26; rightMargin: 8 }
					verticalAlignment: TextInput.AlignVCenter
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					onAccepted: { win.addList(text); text = ""; focus = false }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Add List"; color: Theme.text2; font: parent.font }
				}
			}
		}

		Item {
			anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 16 }
			Text { text: win.heading; color: Theme.text; font { family: Theme.font; pixelSize: 26; weight: Font.Bold } }
			Text { anchors.right: parent.right; text: win.shown.length; color: Theme.text; font { family: Theme.font; pixelSize: 26; weight: Font.Light } }
			UiButton {
				visible: win.view.startsWith("list:") && win.query === ""
				anchors { right: parent.right; rightMargin: 44 } y: 3; height: 26; fontSize: 11
				text: win.showDone ? "Hide Completed" : "Show Completed"
				onClicked: win.showDone = !win.showDone
			}
			ListView {
				id: list
				anchors { fill: parent; topMargin: 48; bottomMargin: 46 }
				clip: true
				model: win.shown
				delegate: Item {
					id: rr
					required property var modelData
					required property int index
					readonly property var r: modelData
					readonly property string group: win.view === "Scheduled" && win.query === "" ? win.groupOf(r) : ""
					readonly property bool heads: group !== "" && (index === 0 || group !== win.groupOf(win.shown[index - 1]))
					readonly property string line: [r.due ? Dates.words(r.due, win.today) : "", r.time || "", r.repeat ? Dates.repeats[r.repeat] : "", r.notes ? r.notes.split("\n")[0] : ""].filter(t => t !== "").join("  ·  ")
					width: ListView.view.width; height: (line !== "" ? 44 : 38) + (heads ? 28 : 0)
					Text { visible: rr.heads; y: 6; text: rr.group; color: rr.group === "Past Due" ? "#ff453a" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
					Item {
						anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: rr.r.indent ? 30 : 0 }
						height: rr.line !== "" ? 44 : 38
						MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { if (m.button === Qt.RightButton) win.itemMenu(rr.r, mapToItem(menu, m.x, m.y)) } onDoubleClicked: sheet.edit(rr.r) }
						Rectangle {
							x: 2; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10
							color: "transparent"; border.width: 1.5; border.color: rr.r.done ? Theme.accent : Theme.text2
							Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Theme.accent; scale: rr.r.done ? 1 : 0.5; opacity: rr.r.done ? 1 : 0; Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } } Behavior on opacity { NumberAnimation { duration: Theme.normal } } }
							MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.tick(rr.r) }
						}
						Text {
							x: 34; y: rr.line !== "" ? 5 : 10; width: parent.width - 110; elide: Text.ElideRight
							text: (rr.r.priority ? "!".repeat(rr.r.priority) + " " : "") + rr.r.text
							color: Theme.text; opacity: rr.r.done ? 0.5 : 1; font { family: Theme.font; pixelSize: 14; strikeout: rr.r.done }
						}
						Text { visible: rr.line !== ""; x: 34; y: 25; width: parent.width - 110; elide: Text.ElideRight; text: rr.line; color: !rr.r.done && rr.r.due && rr.r.due < win.today ? "#ff453a" : Theme.text2; font { family: Theme.font; pixelSize: 11 } }
						Row {
							anchors { right: parent.right; verticalCenter: parent.verticalCenter }
							spacing: 4
							UiTool { icon: "flag"; opacity: rr.r.flag ? 1 : 0.5; on: !!rr.r.flag; onClicked: win.change(rr.r.id, { flag: !rr.r.flag }) }
							UiTool { icon: "dots"; onClicked: win.itemMenu(rr.r, mapToItem(menu, 0, height)) }
						}
						Rectangle { anchors { left: parent.left; leftMargin: 34; right: parent.right; bottom: parent.bottom } height: 1; color: win.sep }
					}
				}
			}
			Text { visible: win.shown.length === 0; anchors.centerIn: parent; text: "No Reminders"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			Rectangle {
				visible: win.view !== "Completed"
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
				height: 34; radius: 10; color: Theme.fill
				Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.accent; font { family: Theme.font; pixelSize: 17 } }
				TextInput {
					anchors { fill: parent; leftMargin: 32; rightMargin: 10 }
					verticalAlignment: TextInput.AlignVCenter; clip: true; focus: true
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					onAccepted: { win.add(text); text = "" }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Reminder, e.g. “Call Sam tomorrow 5pm”"; color: Theme.text2; font: parent.font }
				}
			}
		}

		UiSheet {
			id: sheet
			cardWidth: 400; cardHeight: 372
			property var draft: ({})
			function edit(r) { draft = Object.assign({}, r); title.text = r.text; notes.text = r.notes || ""; day.text = r.due || ""; at.text = r.time || ""; prio.current = r.priority || 0; every.current = r.repeat || 0; open = true; title.input.forceActiveFocus() }
			function done() {
				const d = /^\d{4}-\d\d-\d\d$/.test(day.text) ? day.text : ""
				const t = /^([01]?\d|2[0-3]):[0-5]\d$/.test(at.text) ? at.text.padStart(5, "0") : ""
				win.change(draft.id, { text: title.text.trim() || draft.text, notes: notes.text.trim(), due: d || (t ? win.today : ""), time: t, priority: prio.current, repeat: d || t ? every.current : 0 })
				close()
			}
			Column {
				x: 20; y: 18; width: parent.width - 40; spacing: 10
				Text { text: "Edit Reminder"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				UiField { id: title; width: parent.width; hint: "Title"; onAccepted: sheet.done() }
				UiField { id: notes; width: parent.width; hint: "Notes"; onAccepted: sheet.done() }
				Row {
					spacing: 8
					UiField { id: day; width: 176; icon: "cal"; hint: "2026-12-31"; onAccepted: sheet.done() }
					UiField { id: at; width: 176; icon: "alarm"; hint: "18:00"; onAccepted: sheet.done() }
				}
				Text { text: "Repeat"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
				UiSeg { id: every; model: ["Never", "Daily", "Weekly", "Monthly", "Yearly"]; fontSize: 11; pad: 13 }
				Text { text: "Priority"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
				UiSeg { id: prio; model: ["None", "Low", "Medium", "High"]; fontSize: 11; pad: 16 }
			}
			Row {
				anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
				UiButton { text: "Cancel"; onClicked: sheet.close() }
				UiButton { text: "Done"; kind: "accent"; onClicked: sheet.done() }
			}
		}
		UiMenu { id: menu }
	}
}
