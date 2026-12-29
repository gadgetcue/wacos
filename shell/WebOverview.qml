import QtQuick
import QtQuick.Effects

// Tab overview: every tab of the window as a small picture of its page, with a search field.
Rectangle {
	id: ov
	required property var win
	property string query: ""
	readonly property var shown: win.tabs.filter(t => query === "" || (t.title + " " + t.url).toLowerCase().indexOf(query.toLowerCase()) >= 0)
	readonly property int cols: Math.max(1, Math.min(5, Math.floor((width - 40) / 260)))
	readonly property real cardW: Math.min(320, (width - 60 - (cols - 1) * 22) / cols)
	visible: opacity > 0
	opacity: win.overview ? 1 : 0
	color: Theme.dark ? "#1a1b20" : "#edeef1"
	Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
	onVisibleChanged: if (visible) { query = ""; field.text = ""; field.forceActiveFocus() }
	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: win.overview = false; onWheel: w => w.accepted = true }

	Rectangle {
		id: search
		anchors.horizontalCenter: parent.horizontalCenter; y: 16
		width: Math.min(360, parent.width - 40); height: 34; radius: 17; color: Theme.fill
		Ico { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
		TextInput {
			id: field
			anchors { fill: parent; leftMargin: 34; rightMargin: 12 }
			verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
			onTextEdited: ov.query = text
			onAccepted: if (ov.shown.length > 0) { win.overview = false; win.select(win.tabs.indexOf(ov.shown[0])) }
			Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Search Tabs"; color: Theme.text2; font: parent.font }
		}
	}
	Text {
		anchors { right: parent.right; rightMargin: 24; verticalCenter: search.verticalCenter }
		text: win.tabs.length + (win.tabs.length === 1 ? " Tab" : " Tabs") + (win.groupId !== "" && win.store.group(win.groupId) ? " — " + win.store.group(win.groupId).name : win.priv ? " — Private" : "")
		color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
	}
	Flickable {
		anchors { fill: parent; topMargin: 66 }
		contentHeight: grid.height + 40; clip: true
		Flow {
			id: grid
			x: (ov.width - (ov.cols * ov.cardW + (ov.cols - 1) * 22)) / 2; width: ov.cols * ov.cardW + (ov.cols - 1) * 22 + 1
			spacing: 22
			Repeater {
				model: ov.shown
				Item {
					id: card
					required property var modelData
					readonly property bool active: win.cur === modelData
					width: ov.cardW; height: ov.cardW * 0.66 + 30
					scale: win.overview ? (cma.pressed ? 0.97 : 1) : 0.94
					Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					Rectangle {
						id: pic
						width: parent.width; height: parent.height - 30; radius: 14
						color: Theme.dark ? "#2a2a2f" : "#ffffff"
						// rounded on every corner, with no outline; the open tab is told by its bold title
						layer.enabled: true
						layer.effect: MultiEffect { maskEnabled: true; maskSource: round; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
						Rectangle { id: round; anchors.fill: parent; radius: 14; visible: false; layer.enabled: true }
						Image { anchors.fill: parent; source: card.modelData.thumb; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop; visible: card.modelData.thumb !== ""; asynchronous: false }
						Column {
							visible: card.modelData.thumb === ""; anchors.centerIn: parent; spacing: 8
							Image { anchors.horizontalCenter: parent.horizontalCenter; width: 32; height: 32; sourceSize: Qt.size(64, 64); source: card.modelData.icon; visible: status === Image.Ready }
							Ico { anchors.horizontalCenter: parent.horizontalCenter; visible: card.modelData.icon === ""; name: card.modelData.url === "" ? "star" : "web"; size: 30; stroke: 1.4; color: Theme.text2 }
						}
					}
					MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: m => { if (m.button === Qt.MiddleButton) win.closeTab(card.modelData); else { win.overview = false; win.select(win.tabs.indexOf(card.modelData)); if (win.page) win.page.view.forceActiveFocus() } } }
					Rectangle {
						visible: cma.containsMouse || xm.containsMouse
						x: 8; y: 8; width: 24; height: 24; radius: 12; color: Qt.rgba(0, 0, 0, 0.6)
						Ico { anchors.centerIn: parent; name: "x"; size: 11; stroke: 2.4; color: "#ffffff" }
						MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; onClicked: win.closeTab(card.modelData) }
					}
					Text {
						anchors { top: pic.bottom; topMargin: 8; horizontalCenter: parent.horizontalCenter } width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
						text: (card.modelData.pinned ? "• " : "") + (card.modelData.url === "" ? "Start Page" : card.modelData.title || win.store.host(card.modelData.url))
						color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: card.active ? Font.Bold : Font.Medium }
					}
				}
			}
			// a new tab
			Item {
				visible: ov.query === ""
				width: ov.cardW; height: ov.cardW * 0.66 + 30
				Rectangle {
					width: parent.width; height: parent.height - 30; radius: 14; color: nma.containsMouse ? Theme.fillStrong : Theme.fill
					Ico { anchors.centerIn: parent; name: "plus"; size: 30; stroke: 1.5; color: Theme.text2 }
					MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true; onClicked: { win.overview = false; win.newTab("", {}) } }
				}
			}
		}
	}
}
