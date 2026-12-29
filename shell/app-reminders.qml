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
					l[i] = Object.assign({}, r, { due: Dates.nextDue(r.due, r.anchor, r.repeat, today), anchor: r.anchor && r.anchor < r.due && Dates.next(r.anchor, r.repeat, Dates.addDays(r.due, -1)) === r.due ? r.anchor : r.due })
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
			width: 252; color: "transparent"
			SidePanel {}
			SideSearch { onEdited: t => win.query = t }
			Flickable {
				anchors { fill: parent; topMargin: 94; bottomMargin: 54 }
				contentHeight: sideList.height; clip: true; boundsBehavior: Flickable.StopAtBounds
				Column {
					id: sideList
					width: parent.width
					Repeater {
						model: [["Today", "cal", "#0a84ff"], ["Scheduled", "clock", "#ff453a"], ["All", "list", "#8e8e93"], ["Flagged", "flag", "#ff9f0a"], ["Completed", "check", "#8e8e93"]]
						SideRow {
							required property var modelData
							label: modelData[0]; icon: modelData[1]; tint: modelData[2]
							note: win.count(modelData[0]); selected: win.view === modelData[0]
							onClicked: { win.query = ""; win.view = modelData[0] }
						}
					}
					SideHead { text: "My Lists" }
					Repeater {
						model: win.lists
						SideRow {
							required property var modelData
							label: modelData.name; icon: "list"; tint: modelData.tint
							note: win.count("list:" + modelData.name); selected: win.view === "list:" + modelData.name
							onClicked: m => {
								if (m.button === Qt.RightButton && modelData.name !== win.lists[0].name) { const p = mapToItem(menu, m.x, m.y); const n = modelData.name; menu.popup(p.x, p.y, [["Delete List (its reminders move to " + win.lists[0].name + ")", () => win.deleteList(n)]]) }
								else win.view = "list:" + modelData.name
							}
						}
					}
				}
			}
			SideRow {
				id: addRow
				anchors.bottom: parent.bottom; anchors.bottomMargin: 8
				icon: "plus"
				TextInput {
					id: newList
					x: addRow.textX; width: parent.width - x - 20; height: parent.height
					verticalAlignment: TextInput.AlignVCenter; clip: true
					color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
					onAccepted: { win.addList(text); text = ""; focus = false }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Add List"; color: Theme.text2; font: parent.font }
				}
			}
		}

		Item {
			anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 16 }
			Text { text: win.heading; color: Theme.text; font { family: Theme.font; pixelSize: 26; weight: Font.ExtraBold } }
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
					Text { visible: rr.heads; y: 6; text: rr.group; color: rr.group === "Past Due" ? "#ff453a" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.ExtraBold } }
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
							color: Theme.text; opacity: rr.r.done ? 0.5 : 1; font { family: Theme.font; weight: Font.Medium; pixelSize: 14; strikeout: rr.r.done }
						}
						Text { visible: rr.line !== ""; x: 34; y: 25; width: parent.width - 110; elide: Text.ElideRight; text: rr.line; color: !rr.r.done && rr.r.due && rr.r.due < win.today ? "#ff453a" : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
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
			Text { visible: win.shown.length === 0; anchors.centerIn: parent; text: "No Reminders"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			Rectangle {
				visible: win.view !== "Completed"
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
				height: 34; radius: 10; color: Theme.fill
				Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 17 } }
				TextInput {
					anchors { fill: parent; leftMargin: 32; rightMargin: 10 }
					verticalAlignment: TextInput.AlignVCenter; clip: true; focus: true
					color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					onAccepted: { win.add(text); text = "" }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Reminder, e.g. “Call Sam tomorrow 5pm”"; color: Theme.text2; font: parent.font }
				}
			}
		}

		UiSheet {
			id: sheet
			cardWidth: 400; cardHeight: 390
			property var draft: ({})
			property string wrong: ""
			function edit(r) { draft = Object.assign({}, r); wrong = ""; title.text = r.text; notes.text = r.notes || ""; day.text = r.due || ""; at.text = r.time || ""; prio.current = r.priority || 0; every.current = r.repeat || 0; open = true; title.input.forceActiveFocus() }
			function done() {
				// What cannot be read is pointed out, not dropped: the reminder would lose its date without a word.
				const d = day.text.trim(), time = at.text.trim()
				if (d !== "" && !Dates.valid(d)) { wrong = "Write the date like 2026-12-31."; return }
				if (time !== "" && !/^([01]?\d|2[0-3]):[0-5]\d$/.test(time)) { wrong = "Write the time like 18:00."; return }
				const t = time === "" ? "" : time.padStart(5, "0")
				win.change(draft.id, { text: title.text.trim() || draft.text, notes: notes.text.trim(), due: d || (t ? win.today : ""), time: t, priority: prio.current, repeat: d || t ? every.current : 0 })
				close()
			}
			Column {
				x: 20; y: 18; width: parent.width - 40; spacing: 10
				Text { text: "Edit Reminder"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
				UiField { id: title; width: parent.width; hint: "Title"; onAccepted: sheet.done() }
				UiField { id: notes; width: parent.width; hint: "Notes"; onAccepted: sheet.done() }
				Row {
					spacing: 8
					UiField { id: day; width: 176; icon: "cal"; hint: "2026-12-31"; onAccepted: sheet.done() }
					UiField { id: at; width: 176; icon: "alarm"; hint: "18:00"; onAccepted: sheet.done() }
				}
				Text { text: "Repeat"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				UiSeg { id: every; model: ["Never", "Daily", "Weekly", "Monthly", "Yearly"]; fontSize: 11; pad: 13 }
				Text { text: "Priority"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				UiSeg { id: prio; model: ["None", "Low", "Medium", "High"]; fontSize: 11; pad: 16 }
				Text { width: parent.width; visible: sheet.wrong !== ""; text: sheet.wrong; color: "#ff453a"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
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
