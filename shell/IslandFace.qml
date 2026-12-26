import QtQuick

// One of the Island's faces: drawn once at its full size, then only scaled to the moving shape and faded
// (200 ms in, 140 ms out), so nothing is cut off or pops in while the shape morphs.
Item {
	id: face
	property bool lit: false
	property real shapeW: 0
	property real shapeH: 0
	property real naturalWidth: 100
	property real naturalHeight: 24
	anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
	width: naturalWidth; height: naturalHeight
	scale: Math.min(1, shapeW / Math.max(1, naturalWidth), shapeH / Math.max(1, naturalHeight))
	transformOrigin: Item.Top
	opacity: lit ? 1 : 0
	visible: opacity > 0.01
	Behavior on opacity { NumberAnimation { duration: !Theme.motion ? 0 : face.lit ? 200 : 140; easing.type: Easing.OutQuad } }
}
