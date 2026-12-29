import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "lib/WebScripts.js" as Scripts

// Picture in Picture: a small window that floats above every other window and shows one tab's video.
// The tab's own page is moved in here, so any site's video works and it keeps playing where it was.
// Drag it anywhere; it settles in the nearest corner. Scroll over it to make it larger or smaller.
PanelWindow {
	id: pip
	property var page: null            // the WebPage whose video is showing
	property real ratio: 16 / 9
	property real boxW: 400
	property bool paused: false
	property real at: 0                // seconds played
	property real length: 0
	property int corner: 3             // 0 top left, 1 top right, 2 bottom left, 3 bottom right
	readonly property int gap: 18

	visible: page !== null
	anchors { top: true; bottom: true; left: true; right: true }
	exclusionMode: ExclusionMode.Ignore
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-web-pip"
	WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
	mask: Region { item: box }

	function begin(p, info) {
		page = p
		ratio = Math.max(0.4, Math.min(3, info.w / info.h))
		paused = !!info.paused
		p.inPip = true
		p.view.parent = holder
		settle(false)
	}
	function end() {
		const p = page
		if (!p) return
		page = null
		p.run(Scripts.pipStop)
		p.view.parent = p
		p.inPip = false
	}
	function spot(c) { return Qt.point(c % 2 === 0 ? gap : width - box.width - gap, c < 2 ? gap + 34 : height - box.height - gap - 80) }
	function settle(smooth) { glide.enabled = smooth; const s = spot(corner); box.x = s.x; box.y = s.y }
	onWidthChanged: settle(false)
	onHeightChanged: settle(false)
	function clock(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + s % 60 }

	Timer {
		interval: 500; repeat: true; running: pip.page !== null
		onTriggered: pip.page.run(Scripts.pipState, s => { if (!s) { if (pip.page) pip.end(); return } pip.paused = s.paused; pip.at = s.t; pip.length = isFinite(s.d) ? s.d : 0 })
	}

	Item {
		id: box
		width: pip.boxW; height: Math.round(pip.boxW / pip.ratio)
		Behavior on x { id: glide; NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		Behavior on y { enabled: glide.enabled; NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
		RectangularShadow { anchors.fill: parent; radius: 16; blur: 34; offset: Qt.vector2d(0, 10); color: Qt.rgba(0, 0, 0, 0.5) }
		Rectangle {
			id: holder
			anchors.fill: parent; radius: 16; color: "#000000"
			layer.enabled: true
			layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
		}
		Rectangle { id: shape; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }

		// everything the pointer does here belongs to the small window, not to the page inside it
		MouseArea {
			id: hand
			anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton
			property point from
			property bool moved: false
			onPressed: m => { from = Qt.point(m.x, m.y); moved = false; glide.enabled = false }
			onPositionChanged: m => {
				if (!pressed) return
				if (Math.abs(m.x - from.x) + Math.abs(m.y - from.y) > 3) moved = true
				if (!moved) return
				box.x = Math.max(0, Math.min(pip.width - box.width, box.x + m.x - from.x))
				box.y = Math.max(0, Math.min(pip.height - box.height, box.y + m.y - from.y))
			}
			onReleased: {
				if (!moved) return
				pip.corner = (box.x + box.width / 2 > pip.width / 2 ? 1 : 0) + (box.y + box.height / 2 > pip.height / 2 ? 2 : 0)
				pip.settle(true)
			}
			onDoubleClicked: pip.end()
			onWheel: w => {
				const cx = box.x + box.width / 2 > pip.width / 2, cy = box.y + box.height / 2 > pip.height / 2, was = Qt.size(box.width, box.height)
				pip.boxW = Math.max(240, Math.min(Math.min(900, pip.width - 2 * pip.gap), pip.boxW + (w.angleDelta.y > 0 ? 40 : -40)))
				glide.enabled = false
				if (cx) box.x -= box.width - was.width
				if (cy) box.y -= box.height - was.height
			}
		}
		// controls show while the pointer is over the window
		Item {
			anchors.fill: parent
			opacity: hand.containsMouse || closeBtn.hovered || backBtn.hovered || playBtn.hovered || rewBtn.hovered || fwdBtn.hovered ? 1 : 0
			visible: opacity > 0
			Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(0, 0, 0, 0.32) }
			component Knob: Rectangle {
				id: k
				property string icon
				property real glyph: 15
				readonly property alias hovered: kma.containsMouse
				signal clicked()
				width: 32; height: 32; radius: 16; color: kma.containsMouse ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(1, 1, 1, 0.2)
				scale: kma.pressed ? 0.94 : 1
				Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
				Ico { anchors.centerIn: parent; name: k.icon; size: k.glyph; color: "#ffffff"; filled: k.icon === "playfill" || k.icon === "pausefill" }
				MouseArea { id: kma; anchors.fill: parent; hoverEnabled: true; onClicked: k.clicked() }
			}
			Knob { id: closeBtn; x: 10; y: 10; icon: "x"; glyph: 12; onClicked: { const p = pip.page; if (!pip.paused) p.run(Scripts.pipToggle); pip.end() } }
			Knob { id: backBtn; anchors { right: parent.right; rightMargin: 10 } y: 10; icon: "pipback"; glyph: 17; onClicked: pip.end() }
			Row {
				anchors.centerIn: parent; spacing: 14
				Knob { id: rewBtn; anchors.verticalCenter: parent.verticalCenter; icon: "rew"; onClicked: pip.page.run(Scripts.pipSeek(-10)) }
				Knob { id: playBtn; width: 46; height: 46; radius: 23; glyph: 20; icon: pip.paused ? "playfill" : "pausefill"; onClicked: pip.page.run(Scripts.pipToggle, p => { if (p !== null) pip.paused = p }) }
				Knob { id: fwdBtn; anchors.verticalCenter: parent.verticalCenter; icon: "ffwd"; onClicked: pip.page.run(Scripts.pipSeek(10)) }
			}
			Text { x: 14; anchors { bottom: parent.bottom; bottomMargin: 16 } visible: pip.length > 0; text: pip.clock(pip.at); color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
			Text { anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 16 } visible: pip.length > 0; text: pip.clock(pip.length); color: "#ffffff"; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
			Rectangle {
				visible: pip.length > 0
				x: 14; width: parent.width - 28; height: 3; radius: 1.5; anchors { bottom: parent.bottom; bottomMargin: 9 } color: Qt.rgba(1, 1, 1, 0.3)
				Rectangle { height: 3; radius: 1.5; color: "#ffffff"; width: parent.width * (pip.length > 0 ? Math.min(1, pip.at / pip.length) : 0) }
			}
		}
	}
}
