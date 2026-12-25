import QtQuick
import Quickshell
import Quickshell.Wayland

// The desktop picture, one per screen, below everything else.
Variants {
	model: Quickshell.screens
	PanelWindow {
		required property var modelData
		screen: modelData
		anchors { top: true; bottom: true; left: true; right: true }
		exclusionMode: ExclusionMode.Ignore
		WlrLayershell.layer: WlrLayer.Background
		WlrLayershell.namespace: "wacos-wallpaper"
		color: "#0e1c40"
		Image {
			anchors.fill: parent
			source: Shell.wallpaper
			fillMode: Image.PreserveAspectCrop
			sourceSize.width: parent.width
			sourceSize.height: parent.height
		}
	}
}
