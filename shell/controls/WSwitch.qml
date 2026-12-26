import QtQuick
import ".."

// The one on/off switch of WacOS, after macOS 27: a wide capsule with a long white knob. While the knob is held or
// travelling it swells into a clear glass lens that shows the track magnified. A press flips it on release; holding
// and sliding carries the knob across. Space flips it from the keyboard.
//   style "golden": 40 x 18 track in the accent colour      style "tahoe": 38 x 22 track in green
Item {
	id: sw
	property bool on: false
	property string style: Prefs.opt("settings-style", "golden") === "tahoe" ? "tahoe" : "golden"
	property color tint: golden ? Theme.accent : (Theme.dark ? "#30d158" : "#34c759")
	signal toggled(bool value)

	readonly property bool golden: style !== "tahoe"
	readonly property real tw: golden ? 40 : 38
	readonly property real th: golden ? 18 : 22
	readonly property real kw: golden ? 24 : 25.65
	readonly property real kh: golden ? 14 : 18.33
	readonly property real inset: (th - kh) / 2
	// Sized as the track; the lens swells a few pixels past it while the knob is held.
	implicitWidth: tw
	implicitHeight: 22
	width: implicitWidth; height: implicitHeight
	activeFocusOnTab: true
	opacity: enabled ? 1 : 0.43

	// ---------- motion: a spring with a small overshoot (MacDock: omega 18, damping 0.72) ----------
	property real pos: on ? 1 : 0
	property real vel: 0
	property real lens: 0
	property bool held: false
	property bool slid: false      // the pointer moved far enough to carry the knob
	property bool slideOn: false
	readonly property real target: held && slid ? (slideOn ? 1 : 0) : (on ? 1 : 0)
	onTargetChanged: wake()
	onHeldChanged: wake()
	function wake() {
		if (!Theme.motion || !ready) { pos = target; vel = 0; lens = 0; return }
		spring.start()
	}
	// A value that arrives while the page is still opening is shown at once, without the knob travelling.
	property bool ready: false
	Timer { interval: 400; running: true; onTriggered: sw.ready = true }
	Component.onCompleted: pos = target
	FrameAnimation {
		id: spring
		onTriggered: {
			const to = sw.target
			let left = Math.min(0.05, frameTime), p = sw.pos, v = sw.vel
			while (left > 0) {
				const h = Math.min(0.004, left)
				v += (-324 * (p - to) - 25.92 * v) * h
				p += v * h
				left -= h
			}
			// the knob is glass while it travels or is held: it swells quickly and settles back more slowly
			const want = sw.held || Math.abs(p - to) > 0.12 ? 1 : 0
			let l = sw.lens + (want - sw.lens) * (1 - Math.exp(-(want > sw.lens ? 32 : 11) * Math.min(0.05, frameTime)))
			if (Math.abs(want - l) < 0.02) l = want
			if (Math.abs(p - to) < 0.003 && Math.abs(v) < 0.02 && l === want && !sw.held) { p = to; v = 0; l = 0; stop() }
			sw.pos = p; sw.vel = v; sw.lens = l
		}
	}

	// ---------- look ----------
	readonly property color offColor: golden ? (Theme.dark ? "#3c3c3e" : "#d6d6d9") : (Theme.dark ? Qt.rgba(0.47, 0.47, 0.5, 0.32) : Qt.rgba(0.47, 0.47, 0.5, 0.16))
	readonly property real t: Math.max(0, Math.min(1, pos))
	readonly property color fill: Qt.rgba(offColor.r + (tint.r - offColor.r) * t, offColor.g + (tint.g - offColor.g) * t, offColor.b + (tint.b - offColor.b) * t, offColor.a + (1 - offColor.a) * t)
	function mix(a, b, k, alpha) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, alpha) }

	Rectangle {
		id: track
		x: 0; y: (sw.height - sw.th) / 2; width: sw.tw; height: sw.th; radius: height / 2
		color: sw.fill
	}
	Rectangle {   // keyboard focus ring
		visible: sw.activeFocus
		anchors { fill: track; margins: -3 }
		radius: height / 2; color: "transparent"
		border { width: 2; color: Qt.alpha(Theme.accent, 0.7) }
	}
	Item {
		id: knob
		readonly property real swell: Math.max(0, Math.min(1, sw.lens))
		readonly property real travel: sw.golden ? Math.max(-0.06, Math.min(1.06, sw.pos)) : Math.max(-0.2, Math.min(1.2, sw.pos))
		readonly property real restX: track.x + sw.inset + (sw.tw - 2 * sw.inset - sw.kw) * travel
		width: sw.kw + (Math.max(sw.kw, sw.tw) - sw.kw) * swell
		height: sw.kh + (sw.th * 1.37 - sw.kh) * swell
		x: restX + (sw.kw - width) / 2
		y: track.y + (sw.th - height) / 2
		Rectangle { x: -0.5; y: 1.5 + knob.swell; width: parent.width + 1; height: parent.height; radius: height / 2; color: Qt.rgba(0, 0, 0, (34 + 36 * knob.swell) / 255) }
		Item {   // the glass lens
			anchors.fill: parent
			visible: knob.swell > 0.001
			Rectangle { anchors.fill: parent; radius: height / 2; color: sw.mix(Theme.dark ? Qt.rgba(0.149, 0.149, 0.157, 1) : Qt.rgba(0.933, 0.933, 0.945, 1), sw.fill, Theme.dark ? 0.16 : 0.3, 1) }
			Rectangle {   // the track seen through the glass: magnified, with a soft edge
				id: mag
				width: parent.width - parent.height * 0.26; height: parent.height * 0.6; radius: height / 2
				x: Math.max(1, Math.min(parent.width - width - 1, (parent.width - width) / 2 - (knob.x + knob.width / 2 - (track.x + sw.tw / 2)) * 0.85))
				y: (parent.height - height) / 2
				color: Qt.alpha(sw.fill, 1)
				Rectangle { anchors { fill: parent; margins: -0.9 } radius: height / 2; color: Qt.alpha(sw.fill, 0.35); z: -1 }
			}
			Repeater {   // the dark bands where the rim bends the surroundings in
				model: 2
				Rectangle {
					required property int index
					width: knob.width - knob.height * 0.5; height: knob.height * 0.15; radius: height / 2
					visible: width > height
					x: (knob.width - width) / 2
					y: index === 0 ? knob.height * 0.04 : knob.height - knob.height * 0.04 - height
					color: Qt.rgba(0, 0, 0, (Theme.dark ? 150 : 45) / 255)
				}
			}
			Rectangle { anchors { fill: parent; margins: 0.5 } radius: height / 2; color: "transparent"; border { width: 1; color: sw.mix(sw.fill, Qt.rgba(1, 1, 1, 1), 0.35, 220 / 255) } }
		}
		Rectangle {   // white at rest
			anchors.fill: parent
			radius: height / 2
			opacity: (1 - knob.swell) * (1 - knob.swell)
			visible: opacity > 0.004
			gradient: Gradient { GradientStop { position: 0; color: "#ffffff" } GradientStop { position: 1; color: "#ececf1" } }
			border { width: 0.5; color: Qt.rgba(0, 0, 0, 0.1) }
		}
	}

	MouseArea {
		anchors { fill: parent; margins: -6 }
		cursorShape: Qt.PointingHandCursor
		property real downX: 0
		onPressed: e => { sw.ready = true; downX = e.x; sw.slid = false; sw.held = true; }
		onPositionChanged: e => {
			if (!sw.held) return
			if (Math.abs(e.x - downX) > 4) sw.slid = true
			if (sw.slid) sw.slideOn = e.x > width / 2
		}
		onReleased: {
			const next = sw.slid ? sw.slideOn : !sw.on
			sw.held = false; sw.slid = false
			if (next !== sw.on) sw.toggled(next)
		}
		onCanceled: { sw.held = false; sw.slid = false }
	}
	Keys.onSpacePressed: sw.toggled(!sw.on)
}
