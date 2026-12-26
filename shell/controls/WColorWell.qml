import QtQuick
import ".."

// A colour well: a small swatch that opens a picker with a shade field, a hue strip and the colour's number.
Item {
	id: well
	property color value: "#3b8dff"
	property bool rainbow: false       // shown as the "any colour" dot of a row of colours
	property bool lit: false           // this colour is the chosen one
	property real size: 18
	signal picked(string value)
	implicitWidth: size; implicitHeight: size
	width: size; height: size
	activeFocusOnTab: true
	Keys.onSpacePressed: show()

	Canvas {
		visible: well.rainbow && !well.lit
		anchors.fill: parent
		onPaint: {
			const c = getContext("2d"), r = width / 2, g = c.createConicalGradient(r, r, 0)
			for (let i = 0; i <= 6; i++) g.addColorStop(i / 6, Qt.hsva((i / 6) % 1, 0.75, 1, 1))
			c.fillStyle = g; c.beginPath(); c.arc(r, r, r, 0, 2 * Math.PI); c.fill()
		}
	}
	Rectangle { visible: !well.rainbow || well.lit; anchors.fill: parent; radius: width / 2; color: well.value; border { width: 1; color: Qt.rgba(0, 0, 0, 0.12) } }
	Rectangle { visible: well.lit; anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: "#ffffff" }
	Rectangle { visible: well.activeFocus; anchors { fill: parent; margins: -3 } radius: width / 2; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, 0.7) } }
	MouseArea { anchors { fill: parent; margins: -4 } onClicked: well.show() }

	property real h: 0
	property real s: 1
	property real v: 1
	readonly property color now: Qt.hsva(h, s, v, 1)
	function hex(c) { return "#" + [c.r, c.g, c.b].map(n => Math.round(n * 255).toString(16).padStart(2, "0")).join("") }
	function show() {
		let top = well
		while (top.parent) top = top.parent
		h = Math.max(0, value.hsvHue); s = value.hsvSaturation; v = value.hsvValue
		number.text = hex(value)
		veil.parent = top
		const p = well.mapToItem(top, 0, 0)
		card.x = Math.max(8, Math.min(top.width - card.width - 8, p.x + size / 2 - card.width / 2))
		card.y = p.y + size + 8 + card.height < top.height ? p.y + size + 8 : p.y - card.height - 8
		veil.shown = true
		veil.forceActiveFocus()
	}
	function set(nh, ns, nv) { h = nh; s = ns; v = nv; number.text = hex(now); picked(hex(now)) }
	onVisibleChanged: if (!visible) veil.shown = false

	Item {
		id: veil
		property bool shown: false
		visible: shown || card.opacity > 0.01
		enabled: shown
		anchors.fill: parent; z: 1000
		Keys.onEscapePressed: shown = false
		MouseArea { anchors.fill: parent; onPressed: veil.shown = false; onWheel: e => e.accepted = true }
		Rectangle {
			id: card
			width: 236; height: 232; radius: 16
			color: Theme.dark ? Qt.rgba(0.165, 0.168, 0.185, 0.98) : Qt.rgba(0.975, 0.975, 0.985, 0.98)
			border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.12) }
			opacity: veil.shown ? 1 : 0; scale: veil.shown ? 1 : Theme.popScale
			Behavior on opacity { NumberAnimation { duration: veil.shown ? Theme.popOpen : Theme.popClose; easing.type: Easing.OutCubic } }
			Behavior on scale { NumberAnimation { duration: veil.shown ? Theme.popOpen : Theme.popClose; easing.type: Easing.OutCubic } }
			MouseArea { anchors.fill: parent }
			Rectangle {   // left to right: more colour; top to bottom: darker
				id: field
				x: 12; y: 12; width: 212; height: 130; radius: 8
				gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: Qt.hsva(well.h, 1, 1, 1) } }
				Rectangle { anchors.fill: parent; radius: 8; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "#000000" } } }
				Rectangle { x: well.s * parent.width - 8; y: (1 - well.v) * parent.height - 8; width: 16; height: 16; radius: 8; color: well.now; border { width: 2; color: "#ffffff" } }
				MouseArea {
					anchors.fill: parent; preventStealing: true
					function at(e) { well.set(well.h, Math.max(0, Math.min(1, e.x / width)), Math.max(0, Math.min(1, 1 - e.y / height))) }
					onPressed: e => at(e); onPositionChanged: e => at(e)
				}
			}
			Rectangle {
				id: strip
				x: 12; y: 154; width: 212; height: 14; radius: 7
				gradient: Gradient {
					orientation: Gradient.Horizontal
					GradientStop { position: 0; color: "#ff0000" } GradientStop { position: 0.167; color: "#ffff00" } GradientStop { position: 0.333; color: "#00ff00" }
					GradientStop { position: 0.5; color: "#00ffff" } GradientStop { position: 0.667; color: "#0000ff" } GradientStop { position: 0.833; color: "#ff00ff" } GradientStop { position: 1; color: "#ff0000" }
				}
				Rectangle { x: well.h * (parent.width - 16); y: -1; width: 16; height: 16; radius: 8; color: Qt.hsva(well.h, 1, 1, 1); border { width: 2; color: "#ffffff" } }
				MouseArea { anchors { fill: parent; margins: -4 } preventStealing: true; function at(e) { well.set(Math.max(0, Math.min(0.999, (e.x - 4) / strip.width)), well.s, well.v) } onPressed: e => at(e); onPositionChanged: e => at(e) }
			}
			Rectangle { x: 12; y: 186; width: 32; height: 32; radius: 8; color: well.now; border { width: 1; color: Qt.rgba(0, 0, 0, 0.15) } }
			WField {
				id: number
				x: 56; y: 188; width: 168
				onEdited: if (/^#?[0-9a-f]{6}$/i.test(text)) { const c = Qt.color(text[0] === "#" ? text : "#" + text); well.h = Math.max(0, c.hsvHue); well.s = c.hsvSaturation; well.v = c.hsvValue; well.picked(well.hex(c)) }
			}
		}
	}
}
