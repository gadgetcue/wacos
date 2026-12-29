import QtQuick

// Text on the Island: white on black, the system font.
Text {
	property real size: 13
	property bool dim: false
	property bool bold: false
	color: dim ? Qt.rgba(1, 1, 1, 0.6) : "#ffffff"
	elide: Text.ElideRight
	textFormat: Text.PlainText   // titles, file names and copied text are shown as written, never as markup
	font { family: Theme.font; pixelSize: size; weight: bold ? Font.Bold : Font.Medium }
}
