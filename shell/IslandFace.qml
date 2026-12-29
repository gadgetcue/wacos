import QtQuick

// One of the Island's faces, laid out once at its full size and revealed by the moving shape, as MacDock draws
// it: it fades in with the square of how far the shape has opened, pop-ups also swelling into place; on closing
// it stays where it was and fades inside the shrinking shape.
Item {
	id: face
	property bool lit: false
	property real shapeW: 0
	property real shapeH: 0
	property real naturalWidth: 100
	property real naturalHeight: 24
	property real idleW: 92
	property real idleH: 22
	property bool swell: true                 // pop-ups grow from 85% with the shape; the opened Island does not
	property bool closing: false              // the shape is on its way back to the pill
	readonly property real grow: Math.max(0, Math.min(1, (shapeW - idleW) / Math.max(1, naturalWidth - idleW)))
	readonly property real stay: Math.max(0, Math.min(1, ((shapeH - idleH) / Math.max(1, naturalHeight - idleH) - 0.2) / 0.75))
	anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
	width: naturalWidth; height: naturalHeight
	scale: swell ? 0.85 + 0.15 * (lit ? grow : 1) : 1
	// A short timed fade as well, for one face taking another's place at the same size.
	property real fade: lit ? 1 : 0
	Behavior on fade { NumberAnimation { duration: !Theme.motion || face.closing ? 0 : face.lit ? 80 : 140 } }
	opacity: !Theme.motion ? (lit ? 1 : 0) : lit ? Math.min(fade, grow * grow) : closing ? stay * stay : fade
	visible: opacity > 0.01
	// whether to keep the contents loaded: while shown, and long enough after to have faded out
	readonly property bool alive: lit || linger.running
	onLitChanged: if (!lit) linger.restart()
	property Timer linger: Timer { interval: 600 }
}
