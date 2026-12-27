import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// While the screen is being recorded: a small red stop button with the running time, at the top
// of the screen as the Mac has it. It leaves when the recording ends, however it ends.
PanelWindow {
	id: st
	property int secs: 0
	anchors { top: true; right: true }
	margins { top: 3; right: 330 }
	exclusionMode: ExclusionMode.Ignore
	implicitWidth: 78; implicitHeight: 24
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "wacos-recording"
	Timer { interval: 1000; repeat: true; running: true; onTriggered: { st.secs++; alive.running = true } }
	Process {
		id: alive
		command: ["wacos-capture", "status"]
		stdout: StdioCollector { onStreamFinished: if (text.trim() === "idle") Qt.quit() }
	}
	Rectangle {
		anchors.fill: parent
		radius: 12
		color: m.containsMouse ? "#d93a30" : "#ff453a"
		Rectangle { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 2; color: "#ffffff" }
		Text {
			x: 26; anchors.verticalCenter: parent.verticalCenter
			text: Math.floor(st.secs / 60) + ":" + String(st.secs % 60).padStart(2, "0")
			color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold; features: ({ tnum: 1 }) }
		}
		MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: Quickshell.execDetached(["wacos-capture", "stop"]) }
	}
}
