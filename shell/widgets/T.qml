import QtQuick
import ".."

// One line of text in a box, as MacDock's widgets draw it: size in pixels, regular or bold, near, centre or far.
Text {
	property real px: 13
	property bool bold: false
	property int align: 0 // 0 near, 1 centre, 2 far
	color: WidgetStore.ink
	elide: Text.ElideRight
	verticalAlignment: Text.AlignVCenter
	horizontalAlignment: align === 1 ? Text.AlignHCenter : align === 2 ? Text.AlignRight : Text.AlignLeft
	font { family: Theme.font; pixelSize: Math.max(1, px); weight: bold ? Font.DemiBold : Font.Normal }
	renderType: Text.NativeRendering
}
