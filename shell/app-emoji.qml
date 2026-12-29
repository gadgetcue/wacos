//@ pragma UseQApplication
//@ pragma AppId org.wacos.Emoji
import Quickshell
import Quickshell.Io
import QtQuick
import "lib/Emoji.js" as Emoji

// Emoji & Symbols: categories, search, recents, favourites (right-click) and GIFs from Wikimedia
// Commons. Picking one puts it on the clipboard and closes the window, ready to paste.
ShellRoot {
	AppWindow {
		id: win
		title: "Emoji & Symbols"
		implicitWidth: 440
		implicitHeight: 480
		minimumSize: Qt.size(360, 340)
		canZoom: false

		AppStore { id: db; name: "emoji" }
		readonly property var recents: (db.extra || {}).recents || []
		readonly property var favorites: (db.extra || {}).favorites || []
		property int group: recents.length > 0 || favorites.length > 0 ? -1 : 0   // -1: recents, -2: GIFs
		property string query: ""
		property string flash: ""
		property var gifs: []
		property bool gifBusy: false
		property string gifError: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 2500; onTriggered: win.flash = "" }

		// (group = group stops the first emoji or favourite from switching the page under the pointer.)
		function keep(recent, fav) { group = group; db.extra = { recents: recent, favorites: fav }; db.save() }
		function find(ch) { for (const g of Emoji.groups) for (const i of g.items) if (i[0] === ch) return i; return [ch, ""] }
		readonly property var shown: {
			const q = query.trim().toLowerCase()
			if (q !== "") {
				const out = []
				for (const g of Emoji.groups) for (const i of g.items) if (i[1].indexOf(q) >= 0) out.push(i)
				return [{ name: out.length ? "Search Results" : "No Results", items: out }]
			}
			if (group === -1) {
				const out = []
				if (favorites.length) out.push({ name: "Favorites", items: favorites.map(find) })
				out.push({ name: "Recent", items: recents.map(find) })
				return out
			}
			return group >= 0 ? [Emoji.groups[group]] : []
		}
		Process { id: clip }
		Timer { id: bye; interval: 320; onTriggered: Qt.quit() }
		function pick(item) {
			clip.command = ["wl-copy", "--", item[0]]; clip.startDetached()
			keep([item[0]].concat(recents.filter(c => c !== item[0])).slice(0, 32), favorites)
			say("Copied " + item[0] + ". Paste it where you want it.")
			bye.restart()
		}
		function toggleFav(item) {
			const f = favorites.indexOf(item[0]) >= 0 ? favorites.filter(c => c !== item[0]) : favorites.concat([item[0]])
			keep(recents, f)
		}

		// ---- GIFs ----
		property var request: null
		function searchGifs() {
			if (group !== -2) return
			const q = query.trim() === "" ? "animation" : query.trim()
			if (request) request.abort()
			const x = new XMLHttpRequest(); request = x; gifBusy = true
			x.onreadystatechange = () => {
				if (x.readyState !== XMLHttpRequest.DONE || request !== x) return
				gifBusy = false
				if (x.status !== 200) { gifs = []; gifError = x.status === 429 ? "Wikimedia Commons is busy. Try again soon." : "Couldn't reach Wikimedia Commons"; return }
				gifError = ""
				const out = []
				try {
					const pages = JSON.parse(x.responseText).query.pages
					for (const k in pages) { const i = pages[k].imageinfo && pages[k].imageinfo[0]; if (i) out.push({ url: i.url, thumb: i.thumburl || i.url, page: i.descriptionurl }) }
				} catch (e) {}
				gifs = out
			}
			x.open("GET", "https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search&gsrnamespace=6&gsrlimit=30&gsrsearch=" + encodeURIComponent("filemime:image/gif " + q) + "&prop=imageinfo&iiprop=url&iiurlwidth=200")
			x.setRequestHeader("User-Agent", "WacOS-Emoji/0.1")
			x.send()
		}
		Timer { id: gifSoon; interval: 500; onTriggered: win.searchGifs() }
		function pickGif(g) {
			clip.command = ["sh", "-c", "f=$(mktemp --suffix=.gif) && curl -fsSL --max-time 30 --max-filesize 20000000 -o \"$f\" \"$1\" && wl-copy -t image/gif < \"$f\"; rm -f \"$f\"", "sh", g.url]
			clip.startDetached()
			say("Copying the GIF…"); bye.interval = 1500; bye.restart()
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onEscapePressed: Qt.quit()
			UiField {
				id: search
				x: 96; y: 8; width: parent.width - 108; height: 32
				icon: "search"; hint: win.group === -2 ? "Search GIFs" : "Search"
				onEdited: t => { win.query = t; if (win.group === -2) gifSoon.restart() }
				onAccepted: { if (win.group !== -2 && win.shown.length && win.shown[0].items.length) win.pick(win.shown[0].items[0]) }
				Keys.onEscapePressed: Qt.quit()
				Component.onCompleted: input.forceActiveFocus()
			}

			Flickable {
				id: page
				anchors { fill: parent; topMargin: 48; bottomMargin: 56; leftMargin: 12; rightMargin: 12 }
				visible: win.group !== -2
				contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
				Column {
					id: col
					width: parent.width
					Repeater {
						model: win.shown
						Column {
							id: section
							required property var modelData
							width: col.width
							Text { text: section.modelData.name; color: Theme.text2; topPadding: 6; bottomPadding: 4; leftPadding: 4; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
							Text { visible: section.modelData.name === "Recent" && section.modelData.items.length === 0; text: "Emoji you use appear here\nRight-click an emoji to add it to Favorites"; color: Theme.text2; leftPadding: 4; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
							Grid {
								id: grid
								columns: Math.max(1, Math.floor(section.width / 42))
								Repeater {
									model: section.modelData.items
									Rectangle {
										id: cell
										required property var modelData
										width: section.width / grid.columns; height: 40; radius: 12
										color: em.containsMouse ? Theme.fill : "transparent"
										Text { anchors.centerIn: parent; text: cell.modelData[0]; font { family: "Noto Color Emoji"; pixelSize: 25 } scale: em.pressed ? 0.85 : em.containsMouse ? 1.18 : 1; Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } } }
										MouseArea {
											id: em; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
											onContainsMouseChanged: if (containsMouse) tip.text = cell.modelData[1]; else if (tip.text === cell.modelData[1]) tip.text = ""
											onClicked: e => { if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, [[win.favorites.indexOf(cell.modelData[0]) >= 0 ? "Remove from Favorites" : "Add to Favorites", () => win.toggleFav(cell.modelData)]]) } else win.pick(cell.modelData) }
										}
									}
								}
							}
						}
					}
				}
			}
			GridView {
				id: gifGrid
				anchors { fill: page }
				visible: win.group === -2
				clip: true; model: win.gifs; cellWidth: width / 3; cellHeight: 110
				delegate: Item {
					id: gifCell
					required property var modelData
					width: gifGrid.cellWidth; height: gifGrid.cellHeight
					Rectangle {
						anchors { fill: parent; margins: 3 } radius: 14; color: Theme.fill; clip: true
						scale: gm.pressed ? 0.96 : 1
						Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						AnimatedImage { anchors.fill: parent; source: gm.containsMouse ? gifCell.modelData.url : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: gm.containsMouse && status === AnimatedImage.Ready; z: 1 }
						Image { anchors.fill: parent; source: gifCell.modelData.thumb; fillMode: Image.PreserveAspectCrop; asynchronous: true }
						MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onClicked: win.pickGif(gifCell.modelData) }
					}
				}
				Text { anchors.centerIn: parent; visible: win.gifs.length === 0; text: win.gifBusy ? "Searching…" : win.gifError !== "" ? win.gifError : "No Results"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			}
			Text {
				id: tip
				anchors { bottom: tabs.top; horizontalCenter: parent.horizontalCenter }
				color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
				visible: win.flash === ""
			}
			Text { anchors { bottom: tabs.top; horizontalCenter: parent.horizontalCenter } visible: win.flash !== ""; text: win.flash; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
			Rectangle {
				id: tabs
				anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
				width: tabRow.width + 8; height: 34; radius: 17; color: Theme.fill
				Row {
					id: tabRow
					x: 4; y: 2
					Repeater {
						model: [{ id: -1, icon: "clock" }].concat(Emoji.groups.map((g, i) => ({ id: i, icon: g.icon }))).concat([{ id: -2, icon: "play" }])
						UiTool {
							required property var modelData
							width: 34; height: 30
							icon: modelData.icon; on: win.group === modelData.id && win.query === ""
							onClicked: { win.group = modelData.id; win.query = ""; search.text = ""; page.contentY = 0; if (modelData.id === -2) win.searchGifs() }
						}
					}
				}
			}
			UiMenu { id: menu }
		}
	}
}
