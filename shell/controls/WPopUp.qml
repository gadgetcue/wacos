import QtQuick
import ".."

// A pop-up button: shows the chosen one of a list and opens the list over itself, with the chosen row on top of the
// button, as macOS does. options: [[value, label], ...]. The list is drawn inside the window the button is in.
//   plain: true   no capsule until the pointer is over it (the look inside grouped rows)
// Keys while open: Up / Down move, Return chooses, Escape closes.
Item {
	id: pu
	property var options: []
	property var value
	property bool plain: true
	property int maxWidth: 260
	signal picked(var v)

	readonly property int at: { for (let i = 0; i < options.length; i++) if (String(options[i][0]) === String(value)) return i; return -1 }
	readonly property string shown: at >= 0 ? String(options[at][1]) : (options.length === 0 ? "Not available" : value === undefined || value === null ? "" : String(value))
	readonly property bool open: veil.shown
	implicitWidth: Math.min(maxWidth, Math.max(64, label.implicitWidth + 46))
	implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43

	Rectangle {
		id: capsule
		anchors.fill: parent
		radius: height / 2
		readonly property bool lit: pu.options.length > 0 && (ma.containsMouse || pu.open)
		color: Theme.dark ? Qt.rgba(1, 1, 1, lit ? 0.157 : 0.086) : (lit ? "#eeeef2" : "#ffffff")
		border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.125) }
		opacity: !pu.plain || lit ? 1 : 0
		Behavior on opacity { NumberAnimation { duration: Theme.fast } }
	}
	Text {
		id: label
		x: 12; width: parent.width - 42
		anchors.verticalCenter: parent.verticalCenter
		horizontalAlignment: pu.plain && !capsule.lit ? Text.AlignRight : Text.AlignLeft
		text: pu.shown; elide: Text.ElideRight
		color: pu.plain && !capsule.lit ? Theme.text2 : Theme.text
		font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
	}
	Rectangle {   // the up-down chevrons in their small disc
		visible: pu.options.length > 0
		x: parent.width - 24; width: 20; height: 20; radius: 10
		anchors.verticalCenter: parent.verticalCenter
		color: Theme.dark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(0, 0, 0, 0.07)
		Ico { anchors.horizontalCenter: parent.horizontalCenter; y: 1.5; name: "caret"; size: 10; stroke: 3.2; rotation: 180; color: Theme.text }
		Ico { anchors.horizontalCenter: parent.horizontalCenter; y: 8.5; name: "caret"; size: 10; stroke: 3.2; color: Theme.text }
	}
	Rectangle { visible: pu.activeFocus && !pu.open; anchors { fill: parent; margins: -3 } radius: height / 2; color: "transparent"; border { width: 2; color: Qt.alpha(Theme.accent, 0.7) } }
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { pu.keyed = false; pu.open ? pu.close() : pu.show() } }
	property bool keyed: false      // opened from the keyboard: the button gets it back afterwards
	Keys.onSpacePressed: { keyed = true; show() }
	Keys.onDownPressed: { keyed = true; show() }

	function show() {
		if (options.length === 0) return
		let top = pu
		while (top.parent) top = top.parent
		veil.parent = top
		const p = pu.mapToItem(top, 0, 0)
		const w = Math.max(pu.width, Math.min(360, meter.widest + 54))
		const h = Math.min(options.length * 28 + 10, Math.max(66, top.height - 16))
		menu.width = w; menu.height = h
		menu.x = Math.max(8, Math.min(top.width - w - 8, p.x + pu.width - w))
		// the chosen row lies over the button
		const want = p.y + pu.height / 2 - (5 + Math.max(0, at) * 28 + 14)
		menu.y = Math.max(8, Math.min(top.height - h - 8, want))
		list.contentY = Math.max(0, Math.min(options.length * 28 - (h - 10), menu.y - want))
		veil.hover = Math.max(0, at)
		veil.shown = true
		veil.forceActiveFocus()
	}
	function close() { veil.shown = false; veil.focus = false; if (keyed) pu.forceActiveFocus() }
	function choose(i) { const v = options[i][0]; close(); if (String(v) !== String(value)) picked(v) }
	onVisibleChanged: if (!visible) veil.shown = false

	Item {
		id: meter
		visible: false
		property real widest: { let w = 0; for (let i = 0; i < sizes.count; i++) { const it = sizes.itemAt(i); if (it) w = Math.max(w, it.implicitWidth) } return w }
		Repeater { id: sizes; model: pu.options; Text { required property var modelData; text: modelData[1]; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } } }
	}

	Item {
		id: veil
		property bool shown: false
		visible: shown || menu.opacity > 0.01
		enabled: shown
		z: 1000
		anchors.fill: parent
		property int hover: 0
		Keys.onEscapePressed: pu.close()
		Keys.onUpPressed: { hover = Math.max(0, hover - 1); list.positionViewAtIndex(hover, ListView.Contain) }
		Keys.onDownPressed: { hover = Math.min(pu.options.length - 1, hover + 1); list.positionViewAtIndex(hover, ListView.Contain) }
		Keys.onReturnPressed: pu.choose(hover)
		Keys.onSpacePressed: pu.choose(hover)
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: pu.close(); onWheel: e => e.accepted = true }
		Rectangle {
			id: menu
			radius: 13
			color: Theme.dark ? Qt.rgba(0.165, 0.168, 0.185, 0.97) : Qt.rgba(0.975, 0.975, 0.985, 0.97)
			border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10) }
			opacity: veil.shown ? 1 : 0
			scale: veil.shown ? 1 : Theme.popScale
			Behavior on opacity { NumberAnimation { duration: veil.shown ? Theme.popOpen : Theme.popClose; easing.type: Easing.OutCubic } }
			Behavior on scale { NumberAnimation { duration: veil.shown ? Theme.popOpen : Theme.popClose; easing.type: Easing.OutCubic } }
			Repeater {   // soft shadow
				model: 4
				Rectangle {
					required property int index
					z: -1
					readonly property real g: (index + 1) * 2.4
					x: -g; y: -g + 4; width: menu.width + 2 * g; height: menu.height + 2 * g; radius: menu.radius + g
					color: Qt.rgba(0, 0, 0, Theme.dark ? 0.07 : 0.035)
				}
			}
			MouseArea { anchors.fill: parent }   // a press on the edge of the list does not close it
			ListView {
				id: list
				anchors { fill: parent; margins: 5 }
				clip: true
				boundsBehavior: Flickable.StopAtBounds
				model: pu.options
				delegate: Item {
					id: opt
					required property var modelData
					required property int index
					width: list.width; height: 28
					readonly property bool lit: veil.hover === index
					Rectangle { anchors.fill: parent; radius: 8; color: Theme.accent; visible: opt.lit }
					Ico { x: 7; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 13; stroke: 2.4; visible: opt.index === pu.at; color: opt.lit ? Theme.accentText : Theme.text }
					Text {
						x: 27; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter
						text: opt.modelData[1]; elide: Text.ElideRight
						color: opt.lit ? Theme.accentText : Theme.text
						font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
					}
					MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: veil.hover = opt.index; onEntered: veil.hover = opt.index; onClicked: pu.choose(opt.index) }
				}
			}
		}
	}
}
