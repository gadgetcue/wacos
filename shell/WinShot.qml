import "lib/Paths.js" as Paths
import QtQuick

// The picture of one window (see Thumbs.qml). Until there is one, nothing is drawn.
Item {
	id: root
	property string winId: ""
	readonly property bool ready: a.status === Image.Ready || b.status === Image.Ready
	// Two images take turns, so the old picture stays up while the new one loads.
	property bool flip: false
	function load() {
		if (!winId) return
		const img = flip ? a : b
		img.source = ""
		img.source = Paths.url(Thumbs.file(winId))
	}
	onWinIdChanged: { a.source = ""; b.source = ""; load() }
	Component.onCompleted: load()
	Connections { target: Thumbs; function onStampChanged() { root.load() } }
	Image { id: a; anchors.fill: parent; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: root.flip; onStatusChanged: if (status === Image.Ready && !root.flip) root.flip = true }
	Image { id: b; anchors.fill: parent; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: !root.flip; onStatusChanged: if (status === Image.Ready && root.flip) root.flip = false }
}
