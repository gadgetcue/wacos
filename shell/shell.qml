import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
	PanelWindow {
		anchors { top: true; left: true; right: true }
		implicitHeight: 28
		color: "#c0f4f5f8"
		Text { anchors.centerIn: parent; text: "WacOS shell bring-up " + Qt.formatTime(new Date(), "hh:mm"); font.family: "Inter"; font.pixelSize: 13 }
	}
}
