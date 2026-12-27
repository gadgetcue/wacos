import QtQuick

// The soft shadow under a floating glass tile, as in MacDock (CcShadow.cs): six faint rings
// that widen downwards. Rings only, so nothing is painted over the glass itself.
// Place it before the tile and point "tile" at it.
Item {
	id: shadow
	required property Item tile
	property real radius: tile.radius
	property int strength: 4      // alpha of one ring, out of 255
	property int rings: 6
	property real spread: 1.2     // how far each ring reaches past the one before
	property real drop: 1.1       // how far each ring sits below the one before
	x: tile.x
	y: tile.y
	width: tile.width
	height: tile.height
	visible: tile.visible
	opacity: tile.opacity
	Repeater {
		model: shadow.rings
		Rectangle {
			required property int index
			readonly property real grow: (index + 1) * shadow.spread
			x: -grow
			y: -grow + (index + 1) * shadow.drop
			width: shadow.width + 2 * grow
			height: shadow.height + 2 * grow
			radius: shadow.radius + grow
			color: "transparent"
			border.width: grow
			border.color: Qt.rgba(0, 0, 0, shadow.strength / 255)
		}
	}
}
