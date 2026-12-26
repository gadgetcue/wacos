import QtQuick
import ".."

// Wrapped text that fills its box and ends in an ellipsis.
Text {
	property real px: 13
	property bool bold: false
	color: WidgetStore.ink
	wrapMode: Text.Wrap
	elide: Text.ElideRight
	maximumLineCount: Math.max(1, Math.floor(height / (px * 1.28)))
	lineHeight: 1.08
	font { family: Theme.font; pixelSize: Math.max(1, px); weight: bold ? Font.DemiBold : Font.Normal }
}
