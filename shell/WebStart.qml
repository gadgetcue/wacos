import QtQuick
import Quickshell

// The Start Page of a new tab: Favourites, Frequently Visited, the Privacy Report, the Reading
// List and Recently Closed Tabs, over the window's glass or a background of your choice.
Item {
	id: start
	required property var win
	readonly property var store: win.store
	readonly property real colW: Math.min(880, width - 80)
	property bool editing: false
	readonly property var looks: ({
		none: [], dawn: ["#ffb88c", "#de6262"], sea: ["#4facfe", "#1b3a8a"], dusk: ["#5b3e8f", "#1a1a3a"], forest: ["#5fb37c", "#17463a"], sand: ["#e9d8b4", "#b98c5a"], graphite: ["#55565c", "#1d1d20"]
	})
	readonly property string look: store.opt("startBg")
	readonly property bool onArt: look !== "none" && !win.priv
	readonly property color ink: onArt ? "#ffffff" : Theme.text
	readonly property color ink2: onArt ? Qt.rgba(1, 1, 1, 0.75) : Theme.text2
	readonly property color cardFill: onArt ? Qt.rgba(1, 1, 1, 0.16) : win.card

	Rectangle {
		anchors.fill: parent; visible: start.onArt
		gradient: Gradient {
			GradientStop { position: 0; color: (start.looks[start.look] || ["#000", "#000"])[0] || "#000" }
			GradientStop { position: 1; color: (start.looks[start.look] || ["#000", "#000"])[1] || "#000" }
		}
	}
	Rectangle { anchors.fill: parent; visible: win.priv; color: Theme.dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.06) }

	function tint(s) { let h = 0; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360; return Qt.hsla(h / 360, 0.55, 0.52, 1) }
	function open(u, m) { if (m && (m.button === Qt.MiddleButton || (m.modifiers & Qt.ControlModifier))) win.newTab(u, { next: true, background: true }); else win.go(u) }

	component Title: Text { color: start.ink; font { family: Theme.font; pixelSize: 20; weight: Font.ExtraBold } bottomPadding: 12; topPadding: 26 }

	// a site as a rounded tile with its icon, or its first letter, and its name beneath
	component Tile: Item {
		id: tile
		required property var modelData
		property bool fav: false
		width: 96; height: 104
		Rectangle {
			id: face
			anchors.horizontalCenter: parent.horizontalCenter
			width: 68; height: 68; radius: 18
			readonly property string known: { const k = start.store.iconFor(tile.modelData.u); return k.indexOf("image://favicon/data:") === 0 ? "" : k }
			color: known !== "" ? (Theme.dark && !start.onArt ? Qt.rgba(1, 1, 1, 0.92) : "#ffffff") : "transparent"
			gradient: known !== "" ? null : tileShade
			Gradient { id: tileShade; GradientStop { position: 0; color: Qt.lighter(start.tint(tile.modelData.t), 1.25) } GradientStop { position: 1; color: Qt.darker(start.tint(tile.modelData.t), 1.15) } }
			scale: tma.pressed ? 0.94 : tma.containsMouse ? 1.04 : 1
			Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			Image { id: icon; anchors.centerIn: parent; width: 36; height: 36; sourceSize: Qt.size(72, 72); source: face.known; asynchronous: true; visible: face.known !== "" }
			Text { visible: face.known === ""; anchors.centerIn: parent; text: (tile.modelData.t || "?").charAt(0).toUpperCase(); color: "#ffffff"; font { family: Theme.font; pixelSize: 30; weight: Font.Bold } }
		}
		Text { anchors { top: face.bottom; topMargin: 7; horizontalCenter: parent.horizontalCenter } width: 92; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: tile.modelData.t; color: start.ink; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		MouseArea {
			id: tma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
			onClicked: m => {
				if (m.button !== Qt.RightButton) { start.open(tile.modelData.u, m); return }
				const at = mapToItem(win.menuLayer, m.x, m.y)
				win.showMenu(at.x, at.y, [["Open in New Tab", () => win.newTab(tile.modelData.u, { next: true, background: true })], ["Open in New Window", () => win.wantWindow({ urls: [tile.modelData.u] })],
					["Copy Link", () => win.copy(tile.modelData.u)], null,
					tile.fav ? ["Remove from Favourites", () => start.store.removeMark(tile.modelData.u)] : ["Add to Favourites", () => start.store.addFav(tile.modelData.t, tile.modelData.u)]])
			}
		}
	}

	Flickable {
		id: flick
		anchors.fill: parent
		contentHeight: col.height + 80; clip: true
		Column {
			id: col
			x: (start.width - start.colW) / 2; width: start.colW; y: 12

			// Private Browsing
			Rectangle {
				visible: win.priv
				width: parent.width; height: visible ? 96 : 0; radius: 22; y: 20
				color: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.07)
				Ico { x: 24; anchors.verticalCenter: parent.verticalCenter; name: "hand"; size: 34; stroke: 1.5; color: Theme.text }
				Column {
					x: 76; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; spacing: 4
					Text { text: "Private Browsing"; color: Theme.text; font { family: Theme.font; pixelSize: 18; weight: Font.ExtraBold } }
					Text { width: parent.width; wrapMode: Text.Wrap; text: "Web won’t remember the pages you visit, what you search for or what you fill in once you close this window. Known trackers are always stopped."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
			}

			Title { visible: favGrid.visible; text: "Favourites" }
			Flow {
				id: favGrid
				visible: start.store.opt("startFavs") && start.store.favs.length > 0
				width: parent.width; spacing: 6
				Repeater { model: start.store.favs; Tile { fav: true } }
			}

			Title { visible: freqGrid.visible; text: "Frequently Visited" }
			Flow {
				id: freqGrid
				visible: start.store.opt("startFrequent") && !win.priv && start.store.frequent.length > 0
				width: parent.width; spacing: 6
				Repeater { model: start.store.frequent; Tile {} }
			}

			Title { visible: report.visible; text: "Privacy Report" }
			Rectangle {
				id: report
				visible: start.store.opt("startPrivacy")
				width: parent.width; height: 76; radius: 22; color: start.cardFill
				Ico { x: 22; anchors.verticalCenter: parent.verticalCenter; name: "shield"; size: 28; stroke: 1.5; color: start.ink }
				Text { id: big; x: 64; anchors.verticalCenter: parent.verticalCenter; text: start.store.blockedWeek; color: start.ink; font { family: Theme.font; pixelSize: 28; weight: Font.ExtraBold } }
				Text {
					x: big.x + big.width + 14; width: parent.width - x - 20; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap
					text: start.store.blockedWeek === 0 ? "In the last seven days, Web has not met any known trackers. It stops them from following you across sites."
						: "In the last seven days, Web stopped " + start.store.blockedWeek + (start.store.blockedWeek === 1 ? " tracker" : " trackers") + " from following you" + (start.store.topTrackers.length > 0 ? ". Seen most: " + start.store.topTrackers.slice(0, 3).map(t => t.name).join(", ") + "." : ".")
					color: start.ink2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
				}
			}

			Title { visible: readRow.visible; text: "Reading List" }
			Flow {
				id: readRow
				visible: start.store.opt("startReading") && !win.priv && start.store.reading.length > 0
				width: parent.width; spacing: 12
				Repeater {
					model: start.store.reading.slice(0, 6)
					Rectangle {
						id: rc
						required property var modelData
						width: (readRow.width - 24) / 3; height: 76; radius: 18; color: rma.containsMouse ? Qt.lighter(start.cardFill, 1.3) : start.cardFill
						Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 44; height: 44; radius: 12; color: start.tint(start.store.host(rc.modelData.u)); Text { anchors.centerIn: parent; text: start.store.host(rc.modelData.u).charAt(0).toUpperCase(); color: "#ffffff"; font { family: Theme.font; pixelSize: 20; weight: Font.Bold } } }
						Text { x: 68; y: 14; width: parent.width - 80; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap; text: rc.modelData.t; color: start.ink; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
						Text { x: 68; anchors { bottom: parent.bottom; bottomMargin: 12 } width: parent.width - 80; elide: Text.ElideRight; text: start.store.host(rc.modelData.u); color: start.ink2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: m => { start.store.markRead(rc.modelData.u, true); start.open(rc.modelData.u, m) } }
					}
				}
			}

			Title { visible: closedRow.visible; text: "Recently Closed Tabs" }
			Flow {
				id: closedRow
				visible: start.store.opt("startClosed") && !win.priv && start.store.closed.length > 0
				width: parent.width; spacing: 8
				Repeater {
					model: start.store.closed.slice(0, 8)
					Rectangle {
						id: cc
						required property var modelData
						width: Math.min(260, ct.implicitWidth + 46); height: 32; radius: 16; color: cma.containsMouse ? Qt.lighter(start.cardFill, 1.3) : start.cardFill
						Ico { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "clock"; size: 14; color: start.ink2 }
						Text { id: ct; x: 34; width: Math.min(implicitWidth, 214); anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: cc.modelData.t || start.store.host(cc.modelData.u); color: start.ink; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: m => start.open(cc.modelData.u, m) }
					}
				}
			}
		}
	}

	// Edit: choose what the Start Page shows and its background
	Rectangle {
		id: editBtn
		visible: !win.priv
		anchors { right: parent.right; bottom: parent.bottom; margins: 18 }
		width: 68; height: 32; radius: 16; color: start.editing ? Theme.accent : start.onArt ? Qt.rgba(1, 1, 1, 0.2) : Theme.fill
		Row {
			anchors.centerIn: parent; spacing: 6
			Ico { name: "general"; size: 14; color: start.editing ? "#ffffff" : start.ink; anchors.verticalCenter: parent.verticalCenter }
			Text { text: "Edit"; color: start.editing ? "#ffffff" : start.ink; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
		}
		MouseArea { anchors.fill: parent; onClicked: start.editing = !start.editing }
	}
	WPop {
		open: start.editing; onClosed: start.editing = false
		ax: start.width - 18; ay: Math.max(8, start.height - 62 - 356); align: 1; panelWidth: 300; pad: 14
		Column {
			width: parent.width; spacing: 4
			Text { text: "Customise Start Page"; color: Theme.text; bottomPadding: 6; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
			Repeater {
				model: [["startFavs", "Favourites"], ["startFrequent", "Frequently Visited"], ["startPrivacy", "Privacy Report"], ["startReading", "Reading List"], ["startClosed", "Recently Closed Tabs"]]
				Item {
					required property var modelData
					width: parent.width; height: 34
					Text { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[1]; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					WToggle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } on: start.store.opt(parent.modelData[0]); onToggled: v => start.store.setOpt(parent.modelData[0], v) }
				}
			}
			Text { text: "Background"; color: Theme.text2; topPadding: 10; bottomPadding: 6; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
			Flow {
				width: parent.width; spacing: 8
				Repeater {
					model: Object.keys(start.looks)
					Rectangle {
						required property string modelData
						width: 60; height: 42; radius: 12
						border { width: start.look === modelData ? 2.5 : 0; color: Theme.accent }
						gradient: Gradient {
							GradientStop { position: 0; color: start.looks[modelData][0] || (Theme.dark ? "#2a2a2f" : "#e9e9ee") }
							GradientStop { position: 1; color: start.looks[modelData][1] || (Theme.dark ? "#2a2a2f" : "#e9e9ee") }
						}
						Text { visible: parent.modelData === "none"; anchors.centerIn: parent; text: "Glass"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						MouseArea { anchors.fill: parent; onClicked: start.store.setOpt("startBg", parent.modelData) }
					}
				}
			}
		}
	}
}
