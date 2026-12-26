import Quickshell
import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Contacts, Maps, TV, Home and Books keep a short list of their own; Mail, Phone and Game Center open apps;
// Find My shows this computer. Layouts follow MacDock (DeskLists.cs, DeskMore.cs).
Family {
	id: fam
	tiles: ({ contacts: listTile, maps: listTile, tv: listTile, home: listTile, books: books, mail: launch, phone: launch, games: launch, findmy: findmy })
	views: ({ contacts: listView, maps: listView, tv: listView, home: listView, books: booksView })

	// What each list widget is: its colour, icon, the hint for a new line, and what a click does.
	readonly property var kinds: ({
		contacts: { name: "Contacts", tint: W.gray, icon: "user", hint: "Name, phone, email", empty: "Add the people you reach most" },
		maps: { name: "Maps", tint: W.green, icon: "map", hint: "A place or an address", empty: "Save places to find them again" },
		tv: { name: "TV", tint: W.indigo, icon: "tv", hint: "Something to watch", empty: "Your watchlist is empty" },
		home: { name: "Home", tint: W.orange, icon: "home", hint: "Name, web address", empty: "Add links to your smart-home pages" }
	})
	readonly property var kind: kinds[type] || kinds.contacts
	readonly property var rows: WidgetStore.list(type).map(l => { const p = String(l).split("|"); return { a: p[0] || "", b: p[1] || "", c: p[2] || "", raw: l } })
	function addRow(t) {
		const p = t.split(",").map(s => s.trim()); if (p[0] === "") return
		if (type === "home" && p[1] && !/^https?:\/\//.test(p[1])) p[1] = "http://" + p[1]
		WidgetStore.setList(type, WidgetStore.list(type).concat([p.slice(0, 3).join("|")]))
	}
	function dropRow(raw) { WidgetStore.setList(type, WidgetStore.list(type).filter(l => l !== raw)) }
	function swapRow(raw, to) { WidgetStore.setList(type, WidgetStore.list(type).map(l => l === raw ? to : l)) }
	function act(r) {
		if (type === "maps") WidgetData.openUrl("https://www.openstreetmap.org/search?query=" + encodeURIComponent(r.a))
		else if (type === "home") { if (r.b !== "") WidgetData.openUrl(r.b) }
		else if (type === "tv") swapRow(r.raw, r.a + "|" + (r.b === "1" ? "" : "1"))
		else if (type === "contacts") { if (r.c !== "") WidgetData.openUrl("mailto:" + r.c); else if (r.b !== "") WidgetData.openUrl("tel:" + r.b.replace(/\s/g, "")) }
	}
	function initials(n) { const p = n.trim().split(/\s+/); return ((p[0] || "").charAt(0) + (p.length > 1 ? p[p.length - 1].charAt(0) : "")).toUpperCase() }
	function sub(r) { return type === "contacts" ? [r.b, r.c].filter(s => s !== "").join(", ") : type === "home" ? r.b.replace(/^https?:\/\//, "") : type === "tv" ? (r.b === "1" ? "Watched" : "") : "" }

	component Line: Item {
		id: ln
		property var r: ({})
		property real px: 12.5
		property bool tools: false       // the large view: call, mail and remove
		height: 34
		Hit { anchors.fill: parent; radius: 10; onClicked: fam.act(ln.r) }
		Rectangle { x: 4; y: (parent.height - width) / 2; width: Math.min(26, parent.height - 6); height: width; radius: width / 2; color: fam.type === "tv" && ln.r.b === "1" ? W.green : Qt.alpha(fam.kind.tint, fam.type === "contacts" ? 0.9 : 0.28)
			T { visible: fam.type === "contacts"; anchors.fill: parent; px: parent.width * 0.4; bold: true; align: 1; text: fam.initials(ln.r.a || "") }
			Ico { visible: fam.type !== "contacts"; anchors.centerIn: parent; name: fam.type === "tv" && ln.r.b === "1" ? "check" : fam.kind.icon; size: parent.width * 0.56; color: WidgetStore.ink } }
		T { x: 38; y: fam.sub(ln.r) === "" ? 0 : 1; width: parent.width - 38 - (ln.tools ? 96 : 4); height: fam.sub(ln.r) === "" ? parent.height : parent.height / 2 + 1; px: ln.px; bold: true; text: ln.r.a || ""; color: fam.type === "tv" && ln.r.b === "1" ? WidgetStore.dim : WidgetStore.ink }
		T { visible: fam.sub(ln.r) !== ""; x: 38; y: parent.height / 2; width: parent.width - 38 - (ln.tools ? 96 : 4); height: parent.height / 2 - 2; px: ln.px - 1.5; color: WidgetStore.dim; text: fam.sub(ln.r) }
		Row {
			visible: ln.tools; x: parent.width - width - 2; y: (parent.height - 26) / 2; spacing: 4
			Pill { visible: fam.type === "contacts" && ln.r.b !== ""; width: 28; height: 26; icon: "call"; onClicked: WidgetData.openUrl("tel:" + ln.r.b.replace(/\s/g, "")) }
			Pill { visible: fam.type === "contacts" && ln.r.c !== ""; width: 28; height: 26; icon: "mail"; onClicked: WidgetData.openUrl("mailto:" + ln.r.c) }
			Pill { width: 28; height: 26; icon: "x"; onClicked: fam.dropRow(ln.r.raw) }
		}
	}
	Component {
		id: listTile
		Item {
			id: d
			readonly property var list: fam.rows.slice(0, fam.sz === 2 ? 8 : 3)
			Head { text: fam.kind.name; color: fam.type === "contacts" ? WidgetStore.ink : fam.kind.tint }
			Ico { x: d.width - 34; y: 11; name: fam.kind.icon; size: 17; color: fam.type === "contacts" ? WidgetStore.dim : fam.kind.tint }
			Column {
				x: 10; y: 36; width: d.width - 20; spacing: fam.sz === 2 ? 2 : 1
				Repeater { model: d.list; Line { required property var modelData; width: d.width - 20; height: fam.sz === 2 ? 35 : 36; r: modelData } }
			}
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: fam.kind.empty }
		}
	}
	Component {
		id: listView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: fam.kind.name }
			T { x: 24; y: 50; width: 440; height: 18; px: 13; color: WidgetStore.dim; text: fam.rows.length === 0 ? fam.kind.empty : fam.type === "tv" ? "Click one to mark it watched" : fam.type === "maps" ? "Click a place to open the map" : fam.type === "home" ? "Click one to open its page" : "Kept on this computer" }
			ListView {
				x: 16; y: 84; width: v.width - 32; height: v.height - 84 - 62; clip: true; spacing: 2
				model: fam.rows
				delegate: Line { required property var modelData; width: ListView.view.width; height: 44; px: 14; r: modelData; tools: true }
			}
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: fam.kind.hint; onAccepted: t => fam.addRow(t); Component.onCompleted: take() }
		}
	}

	// ---------- Books: the epub and pdf files of one folder; how far you are is kept per file ----------
	readonly property var shelf: WidgetData.books || []
	readonly property var marks: { const o = {}; for (const l of WidgetStore.list("books")) { const p = String(l).split("|"); o[p[0]] = parseFloat(p[1]) || 0 } return o }
	function mark(path, v) { const o = Object.assign({}, marks); o[path] = Math.round(v * 100) / 100; WidgetStore.setList("books", Object.keys(o).map(k => k + "|" + o[k])) }
	function bookName(p) { return p.split("/").pop().replace(/\.(epub|pdf)$/i, "").replace(/[_]+/g, " ") }
	component Book: Item {
		id: bk
		property string path: ""
		property bool set: false         // the large view: click the bar to say how far you are
		height: 40
		Hit { anchors.fill: parent; radius: 10; onClicked: WidgetData.open(bk.path) }
		Rectangle { x: 4; y: 4; width: 24; height: parent.height - 8; radius: 4; color: fam.tintOf(bk.path)
			Ico { anchors.centerIn: parent; name: "book"; size: 14; color: "#ffffff" } }
		T { x: 38; y: 2; width: parent.width - 86; height: 18; px: 12.5; bold: true; text: fam.bookName(bk.path) }
		Bar { x: 38; y: parent.height - 13; width: parent.width - 86; height: 5; value: fam.marks[bk.path] || 0; tint: W.orange
			MouseArea { visible: bk.set; anchors.fill: parent; anchors.margins: -8; onClicked: m => fam.mark(bk.path, Math.max(0, Math.min(1, (m.x - 8) / (width - 16)))) } }
		T { x: parent.width - 44; width: 40; height: parent.height; px: 11.5; align: 2; color: WidgetStore.dim; text: Math.round((fam.marks[bk.path] || 0) * 100) + "%" }
	}
	function tintOf(p) { let h = 0; for (let i = 0; i < p.length; i++) h = (h * 31 + p.charCodeAt(i)) % 360; return Qt.hsla(h / 360, 0.5, 0.45, 1) }
	Component {
		id: books
		Item {
			id: d
			readonly property var list: fam.shelf.slice(0, fam.sz === 2 ? 7 : 3)
			Head { text: "Books"; color: W.orange }
			Ico { x: d.width - 34; y: 11; name: "book"; size: 17; color: W.orange }
			Column { x: 10; y: 36; width: d.width - 20; spacing: fam.sz === 2 ? 3 : 0
				Repeater { model: d.list; Book { required property string modelData; width: d.width - 20; height: fam.sz === 2 ? 40 : 37; path: modelData } } }
			Empty { visible: d.list.length === 0; y: (d.height - 54) / 2 + 8; text: WidgetData.books === null ? "Looking for books" : "Put epub or pdf files in Documents/Books" }
		}
	}
	Component {
		id: booksView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: W.orange; text: "Books" }
			T { x: 24; y: 50; width: 460; height: 18; px: 13; color: WidgetStore.dim; text: fam.shelf.length === 0 ? "Put epub or pdf files in the folder below" : "Click a book to open it, or its bar to say how far you are" }
			ListView {
				x: 16; y: 84; width: v.width - 32; height: v.height - 84 - 62; clip: true; spacing: 4
				model: fam.shelf
				delegate: Book { required property string modelData; width: ListView.view.width; height: 46; path: modelData; set: true }
			}
			Field { x: 24; y: v.height - 54; width: v.width - 48; keep: true; hint: "Folder of books"; text: WidgetData.bookFolder; onAccepted: t => { if (t.trim() !== "") Prefs.setOpt("books-folder", t.trim()) } }
		}
	}

	// ---------- Mail, Phone, Game Center: a way into the apps you have ----------
	function have(ids) { return ids.map(i => Shell.entryFor(i)).filter(e => !!e) }
	readonly property var launchers: ({
		mail: { name: "Mail", tint: W.blue, icon: "mail", apps: have(["org.mozilla.Thunderbird", "thunderbird", "org.gnome.Geary", "org.kde.kmail2", "org.gnome.Evolution"]), none: "Opens your mail app, or a new message", go: () => WidgetData.openUrl("mailto:") },
		phone: { name: "Phone", tint: W.green, icon: "call", apps: have(["org.kde.kdeconnect.app", "org.kde.kdeconnect-app", "org.gnome.Shell.Extensions.GSConnect"]), none: "Link a phone with KDE Connect to call and message", go: () => Shell.openSettings("bluetooth") },
		games: { name: "Game Center", tint: W.purple, icon: "games", apps: have(["steam", "com.valvesoftware.Steam", "net.lutris.Lutris", "com.heroicgameslauncher.hgl", "com.usebottles.bottles", "org.prismlauncher.PrismLauncher"]), none: "Install Steam, Lutris or Heroic to see them here", go: () => Shell.toggle("launchpad") }
	})
	Component {
		id: launch
		Item {
			id: d
			readonly property var k: fam.launchers[fam.type] || fam.launchers.mail
			readonly property real disc: fam.sz === 2 ? 96 : 58
			Rectangle {
				id: knob
				x: fam.sz === 1 ? 20 : (d.width - d.disc) / 2; y: fam.sz === 2 ? 34 : fam.sz === 1 ? (d.height - d.disc) / 2 : 22; width: d.disc; height: d.disc; radius: width / 2
				gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(d.k.tint, 1.2) } GradientStop { position: 1; color: Qt.darker(d.k.tint, 1.25) } }
				Ico { anchors.centerIn: parent; name: d.k.icon; size: parent.width * 0.48; color: "#ffffff" }
			}
			T { x: fam.sz === 1 ? 94 : 12; y: fam.sz === 2 ? 142 : fam.sz === 1 ? 26 : 88; width: d.width - x - 12; height: 20; px: fam.sz === 2 ? 17 : 14; bold: true; align: fam.sz === 1 ? 0 : 1; text: d.k.name }
			Para { visible: fam.sz !== 0; x: fam.sz === 1 ? 94 : 30; y: fam.sz === 2 ? 166 : 48; width: d.width - x - (fam.sz === 1 ? 16 : 30); height: 34; px: 11.5; color: WidgetStore.dim; horizontalAlignment: fam.sz === 1 ? Text.AlignLeft : Text.AlignHCenter
				text: d.k.apps.length > 0 ? d.k.apps.map(a => a.name).join(", ") : d.k.none }
			// the apps found, or one button
			Row {
				x: fam.sz === 1 ? 94 : (d.width - width) / 2; y: fam.sz === 2 ? 224 : fam.sz === 1 ? 92 : 112; spacing: 8
				Repeater {
					model: d.k.apps.slice(0, fam.sz === 0 ? 1 : 3)
					Pill { required property var modelData; width: fam.sz === 0 ? 120 : Math.min(110, Math.max(64, 220 / Math.max(1, Math.min(3, d.k.apps.length)))); height: 30; px: 12; primary: true; tint: d.k.tint; text: fam.sz === 0 ? "Open" : modelData.name; onClicked: modelData.execute() }
				}
				Pill { visible: d.k.apps.length === 0; width: 120; height: 30; px: 12; text: fam.type === "mail" ? "New Message" : fam.type === "phone" ? "Bluetooth" : "All Apps"; onClicked: d.k.go() }
			}
		}
	}

	// ---------- Find My: this computer ----------
	Component {
		id: findmy
		Item {
			id: d
			readonly property var bat: WidgetData.batteries.length > 0 && WidgetData.batteries[0].kind === "laptop" ? WidgetData.batteries[0] : null
			readonly property real disc: fam.sz === 2 ? 110 : 56
			Head { text: "Find My"; color: W.green }
			// a soft "radar" behind the computer
			Repeater {
				model: fam.sz === 2 ? 3 : 0
				Rectangle { required property int index; x: (d.width - width) / 2; y: 54 + d.disc / 2 - height / 2; width: d.disc + 34 + index * 44; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Qt.alpha(W.green, 0.3 - index * 0.08) }
			}
			Rectangle { x: fam.sz === 2 ? (d.width - d.disc) / 2 : 16; y: fam.sz === 2 ? 54 : 42; width: d.disc; height: d.disc; radius: width / 2; color: W.green
				Ico { anchors.centerIn: parent; name: "laptop"; size: parent.width * 0.5; color: "#ffffff" } }
			T { x: fam.sz === 1 ? 86 : 16; y: fam.sz === 2 ? 218 : fam.sz === 1 ? 44 : 104; width: d.width - x - 16; height: 20; px: fam.sz === 2 ? 17 : 13.5; bold: true; align: fam.sz === 2 ? 1 : 0; text: WidgetData.hostName }
			T { x: fam.sz === 1 ? 86 : 16; y: fam.sz === 2 ? 242 : fam.sz === 1 ? 64 : 122; width: d.width - x - 16; height: 16; px: 11.5; align: fam.sz === 2 ? 1 : 0; color: WidgetStore.dim; text: fam.sz === 0 ? "Here now" : "This computer, here now" }
			T { visible: fam.sz !== 0; x: fam.sz === 1 ? 86 : 16; y: fam.sz === 2 ? 262 : 82; width: d.width - x - 16; height: 16; px: 11.5; align: fam.sz === 2 ? 1 : 0; color: WidgetStore.dim
				text: (d.bat ? "Battery " + d.bat.level + "%, " + d.bat.note.toLowerCase() : "On mains power") + ", up " + WidgetData.uptimeText() }
			Bar { visible: fam.sz === 2 && d.bat !== null; x: 60; y: 292; width: d.width - 120; value: d.bat ? d.bat.level / 100 : 0; tint: d.bat && d.bat.level <= 20 ? W.red : W.green }
		}
	}
}
