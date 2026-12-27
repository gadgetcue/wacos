import QtQuick
import "settings"

// The name of a group of sidebar rows.
Text {
	width: parent ? parent.width : 0
	leftPadding: (SetUi.golden ? 10 : 16) + 8; rightPadding: leftPadding
	topPadding: 14; bottomPadding: 5
	elide: Text.ElideRight
	color: SetUi.dim
	font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
}
