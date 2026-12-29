import QtQuick
import QtQuick.Layouts
import ".."

// A rounded card holding rows, with an optional heading above it and a note under it.
ColumnLayout {
	id: group
	default property alias rows: inner.data
	property string title: ""
	property string note: ""
	property bool atTop: false        // the first thing on the page: no space above
	Layout.fillWidth: true
	Layout.topMargin: atTop ? 0 : (title ? 23 + SetUi.gap : SetUi.gap)
	spacing: 0
	Text {
		visible: group.title.length > 0
		Layout.fillWidth: true
		Layout.bottomMargin: 8
		Layout.leftMargin: 2
		text: group.title; color: SetUi.text; wrapMode: Text.Wrap
		font { family: Theme.font; pixelSize: SetUi.heading; weight: Font.ExtraBold }
	}
	Rectangle {
		Layout.fillWidth: true
		implicitHeight: inner.implicitHeight
		radius: SetUi.radius
		color: SetUi.card
		border { width: 1; color: SetUi.cardLine }
		ColumnLayout { id: inner; anchors { left: parent.left; right: parent.right } spacing: 0 }
	}
	Text {
		visible: group.note.length > 0
		Layout.fillWidth: true
		Layout.topMargin: 8
		Layout.leftMargin: 2; Layout.rightMargin: 2
		text: group.note; color: SetUi.dim; wrapMode: Text.Wrap
		font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption }
	}
}
