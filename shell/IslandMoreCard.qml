import QtQuick
import Quickshell

// The cards MacDock has beyond the desktop-widget ones: screen and picture tools, the teleprompter,
// a followed team's score and a list of share prices.
Item {
	id: more
	property string cid: ""
	implicitHeight: body.item ? body.item.implicitHeight : 0
	width: parent ? parent.width : 0
	Loader {
		id: body
		width: parent.width
		sourceComponent: more.cid === "grab" ? grabC : more.cid === "prompter" ? prompterC : more.cid === "sports" ? sportsC : more.cid === "watchlist" ? watchC : null
	}
	Component {
		id: grabC
		Item {
			implicitHeight: flow.implicitHeight + 24
			readonly property var images: Isle.shelf.filter(p => /\.(png|jpe?g|webp|bmp|gif|tiff?)$/i.test(p))
			Flow {
				id: flow
				x: 12; y: 12; width: parent.width - 24; spacing: 6
				IslandButton { visible: Isle.on("island-picker"); size: 30; label: "Pick a colour"; onClicked: Extra.pickColour() }
				IslandButton { visible: Isle.on("island-ocr"); size: 30; label: "Copy text from screen"; onClicked: Extra.ocr() }
				IslandButton { visible: Isle.on("island-imgconvert", false); size: 30; label: "To PNG"; onClicked: Extra.image("png") }
				IslandButton { visible: Isle.on("island-imgconvert", false); size: 30; label: "To JPEG"; onClicked: Extra.image("jpg") }
				IslandButton { visible: Isle.on("island-imgconvert", false); size: 30; label: "To WebP"; onClicked: Extra.image("webp") }
				IslandButton { visible: Isle.on("island-imgreduce", false); size: 30; label: "Make smaller"; onClicked: Extra.image("reduce") }
				IslandText {
					visible: (Isle.on("island-imgconvert", false) || Isle.on("island-imgreduce", false)) && parent.parent.images.length === 0
					width: parent.width; size: 11; dim: true; text: "Drag pictures onto the Island to convert or shrink them."
				}
			}
		}
	}
	Component {
		id: prompterC
		Item {
			implicitHeight: 56
			IslandText { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Teleprompter"; bold: true }
			Row {
				anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
				spacing: 6
				IslandButton { size: 28; label: "Paste script"; onClicked: Extra.pasteScript() }
				IslandButton { size: 28; label: "Read"; onClicked: Isle.view = "prompter" }
			}
		}
	}
	Component {
		id: sportsC
		Item {
			implicitHeight: 64
			Component.onCompleted: Extra.fetchSports()
			IslandText { x: 14; y: 10; width: parent.width - 28; size: 11; dim: true; text: Extra.sportsTitle }
			IslandText { x: 14; y: 30; width: parent.width - 28; bold: true; size: 15; text: Extra.sportsLine }
		}
	}
	Component {
		id: watchC
		Item {
			implicitHeight: Math.max(56, col.implicitHeight + 20)
			Component.onCompleted: Extra.fetchStocks()
			Column {
				id: col
				x: 14; y: 10; width: parent.width - 28; spacing: 6
				IslandText { visible: Extra.quotes.length === 0; width: parent.width; size: 12; dim: true; text: Extra.stocksNote }
				Repeater {
					model: Extra.quotes
					Item {
						required property var modelData
						width: col.width; height: 18
						IslandText { text: parent.modelData.symbol; bold: true }
						IslandText { anchors.right: chg.left; anchors.rightMargin: 10; text: parent.modelData.price.toFixed(2); font.features: ({ tnum: 1 }) }
						IslandText { id: chg; anchors.right: parent.right; width: 62; horizontalAlignment: Text.AlignRight; color: parent.modelData.change >= 0 ? "#30d158" : "#ff453a"; text: (parent.modelData.change >= 0 ? "+" : "") + parent.modelData.change.toFixed(2) + "%" }
					}
				}
			}
		}
	}
}
