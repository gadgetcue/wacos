import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// The screen saver: starts after the chosen idle time and covers every display (or only the first). Any key, click,
// wheel or pointer movement ends it; StandBy is used with the pointer, so there only Esc, other keys or a right click do.
Scope {
	// `qs ipc call saver start drift` starts one by hand; an empty style means the chosen one.
	IpcHandler {
		target: "saver"
		function start(style: string): void { Saver.start(true, style) }
		function stop(): void { Saver.stop() }
	}
	IdleMonitor {
		enabled: Saver.enabled
		timeout: Saver.minutes * 60
		respectInhibitors: true   // a playing video or a call keeps the display for itself
		onIsIdleChanged: {
			if (isIdle) { if (Saver.busy === "") Saver.start(false); else console.info("screen saver waiting:", Saver.busy) }
			else if (Saver.showing && !Saver.preview && Saver.showStyle !== "standby") Saver.stop()
		}
	}
	Variants {
		model: Saver.showing ? (Saver.allScreens ? Quickshell.screens : Quickshell.screens.slice(0, 1)) : []
		PanelWindow {
			id: win
			required property var modelData
			screen: modelData
			anchors { top: true; bottom: true; left: true; right: true }
			exclusionMode: ExclusionMode.Ignore
			WlrLayershell.layer: WlrLayer.Overlay
			WlrLayershell.namespace: "wacos-screensaver"
			WlrLayershell.keyboardFocus: first ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
			color: "transparent"
			readonly property bool first: Quickshell.screens.length === 0 || Quickshell.screens[0] === modelData
			readonly property bool standby: Saver.showStyle === "standby"

			Item {
				id: stage
				anchors.fill: parent
				focus: true
				// Fades in over the desktop, and out again, so the change is never a jump.
				opacity: 0
				Component.onCompleted: { appear.start(); forceActiveFocus() }
				NumberAnimation { id: appear; target: stage; property: "opacity"; from: 0; to: 1; duration: Theme.motion ? (Saver.showStyle === "wallpaper" && Saver.transition ? 900 : 500) : 0; easing.type: Easing.OutCubic }
				NumberAnimation { id: leave; target: stage; property: "opacity"; to: 0; duration: Theme.motion ? 220 : 0; easing.type: Easing.OutCubic; onFinished: Saver.stop() }
				function end() { if (!leave.running) { appear.stop(); leave.start() } }
				Rectangle { anchors.fill: parent; color: "#000000" }
				Loader {
					id: scene
					anchors.fill: parent
					source: win.standby ? "StandBy.qml" : "SaverScene.qml"
					onLoaded: { if (!win.standby) item.style = Saver.showStyle; item.primary = win.first }
				}
				Connections { target: scene.item; ignoreUnknownSignals: true; function onLeave() { stage.end() } }
				Keys.onPressed: e => {
					if (!ready.done) return
					e.accepted = true
					if (win.standby && scene.item && scene.item.key(e.key)) return
					stage.end()
				}
				// The first 0.7 s are ignored: the click on "Preview" is still ending.
				Timer { id: ready; property bool done: false; interval: 700; running: true; onTriggered: done = true }
				MouseArea {
					anchors.fill: parent
					hoverEnabled: true
					acceptedButtons: Qt.AllButtons
					cursorShape: win.standby && moved.running ? Qt.ArrowCursor : Qt.BlankCursor
					property real sx: -1
					property real sy: -1
					onPositionChanged: e => {
						if (!ready.done) return
						if (sx < 0) { sx = e.x; sy = e.y; return }
						if (win.standby) { moved.restart(); return }
						if (Math.abs(e.x - sx) + Math.abs(e.y - sy) > 12) stage.end()
					}
					onClicked: e => {
						if (!ready.done) return
						if (win.standby && e.button === Qt.LeftButton && scene.item) scene.item.tap(e.x, e.y)
						else stage.end()
					}
					onWheel: e => {
						if (!ready.done) return
						if (win.standby && scene.item) scene.item.wheel(e.angleDelta.x !== 0 ? e.angleDelta.x : e.angleDelta.y, e.angleDelta.x === 0 && !(e.modifiers & Qt.ShiftModifier))
						else stage.end()
					}
					Timer { id: moved; interval: 2500 }
				}
			}
		}
	}
}
