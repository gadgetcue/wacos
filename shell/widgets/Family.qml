import QtQuick

// What every widget family file starts from: the widget's kind, size and data, and the Face that hosts it.
// A family holds one Component per kind (and per large view) and shows the one asked for.
Item {
	id: fam
	property string type: ""
	property int size: 0
	property string conf: ""
	property bool detail: false
	property var host: null
	// The layout to draw: a kind without a large view is shown as its large tile.
	readonly property int sz: detail && views[type] === undefined ? 2 : size
	property var tiles: ({})        // kind -> Component for the tile
	property var views: ({})        // kind -> Component for the large view; without one the tile is shown enlarged
	function save(d) { if (host) host.edited(d) }
	function close() { if (host) host.closeRequested() }
	readonly property bool hasView: views[type] !== undefined
	Loader {
		// the tile, or the large view
		visible: !fam.detail || fam.hasView
		anchors.fill: parent
		sourceComponent: fam.detail ? (fam.views[fam.type] || null) : (fam.tiles[fam.type] || null)
	}
	// A kind without a large view of its own: the large tile, 1.35 times its size, as MacDock's "Scaled".
	Item {
		visible: fam.detail && !fam.hasView
		x: (fam.width - 344 * 1.35) / 2; y: 60
		width: 344; height: 344; scale: 1.35; transformOrigin: Item.TopLeft
		Loader { id: scaled; anchors.fill: parent; active: fam.detail && !fam.hasView; sourceComponent: fam.tiles[fam.type] || null; property bool big: true }
	}
}
