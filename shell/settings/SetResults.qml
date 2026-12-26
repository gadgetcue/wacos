import QtQuick
import QtQuick.Layouts
import ".."
import "../lib/SettingsPages.js" as Pages

// What the search field found: every option whose name or description matches, under the page it is on.
Flickable {
	id: view
	property var win
	property string query: ""
	readonly property var hits: Pages.search(query)
	contentHeight: col.implicitHeight + 22
	clip: true
	boundsBehavior: Flickable.StopAtBounds
	ColumnLayout {
		id: col
		x: SetUi.margin; y: 6; width: view.width - 2 * SetUi.margin
		spacing: 0
		Repeater {
			model: view.hits
			SetGroup {
				id: grp
				required property var modelData
				required property int index
				title: modelData.name; atTop: index === 0
				Repeater {
					model: grp.modelData.rows
					SetRow {
						required property var modelData
						required property int index
						readonly property var face: Pages.face(grp.modelData.page)
						first: index === 0; go: true
						icon: face ? face.icon : ""; tint: face ? face.tint : "#8e8e93"
						label: modelData.label; detail: modelData.detail || ""
						onClicked: view.win.reveal(grp.modelData.page, modelData.label)
					}
				}
			}
		}
		Text {
			visible: view.hits.length === 0
			Layout.fillWidth: true; Layout.topMargin: 120
			horizontalAlignment: Text.AlignHCenter
			text: "No results for “" + view.query + "”"; color: SetUi.dim
			elide: Text.ElideRight
			font { family: Theme.font; pixelSize: 17; weight: Font.DemiBold }
		}
	}
}
