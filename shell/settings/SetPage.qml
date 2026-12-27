import QtQuick
import QtQuick.Layouts
import ".."
import "../lib/SettingsPages.js" as Pages

// One page: the header card, the hand-made part (a file in this folder), then the rows from the data file.
Flickable {
	id: view
	property var win
	property string page: ""
	property string find: ""
	contentHeight: col.implicitHeight + 6 + 16
	clip: true
	boundsBehavior: Flickable.DragOverBounds
	readonly property var head: Pages.heads[page] || null
	readonly property var face: Pages.face(page)
	readonly property string file: Pages.files[page] || ""
	function show(item) {
		reveal.item = item
		reveal.restart()
	}
	Timer {   // after the layout has settled: scroll the row into view and light it for a moment
		id: reveal
		property var item: null
		interval: 60
		onTriggered: {
			if (!item) return
			const y = item.mapToItem(view.contentItem, 0, 0).y
			view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, y - view.height / 3))
			item.flash = true
			off.restart()
		}
	}
	Timer { id: off; interval: 900; onTriggered: if (reveal.item) reveal.item.flash = false }
	ColumnLayout {
		id: col
		x: SetUi.margin; y: 6; width: view.width - 2 * SetUi.margin
		spacing: 0
		SetHeader { visible: view.head !== null; icon: view.face ? view.face.icon : ""; tint: view.face ? view.face.tint : "#8e8e93"; title: Pages.title(view.page); text: view.head || "" }
		Loader {
			id: own
			Layout.fillWidth: true
			Layout.topMargin: view.head !== null ? SetUi.gap : 0
			visible: status === Loader.Ready
			Component.onCompleted: if (view.file) setSource(Qt.resolvedUrl(view.file), { win: view.win })
		}
		SetRows { Layout.fillWidth: true; win: view.win; page: view.page; find: view.find; follows: view.head !== null || view.file !== ""; onFound: i => view.show(i) }
	}
	// a thin scroll bar that shows only while the page moves
	Rectangle {
		parent: view
		readonly property real part: view.height / Math.max(1, view.contentHeight)
		visible: part < 1
		width: 7; radius: 3.5
		height: Math.max(36, view.height * part - 6)
		x: view.width - 10
		y: 3 + (view.height - 6 - height) * Math.max(0, Math.min(1, view.contentY / Math.max(1, view.contentHeight - view.height)))
		color: SetUi.dark ? Qt.rgba(1, 1, 1, 0.42) : Qt.rgba(0, 0, 0, 0.38)
		opacity: view.moving || view.flicking || still.running ? 1 : 0
		Behavior on opacity { NumberAnimation { duration: 220 } }
	}
	onContentYChanged: still.restart()
	Timer { id: still; interval: 700 }
}
