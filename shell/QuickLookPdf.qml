import "lib/Paths.js" as Paths
import QtQuick
import QtQuick.Pdf

// A PDF in Quick Look: every page in one scrolling column, fitted to the panel's width.
Item {
	id: root
	property string file: ""
	readonly property int pages: doc.pageCount
	PdfDocument { id: doc; source: root.file ? Paths.url(root.file) : "" }
	PdfMultiPageView {
		id: view
		anchors.fill: parent
		document: doc
		Component.onCompleted: scaleToWidth(width, height)
		onWidthChanged: scaleToWidth(width, height)
	}
}
