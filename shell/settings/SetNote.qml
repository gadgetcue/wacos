import QtQuick
import QtQuick.Layouts
import ".."

// Small grey text under or above a card.
Text {
	Layout.fillWidth: true
	Layout.topMargin: 8
	Layout.leftMargin: 2
	Layout.rightMargin: 2
	wrapMode: Text.Wrap
	color: SetUi.dim
	font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption }
}
