//@ pragma UseQApplication
//@ pragma AppId org.wacos.Reminders
import Quickshell
import QtQuick

// Reminders: smart lists and your own lists on the left, the reminders on the right.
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
		readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
		function matches(r, v) {
			if (v === "Completed") return r.done
			if (r.done) return false
			if (v === "Today") return r.due === today
			if (v === "Scheduled") return !!r.due
			if (v === "Flagged") return !!r.flag
			if (v.startsWith("list:")) return r.list === v.slice(5)
			return true
		}
		function count(v) { return db.items.filter(r => matches(r, v)).length }
		readonly property var shown: db.items.filter(r => matches(r, view))
		readonly property string heading: view.startsWith("list:") ? view.slice(5) : view
		function update(fn) { const l = db.items.slice(); fn(l); db.items = l }
		function change(id, patch) { update(l => { const i = l.findIndex(r => r.id === id); if (i >= 0) l[i] = Object.assign({}, l[i], patch) }) }
		// "Call Sam tomorrow" and "Pay rent today" set the date.
		function add(text) {
			text = text.trim(); if (text === "") return
			let due = view === "Today" ? today : ""
			const m = text.match(/\s+(today|tomorrow)$/i)
			if (m) { const d = new Date(); if (m[1].toLowerCase() === "tomorrow") d.setDate(d.getDate() + 1); due = Qt.formatDate(d, "yyyy-MM-dd"); text = text.slice(0, m.index) }
			update(l => l.push({ id: Date.now(), text: text, done: false, flag: view === "Flagged", due: due, list: view.startsWith("list:") ? view.slice(5) : lists[0].name }))
		}
		function addList(name) {
			name = name.trim(); if (name === "" || lists.some(l => l.name === name)) return
			const tints = ["#28c840", "#ff9f0a", "#ff453a", "#b46bff", "#5ed1ff"]
			const e = Object.assign({}, db.extra); e.lists = lists.concat([{ name: name, tint: tints[lists.length % tints.length] }]); db.extra = e
		}

		Rectangle {
			id: side
			anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
			width: 230; color: win.side
			Grid {
				id: smart
				x: 10; y: 12; columns: 2; spacing: 8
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
						MouseArea { anchors.fill: parent; onClicked: win.view = sm.modelData[0] }
					}
				}
			}
			Text { id: mine; x: 14; anchors.top: smart.bottom; anchors.topMargin: 14; text: "My Lists"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
			Column {
				anchors { left: parent.left; right: parent.right; top: mine.bottom; margins: 8 }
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
						MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; onClicked: win.view = "list:" + lr.modelData.name }
					}
				}
			}
			Rectangle {
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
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
			Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: win.sep }
		}

		Item {
			anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 16 }
			Text { text: win.heading; color: Theme.text; font { family: Theme.font; pixelSize: 26; weight: Font.Bold } }
			Text { anchors.right: parent.right; text: win.shown.length; color: Theme.text; font { family: Theme.font; pixelSize: 26; weight: Font.Light } }
			ListView {
				anchors { fill: parent; topMargin: 48; bottomMargin: 46 }
				clip: true
				model: win.shown
				delegate: Item {
					id: rr
					required property var modelData
					width: ListView.view.width; height: 40
					Rectangle {
						x: 2; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10
						color: "transparent"; border.width: 1.5; border.color: rr.modelData.done ? Theme.accent : Theme.text2
						Rectangle { visible: rr.modelData.done; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Theme.accent }
						MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.change(rr.modelData.id, { done: !rr.modelData.done }) }
					}
					Text { x: 34; y: rr.modelData.due ? 3 : 11; width: parent.width - 110; elide: Text.ElideRight; text: rr.modelData.text; color: Theme.text; opacity: rr.modelData.done ? 0.5 : 1; font { family: Theme.font; pixelSize: 14; strikeout: rr.modelData.done } }
					Text { visible: !!rr.modelData.due; x: 34; y: 22; text: rr.modelData.due === win.today ? "Today" : rr.modelData.due; color: rr.modelData.due < win.today ? "#ff453a" : Theme.text2; font { family: Theme.font; pixelSize: 11 } }
					Row {
						anchors { right: parent.right; verticalCenter: parent.verticalCenter }
						spacing: 4
						Rectangle { width: 28; height: 28; radius: 14; color: fm.containsMouse ? Theme.fill : "transparent"; Ico { anchors.centerIn: parent; name: "flag"; size: 15; color: rr.modelData.flag ? "#ff9f0a" : Theme.text2 } MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: win.change(rr.modelData.id, { flag: !rr.modelData.flag }) } }
						Rectangle { width: 28; height: 28; radius: 14; color: dm.containsMouse ? Theme.fill : "transparent"; Ico { anchors.centerIn: parent; name: "trash"; size: 15; color: Theme.text2 } MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: win.update(l => { const i = l.findIndex(r => r.id === rr.modelData.id); if (i >= 0) l.splice(i, 1) }) } }
					}
					Rectangle { anchors { left: parent.left; leftMargin: 34; right: parent.right; bottom: parent.bottom } height: 1; color: win.sep }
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
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Reminder, e.g. “Call Sam tomorrow”"; color: Theme.text2; font: parent.font }
				}
			}
		}
	}
}
