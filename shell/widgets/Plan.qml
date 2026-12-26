import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Calendar, Up Next, Reminders, Notes, Stickies and Journal. They read and write the built-in apps' own files,
// so a widget and its app always agree. Layouts follow MacDock (DesktopWidgetsDraw.cs, DeskExpand.cs).
Family {
	id: fam
	readonly property date now: WidgetData.now
	tiles: ({ calendar: cal, agenda: agenda, reminders: rem, notes: notes, stickies: sticky, journal: journal })
	views: ({ calendar: calView, agenda: agendaView, reminders: remView, notes: notesView, stickies: stickyView, journal: journalView })

	// ---------- shared pieces ----------
	component MonthGrid: Item {
		id: mg
		property date month: new Date(fam.now.getFullYear(), fam.now.getMonth(), 1)
		property string selected: ""
		property bool pickable: false
		property real px: 11
		signal picked(string key)
		readonly property real cw: width / 7
		readonly property real rh: height / 7
		readonly property int lead: new Date(month.getFullYear(), month.getMonth(), 1).getDay()
		readonly property int count: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
		Repeater {
			model: 7
			T { required property int index; x: index * mg.cw; width: mg.cw; height: mg.rh; px: mg.px * 0.86; bold: true; align: 1; color: WidgetStore.dim; text: "SMTWTFS"[index] }
		}
		Repeater {
			model: mg.count
			Item {
				id: cell
				required property int index
				readonly property string key: W.dayKey(new Date(mg.month.getFullYear(), mg.month.getMonth(), index + 1))
				readonly property bool today: key === WidgetData.todayKey
				x: ((mg.lead + index) % 7) * mg.cw; y: (1 + Math.floor((mg.lead + index) / 7)) * mg.rh; width: mg.cw; height: mg.rh
				Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 2; height: width; radius: width / 2
					color: cell.today ? W.red : cell.key === mg.selected ? Qt.rgba(1, 1, 1, 0.2) : dayArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent" }
				T { anchors.fill: parent; align: 1; px: mg.px; bold: cell.today; text: cell.index + 1; color: (mg.lead + cell.index) % 7 === 0 && !cell.today ? WidgetStore.dim : WidgetStore.ink }
				Rectangle { visible: !cell.today && WidgetData.eventsOn(cell.key).length > 0; width: 3; height: 3; radius: 1.5; color: W.red; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 3 }
				MouseArea { id: dayArea; anchors.fill: parent; enabled: mg.pickable; visible: mg.pickable; hoverEnabled: true; onClicked: mg.picked(cell.key) }
			}
		}
	}
	// One event: a coloured bar, what it is, and when.
	component EventRow: Item {
		id: er
		property var ev: ({})
		property bool day: true
		property real px: 12
		height: 30
		Rectangle { x: 0; y: 4; width: 3; height: parent.height - 8; radius: 1.5; color: er.ev.tint || WidgetData.eventTints[Math.abs(Number(er.ev.id) || 0) % 6] }
		T { x: 10; y: 0; width: parent.width - 10; height: parent.height / 2 + 1; px: er.px; bold: true; text: er.ev.text || "" }
		T { x: 10; y: parent.height / 2 - 1; width: parent.width - 10; height: parent.height / 2; px: er.px - 1.5; color: WidgetStore.dim
			text: (er.day ? WidgetData.dayWord(er.ev.day || "") : "") + (er.ev.time ? (er.day ? ", " : "") + er.ev.time : er.day ? "" : "All day") }
	}
	// A small round "x" that takes a row away.
	component Cross: Item {
		signal clicked()
		width: 24; height: 24
		Hit { anchors.fill: parent; radius: 12; onClicked: parent.clicked() }
		Ico { anchors.centerIn: parent; name: "x"; size: 12; color: WidgetStore.dim }
	}
	// The round tick of a reminder.
	component Tick: Item {
		id: tk
		property bool on: false
		property color tint: W.orange
		signal clicked()
		width: 20; height: 20
		Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: "transparent"; border.width: 1.5; border.color: tk.on ? tk.tint : WidgetStore.dim
			Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 4.5; color: tk.tint; scale: tk.on ? 1 : 0; Behavior on scale { enabled: Theme.motion; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } } }
		MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: tk.clicked() }
	}

	// ---------- Calendar ----------
	Component {
		id: cal
		Item {
			id: d
			readonly property var todays: WidgetData.coming.slice(0, fam.sz === 2 ? 4 : 2)
			// the date, top left
			T { visible: fam.sz !== 2; x: 16; y: 14; width: 132; height: 16; px: 12; bold: true; color: W.red; text: W.days[fam.now.getDay()].toUpperCase() }
			T { visible: fam.sz !== 2; x: 14; y: 28; width: 132; height: 50; px: 42; text: fam.now.getDate() }
			Column {
				visible: fam.sz !== 2
				x: 16; y: 84; width: 132; spacing: 2
				Repeater { model: d.todays; EventRow { required property var modelData; width: 132; ev: modelData; px: 11.5 } }
				Para { visible: d.todays.length === 0; width: 132; height: 34; px: 11.5; color: WidgetStore.dim; text: "No events in the next two weeks" }
			}
			MonthGrid { visible: fam.sz === 1; x: 172; y: 12; width: 158; height: 140 }
			// large: the month, then what is coming
			T { visible: fam.sz === 2; x: 18; y: 14; width: 200; height: 20; px: 14; bold: true; color: W.red; text: W.months[fam.now.getMonth()].toUpperCase() }
			MonthGrid { visible: fam.sz === 2; x: 14; y: 38; width: d.width - 28; height: 168; px: 12.5 }
			Rectangle { visible: fam.sz === 2; x: 16; y: 214; width: d.width - 32; height: 1; color: WidgetStore.hair }
			Column {
				visible: fam.sz === 2
				x: 18; y: 222; width: d.width - 36; spacing: 0
				Repeater { model: d.todays.slice(0, 4); EventRow { required property var modelData; width: d.width - 36; height: 29; ev: modelData } }
				Para { visible: d.todays.length === 0; width: d.width - 36; height: 40; px: 12.5; color: WidgetStore.dim; text: "No events in the next two weeks" }
			}
		}
	}
	Component {
		id: calView
		Item {
			id: v
			property date month: new Date(fam.now.getFullYear(), fam.now.getMonth(), 1)
			property string day: WidgetData.todayKey
			readonly property var list: WidgetData.eventsOn(day)
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: W.months[v.month.getMonth()] + " " + v.month.getFullYear() }
			Pill { x: v.width - 150; y: 20; width: 30; height: 30; icon: "back"; onClicked: v.month = new Date(v.month.getFullYear(), v.month.getMonth() - 1, 1) }
			Pill { x: v.width - 114; y: 20; width: 54; height: 30; px: 12; text: "Today"; onClicked: { v.month = new Date(fam.now.getFullYear(), fam.now.getMonth(), 1); v.day = WidgetData.todayKey } }
			Pill { x: v.width - 54; y: 20; width: 30; height: 30; icon: "fwd"; onClicked: v.month = new Date(v.month.getFullYear(), v.month.getMonth() + 1, 1) }
			MonthGrid { x: 20; y: 62; width: v.width - 40; height: 252; px: 15; month: v.month; selected: v.day; pickable: true; onPicked: k => v.day = k }
			Rectangle { x: 24; y: 324; width: v.width - 48; height: 1; color: WidgetStore.hair }
			T { x: 24; y: 334; width: v.width - 48; height: 20; px: 13; bold: true; color: WidgetStore.dim; text: Qt.formatDate(new Date(v.day), "dddd, d MMMM") }
			ListView {
				x: 24; y: 360; width: v.width - 48; height: v.height - 360 - 62; clip: true; spacing: 2
				model: v.list
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 34
					EventRow { width: parent.width - 30; height: 34; ev: modelData; day: false; px: 13 }
					Cross { x: parent.width - 24; y: 5; onClicked: WidgetData.removeEvent(modelData.id) }
				}
			}
			Empty { visible: v.list.length === 0; y: 372; text: "Nothing on this day" }
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: "New event on " + Qt.formatDate(new Date(v.day), "d MMM"); onAccepted: t => WidgetData.addEvent(v.day, t) }
		}
	}

	// ---------- Up Next ----------
	Component {
		id: agenda
		Item {
			id: d
			readonly property var list: WidgetData.coming.slice(0, fam.sz === 2 ? 9 : 3)
			Head { text: "Up Next"; color: W.red }
			T { x: d.width - 116; y: 12; width: 100; height: 18; px: 12; align: 2; color: WidgetStore.dim; text: Qt.formatDate(fam.now, fam.sz === 0 ? "d MMM" : "ddd d MMM") }
			Column {
				x: 16; y: 38; width: d.width - 32; spacing: fam.sz === 2 ? 3 : 2
				Repeater { model: d.list; EventRow { required property var modelData; width: d.width - 32; ev: modelData } }
			}
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: "Nothing coming up" }
		}
	}
	Component {
		id: agendaView
		Item {
			id: v
			readonly property var list: WidgetData.coming
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Up Next" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: "The next two weeks" }
			ListView {
				x: 24; y: 84; width: v.width - 48; height: v.height - 84 - 62; clip: true; spacing: 4
				model: v.list
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 38
					EventRow { width: parent.width - 30; height: 38; ev: modelData; px: 13.5 }
					Cross { x: parent.width - 24; y: 7; onClicked: WidgetData.removeEvent(modelData.id) }
				}
			}
			Empty { visible: v.list.length === 0; y: 200; text: "Nothing coming up" }
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: "New event today"; onAccepted: t => WidgetData.addEvent(WidgetData.todayKey, t) }
		}
	}

	// ---------- Reminders ----------
	Component {
		id: rem
		Item {
			id: d
			readonly property var list: WidgetData.openReminders.slice(0, fam.sz === 2 ? 11 : 4)
			Head { text: "Reminders"; color: W.orange; width: d.width - 70 }
			T { x: d.width - 60; y: 8; width: 44; height: 24; px: 20; bold: true; align: 2; text: WidgetData.openReminders.length }
			Column {
				x: 14; y: 38; width: d.width - 28; spacing: 0
				Repeater {
					model: d.list
					Item {
						required property var modelData
						width: d.width - 28; height: fam.sz === 2 ? 27 : 28
						Tick { y: 4; onClicked: WidgetData.toggleReminder(modelData.id) }
						T { x: 26; width: parent.width - 26 - (fam.sz === 0 ? 0 : 74); height: parent.height; px: 12.5; text: modelData.text }
						T { visible: fam.sz !== 0; x: parent.width - 72; width: 72; height: parent.height; px: 11; align: 2; color: modelData.due && modelData.due < WidgetData.todayKey ? W.red : WidgetStore.dim; text: WidgetData.reminderWhen(modelData) }
					}
				}
			}
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: "All done" }
		}
	}
	Component {
		id: remView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: W.orange; text: "Reminders" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: WidgetData.openReminders.length + " to do, " + WidgetData.doneToday + " done today" }
			Pill { x: v.width - 124; y: 22; width: 100; height: 28; px: 12; text: "Open App"; onClicked: { WidgetData.app("reminders"); fam.close() } }
			ListView {
				x: 20; y: 84; width: v.width - 40; height: v.height - 84 - 62; clip: true
				model: WidgetData.openReminders
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 40
					Tick { x: 4; y: 10; onClicked: WidgetData.toggleReminder(modelData.id) }
					T { x: 34; width: parent.width - 34 - 130; height: 40; px: 14; text: modelData.text }
					T { x: parent.width - 124; width: 92; height: 40; px: 12; align: 2; color: modelData.due && modelData.due < WidgetData.todayKey ? W.red : WidgetStore.dim; text: WidgetData.reminderWhen(modelData) }
					Cross { x: parent.width - 26; y: 8; onClicked: WidgetData.removeReminder(modelData.id) }
					Rectangle { x: 34; y: 39; width: parent.width - 34; height: 1; color: WidgetStore.hair }
				}
			}
			Empty { visible: WidgetData.openReminders.length === 0; y: 200; text: "All done" }
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: "New reminder"; onAccepted: t => WidgetData.addReminder(t); Component.onCompleted: take() }
		}
	}

	// ---------- Notes ----------
	Component {
		id: notes
		Item {
			id: d
			readonly property var list: WidgetData.notes.slice(0, fam.sz === 2 ? 6 : fam.sz === 1 ? 2 : 1)
			Head { text: "Notes"; color: W.yellow }
			Ico { x: d.width - 34; y: 11; name: "notes"; size: 18; color: W.yellow }
			// small: the newest note
			T { visible: fam.sz === 0 && d.list.length > 0; x: 16; y: 40; width: d.width - 32; height: 18; px: 13; bold: true; text: d.list.length > 0 ? WidgetData.noteTitle(d.list[0]) : "" }
			Para { visible: fam.sz === 0 && d.list.length > 0; x: 16; y: 60; width: d.width - 32; height: 68; px: 12; color: WidgetStore.dim; text: d.list.length > 0 ? WidgetData.notePreview(d.list[0]) : "" }
			T { visible: fam.sz === 0 && d.list.length > 0; x: 16; y: d.height - 30; width: d.width - 32; height: 16; px: 11; color: WidgetStore.dim; text: d.list.length > 0 ? WidgetData.edited(d.list[0].at || 0) : "" }
			Column {
				visible: fam.sz !== 0
				x: 16; y: 38; width: d.width - 32
				Repeater {
					model: fam.sz === 0 ? [] : d.list
					Item {
						required property var modelData
						required property int index
						width: d.width - 32; height: fam.sz === 2 ? 49 : 56
						T { y: 4; width: parent.width - 70; height: 18; px: 13; bold: true; text: WidgetData.noteTitle(modelData) }
						T { x: parent.width - 66; y: 4; width: 66; height: 18; px: 11; align: 2; color: WidgetStore.dim; text: WidgetData.edited(modelData.at || 0) }
						Para { y: 23; width: parent.width; height: fam.sz === 2 ? 18 : 30; px: 12; color: WidgetStore.dim; text: WidgetData.notePreview(modelData) || "No more text" }
						Rectangle { visible: index > 0; width: parent.width; height: 1; color: WidgetStore.hair }
					}
				}
			}
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: "No notes yet" }
		}
	}
	Component {
		id: notesView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: W.yellow; text: "Notes" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: WidgetData.notes.length + (WidgetData.notes.length === 1 ? " note" : " notes") }
			Pill { x: v.width - 124; y: 22; width: 100; height: 28; px: 12; text: "Open App"; onClicked: { WidgetData.app("notes"); fam.close() } }
			ListView {
				x: 20; y: 84; width: v.width - 40; height: v.height - 84 - 62; clip: true
				model: WidgetData.notes
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 62
					Hit { anchors.fill: parent; onClicked: { WidgetData.app("notes", String(modelData.id)); fam.close() } }
					T { x: 8; y: 8; width: parent.width - 100; height: 20; px: 14; bold: true; text: WidgetData.noteTitle(modelData) }
					T { x: parent.width - 96; y: 8; width: 88; height: 20; px: 12; align: 2; color: WidgetStore.dim; text: WidgetData.edited(modelData.at || 0) }
					T { x: 8; y: 30; width: parent.width - 16; height: 20; px: 12.5; color: WidgetStore.dim; text: WidgetData.notePreview(modelData) || "No more text" }
					Rectangle { x: 8; y: 61; width: parent.width - 16; height: 1; color: WidgetStore.hair }
				}
			}
			Empty { visible: WidgetData.notes.length === 0; y: 200; text: "No notes yet" }
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: "New note"; onAccepted: t => { if (t.trim() !== "") WidgetData.addNote(t.trim()) } }
		}
	}

	// ---------- Stickies: the widget keeps the id of its note in the Stickies app's file ----------
	readonly property var note: WidgetData.sticky(conf)
	readonly property color paper: note && note.tint ? note.tint : W.papers[0]
	readonly property color paperInk: Qt.color(paper).hslLightness < 0.45 ? "#f4f4f6" : "#2a2a2e"
	Component {
		id: sticky
		Item {
			id: d
			Rectangle { anchors.fill: parent; radius: WidgetStore.radius; color: fam.paper
				Rectangle { anchors.fill: parent; radius: parent.radius; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.22) } GradientStop { position: 0.5; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.06) } } } }
			Para { x: 16; y: 14; width: d.width - 32; height: d.height - 28; px: fam.sz === 0 ? 13.5 : 15; color: fam.note && fam.note.text ? fam.paperInk : Qt.alpha(fam.paperInk, 0.5); text: fam.note && fam.note.text ? fam.note.text : "Click to write" }
		}
	}
	Component {
		id: stickyView
		Item {
			id: v
			Component.onCompleted: { if (!fam.note) fam.save(WidgetData.newSticky(W.papers[0])); pad.text = fam.note ? fam.note.text || "" : ""; pad.take() }
			Rectangle { anchors.fill: parent; radius: WidgetStore.panelRadius; color: fam.paper }
			Pad { id: pad; x: 28; y: 28; width: v.width - 56; height: v.height - 28 - 70; px: 18; ink: fam.paperInk; hintInk: Qt.alpha(fam.paperInk, 0.45); hint: "Write a note"
				onTyped: t => { if (fam.note) WidgetData.setSticky(fam.conf, { text: t }) } }
			Row {
				x: 28; y: v.height - 48; spacing: 9
				Repeater {
					model: W.papers
					Rectangle {
						required property string modelData
						width: 24; height: 24; radius: 12; color: modelData
						border.width: Qt.colorEqual(modelData, fam.paper) ? 2.5 : 1; border.color: Qt.colorEqual(modelData, fam.paper) ? fam.paperInk : Qt.rgba(0, 0, 0, 0.18)
						MouseArea { anchors.fill: parent; onClicked: WidgetData.setSticky(fam.conf, { tint: modelData }) }
					}
				}
			}
		}
	}

	// ---------- Journal: one note a day, kept in Notes ----------
	function journalBody(n) { const t = n ? n.text || "" : "", i = t.indexOf("\n"); return i < 0 ? "" : t.slice(i + 1) }
	function journalWrite(t) {
		const head = WidgetData.journalHead(new Date())
		if (WidgetData.journalToday) WidgetData.setNote(WidgetData.journalToday.id, head + "\n" + t)
		else if (t.trim() !== "") WidgetData.addNote(head + "\n" + t)
	}
	Component {
		id: journal
		Item {
			id: d
			readonly property string body: fam.journalBody(WidgetData.journalToday).trim()
			Head { text: "Journal"; color: W.purple }
			T { x: 16; y: 34; width: d.width - 32; height: 22; px: fam.sz === 0 ? 15 : 17; bold: true; text: Qt.formatDate(fam.now, fam.sz === 0 ? "ddd d MMM" : "dddd, d MMMM") }
			Para { x: 16; y: 60; width: d.width - 32; height: (fam.sz === 2 ? 190 : d.height - 60 - 16); px: 12.5; color: d.body === "" ? WidgetStore.dim : WidgetStore.ink; text: d.body === "" ? "Write about today" : d.body }
			// large: earlier days
			Rectangle { visible: fam.sz === 2; x: 16; y: 258; width: d.width - 32; height: 1; color: WidgetStore.hair }
			Column {
				visible: fam.sz === 2; x: 16; y: 264; width: d.width - 32
				Repeater {
					model: fam.sz === 2 ? WidgetData.journal.filter(n => n !== WidgetData.journalToday).slice(0, 3) : []
					Item {
						required property var modelData
						width: d.width - 32; height: 24
						T { width: 96; height: 24; px: 11.5; bold: true; color: W.purple; text: WidgetData.noteTitle(modelData).slice(8) }
						T { x: 100; width: parent.width - 100; height: 24; px: 11.5; color: WidgetStore.dim; text: WidgetData.notePreview(modelData) }
					}
				}
			}
		}
	}
	Component {
		id: journalView
		Item {
			id: v
			Component.onCompleted: { pad.text = fam.journalBody(WidgetData.journalToday); pad.take() }
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: W.purple; text: "Journal" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: Qt.formatDate(fam.now, "dddd, d MMMM yyyy") }
			Rectangle { x: 20; y: 80; width: v.width - 40; height: 280; radius: 18; color: Qt.rgba(1, 1, 1, 0.07) }
			Pad { id: pad; x: 36; y: 94; width: v.width - 72; height: 252; hint: "Write about today"; onTyped: t => fam.journalWrite(t) }
			T { x: 24; y: 372; width: 300; height: 20; px: 13; bold: true; color: WidgetStore.dim; text: "Earlier" }
			ListView {
				x: 20; y: 396; width: v.width - 40; height: v.height - 396 - 16; clip: true
				model: WidgetData.journal.filter(n => n !== WidgetData.journalToday)
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 36
					Hit { anchors.fill: parent; onClicked: { WidgetData.app("notes", String(modelData.id)); fam.close() } }
					T { x: 8; width: 110; height: 36; px: 13; bold: true; color: W.purple; text: WidgetData.noteTitle(modelData).slice(8) }
					T { x: 122; width: parent.width - 130; height: 36; px: 13; color: WidgetStore.dim; text: WidgetData.notePreview(modelData) }
				}
			}
			Empty { visible: WidgetData.journal.length === 0 || (WidgetData.journal.length === 1 && WidgetData.journalToday !== null); y: 420; text: "Earlier days will be listed here" }
		}
	}
}
