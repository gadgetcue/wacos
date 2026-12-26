//@ pragma UseQApplication
//@ pragma AppId org.wacos.Calendar
import Quickshell
import QtQuick

// Calendar: a month of days with your events; click a day to add one.
ShellRoot {
	AppWindow {
		id: win
		head: 30
		title: "Calendar"
		implicitWidth: 860
		implicitHeight: 600
		minimumSize: Qt.size(640, 460)

		AppStore { id: db; name: "calendar" }
		property date shown: new Date()
		property string picked: Qt.formatDate(new Date(), "yyyy-MM-dd")
		readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
		readonly property int first: new Date(shown.getFullYear(), shown.getMonth(), 1).getDay()
		readonly property int days: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
		function key(day) { return Qt.formatDate(new Date(shown.getFullYear(), shown.getMonth(), day), "yyyy-MM-dd") }
		function move(by) { shown = new Date(shown.getFullYear(), shown.getMonth() + by, 1) }
		function eventsOn(k) { return db.items.filter(e => e.day === k) }
		function add(text) { text = text.trim(); if (text === "") return; const l = db.items.slice(); l.push({ id: Date.now(), day: picked, text: text }); db.items = l }
		function remove(id) { db.items = db.items.filter(e => e.id !== id) }

		Item {
			id: head
			anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
			height: 40
			Text { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(win.shown, "MMMM yyyy"); color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.Bold } }
			Row {
				anchors { right: parent.right; verticalCenter: parent.verticalCenter }
				spacing: 6
				Repeater {
					model: ["‹", "Today", "›"]
					Rectangle {
						required property string modelData
						required property int index
						width: index === 1 ? 64 : 30; height: 28; radius: 14
						color: hm.containsMouse ? Theme.fillStrong : Theme.fill
						Text { anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font { family: Theme.font; pixelSize: parent.index === 1 ? 12 : 17; weight: Font.Medium } }
						MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { if (parent.index === 1) { win.shown = new Date(); win.picked = win.today } else win.move(parent.index === 0 ? -1 : 1) } }
					}
				}
			}
		}
		Row {
			id: names
			anchors { left: parent.left; right: side.left; top: head.bottom; leftMargin: 16; rightMargin: 12; topMargin: 6 }
			Repeater {
				model: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
				Text { required property string modelData; width: names.width / 7; text: modelData; horizontalAlignment: Text.AlignRight; rightPadding: 8; color: Theme.text2; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			}
		}
		Grid {
			id: grid
			anchors { left: names.left; right: names.right; top: names.bottom; bottom: parent.bottom; topMargin: 6; bottomMargin: 14 }
			columns: 7
			readonly property int rows: Math.ceil((win.first + win.days) / 7)
			Repeater {
				model: grid.rows * 7
				Rectangle {
					id: cell
					required property int index
					readonly property int day: index - win.first + 1
					readonly property bool real: day >= 1 && day <= win.days
					readonly property string k: real ? win.key(day) : ""
					width: grid.width / 7; height: grid.height / grid.rows
					color: real && k === win.picked ? Theme.fill : "transparent"
					border.width: 0.5; border.color: win.sep
					Rectangle { visible: cell.real && cell.k === win.today; anchors { right: parent.right; top: parent.top; margins: 5 } width: 24; height: 24; radius: 12; color: "#ff453a" }
					Text { visible: cell.real; anchors { right: parent.right; top: parent.top; margins: 5 } width: 24; height: 24; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: cell.day; color: cell.k === win.today ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Medium } }
					Column {
						anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 32; margins: 4 }
						spacing: 2
						Repeater {
							model: cell.real ? win.eventsOn(cell.k).slice(0, 3) : []
							Rectangle { required property var modelData; width: parent.width; height: 16; radius: 4; color: Qt.alpha(Theme.accent, 0.3); Text { anchors { fill: parent; leftMargin: 5; rightMargin: 3 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: parent.modelData.text; color: Theme.text; font { family: Theme.font; pixelSize: 10; weight: Font.Medium } } }
						}
					}
					MouseArea { anchors.fill: parent; enabled: cell.real; onClicked: { win.picked = cell.k; entry.forceActiveFocus() } }
				}
			}
		}
		Rectangle {
			id: side
			anchors { right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 14 }
			width: 220; radius: 14; color: win.card
			Text { x: 14; y: 12; text: Qt.formatDate(new Date(win.picked), "dddd, d MMMM"); color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
			ListView {
				anchors { fill: parent; topMargin: 42; bottomMargin: 50; leftMargin: 10; rightMargin: 10 }
				clip: true; spacing: 4
				model: win.eventsOn(win.picked)
				delegate: Rectangle {
					id: ev
					required property var modelData
					width: ListView.view.width; height: 32; radius: 8; color: Theme.fill
					Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 18; radius: 2; color: Theme.accent }
					Text { x: 18; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: ev.modelData.text; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
					Ico { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "x"; size: 12; color: Theme.text2; MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.remove(ev.modelData.id) } }
				}
			}
			Text { visible: win.eventsOn(win.picked).length === 0; anchors.centerIn: parent; text: "No Events"; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			Rectangle {
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
				height: 30; radius: 15; color: Theme.fill
				TextInput {
					id: entry
					anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
					verticalAlignment: TextInput.AlignVCenter; clip: true
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					onAccepted: { win.add(text); text = "" }
					Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "New Event"; color: Theme.text2; font: parent.font }
				}
			}
		}
	}
}
