import QtQuick

// A damped spring stepped once per display frame, as in MacDock: it keeps its speed when the target moves,
// so a change of mind half-way never restarts or jumps. zeta 1 = no bounce.
QtObject {
	id: s
	property real value: 0
	property real target: 0
	property real velocity: 0
	property real omega: 22
	property real zeta: 1.0
	property real rest: 0.25                 // closer than this and nearly still: done
	property real floor: -1e9                // a bounce never takes the value below this
	readonly property bool moving: frame.running

	function snap(v) { velocity = 0; value = v; frame.running = false }
	function kick(v) { velocity += v; frame.running = true }
	onTargetChanged: {
		if (!Theme.motion) { velocity = 0; value = target; return }
		if (Math.abs(target - value) > 0.001) frame.running = true
	}

	function step(dt) {
		const n = Math.max(1, Math.ceil(dt / 0.004)), h = dt / n
		let x = value, v = velocity
		for (let i = 0; i < n; i++) {
			v += (-omega * omega * (x - target) - 2 * zeta * omega * v) * h
			x += v * h
			if (x < floor) { x = floor; if (v < 0) v = 0 }
		}
		if (Math.abs(x - target) < rest && Math.abs(v) < rest * 12) { x = target; v = 0; frame.running = false }
		velocity = v; value = x
	}

	property FrameAnimation frame: FrameAnimation {
		running: false
		onTriggered: s.step(Math.max(0.001, Math.min(0.05, frameTime)))
	}
}
