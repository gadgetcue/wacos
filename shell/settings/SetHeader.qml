import QtQuick
import QtQuick.Layouts
import ".."

// The card at the top of a page: its icon, its name and what it is for.
Rectangle {
	id: head
	property string icon: ""
	property color tint: "#8e8e93"
	property string title: ""
	property string text: ""
	Layout.fillWidth: true
	implicitHeight: Math.max(154, 110 + about.implicitHeight + 18)
	radius: SetUi.radius
	color: SetUi.card
	border { width: 1; color: SetUi.cardLine }
	SetTile { anchors.horizontalCenter: parent.horizontalCenter; y: 14; icon: head.icon; tint: head.tint; size: 56 }
	Text { anchors.horizontalCenter: parent.horizontalCenter; y: 78; text: head.title; color: SetUi.text; font { family: Theme.font; pixelSize: 21; weight: Font.ExtraBold } }
	Text {
		id: about
		x: 40; y: 110; width: parent.width - 80
		horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
		text: head.text; color: SetUi.dim
		font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption }
	}
}
