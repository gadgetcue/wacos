import QtQuick
import QtQuick.Layouts
import ".."

// One row of a card: label (with an optional icon tile and a second line), and on the right a grey value and any
// control put inside it. go: true makes the whole row a link with a chevron that fires clicked().
Item {
	id: row
	property string label: ""
	property string detail: ""
	property string value: ""
	property string icon: ""
	property color tint: "#8e8e93"
	property bool first: false
	property bool go: false
	property bool chosen: false          // a tick, for the picked one of a list
	property bool flash: false           // lit for a moment when a search result leads here
	signal clicked()
	default property alias control: slot.data
	readonly property int lead: icon ? 50 : 14
	Layout.fillWidth: true
	implicitHeight: Math.max(SetUi.rowH, labels.implicitHeight + (detail ? 17 : 22))
	Rectangle { visible: !row.first; anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: row.lead; rightMargin: 14 } height: 1; color: SetUi.rowLine }
	Rectangle {   // hover light of a row that can be pressed
		anchors { fill: parent; leftMargin: 4.5; rightMargin: 4.5; topMargin: 3.5; bottomMargin: 3.5 }
		radius: 9
		color: SetUi.hover
		opacity: hit.pressed ? 1.6 : hit.containsMouse ? 1 : 0
		visible: row.go
		Behavior on opacity { NumberAnimation { duration: Theme.fast } }
	}
	Rectangle {
		anchors { fill: parent; leftMargin: 4.5; rightMargin: 4.5; topMargin: 3.5; bottomMargin: 3.5 }
		radius: 9; color: Qt.alpha(Theme.accent, 0.35)
		opacity: row.flash ? 1 : 0
		Behavior on opacity { NumberAnimation { duration: row.flash ? 120 : 500 } }
	}
	MouseArea { id: hit; anchors.fill: parent; enabled: row.go; hoverEnabled: true; onClicked: row.clicked() }
	SetTile { visible: row.icon.length > 0; x: 14; anchors.verticalCenter: parent.verticalCenter; icon: row.icon; tint: row.tint; size: 24 }
	Column {
		id: labels
		anchors { left: parent.left; leftMargin: row.lead; right: slot.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
		spacing: 2
		Text { width: parent.width; text: row.label; color: SetUi.text; wrapMode: Text.Wrap; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.body } }
		Text { width: parent.width; visible: row.detail.length > 0; text: row.detail; color: SetUi.dim; wrapMode: Text.Wrap; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption } }
	}
	Row {
		id: slot
		anchors { right: end.left; verticalCenter: parent.verticalCenter }
		spacing: 8
		Text {
			visible: row.value.length > 0
			anchors.verticalCenter: parent ? parent.verticalCenter : undefined
			width: Math.min(implicitWidth, row.width * 0.6)
			text: row.value; color: SetUi.dim; horizontalAlignment: Text.AlignRight; wrapMode: Text.Wrap
			font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.body }
		}
	}
	Item {
		id: end
		anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
		width: row.go ? 18 : row.chosen ? 24 : 0; height: 16
		Ico { visible: row.go; anchors { right: parent.right; rightMargin: -2; verticalCenter: parent.verticalCenter } name: "chevron"; size: 14; stroke: 2.4; color: SetUi.chevron }
		Ico { visible: row.chosen && !row.go; anchors { right: parent.right; verticalCenter: parent.verticalCenter } name: "check"; size: 17; stroke: 2.6; color: Theme.accent }
	}
}
