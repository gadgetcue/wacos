import QtQuick
import Quickshell
import Quickshell.Wayland

// Hot corners: resting the pointer in a corner of the screen runs the action chosen in
// System Settings > Desktop & Dock > Hot Corners. Each corner is a 2 px window that only exists while it has an action.
Variants {
	model: Quickshell.screens
	Scope {
		id: scr
		required property var modelData
		Variants {
			model: [
				{ key: "corner-tl", top: true, left: true }, { key: "corner-tr", top: true, left: false },
				{ key: "corner-bl", top: false, left: true }, { key: "corner-br", top: false, left: false }
			]
			LazyLoader {
				id: slot
				required property var modelData
				readonly property string action: Prefs.opt(modelData.key, "off")
				active: action !== "off"
				PanelWindow {
					screen: scr.modelData
					anchors { top: slot.modelData.top; bottom: !slot.modelData.top; left: slot.modelData.left; right: !slot.modelData.left }
					implicitWidth: 2; implicitHeight: 2
					exclusionMode: ExclusionMode.Ignore
					color: "transparent"
					WlrLayershell.layer: WlrLayer.Overlay
					WlrLayershell.namespace: "wacos-corner"
					// A short rest in the corner, so passing through it does nothing.
					Timer { id: rest; interval: 180; onTriggered: if (area.containsMouse && area.keyOk) Shell.cornerAction(slot.action) }
					MouseArea {
						id: area
						anchors.fill: parent
						hoverEnabled: true
						property int mods: 0
						readonly property bool keyOk: {
							const k = Prefs.opt("corner-key", "none")
							return k === "none" || (k === "shift" && (mods & Qt.ShiftModifier)) || (k === "ctrl" && (mods & Qt.ControlModifier)) || (k === "alt" && (mods & Qt.AltModifier))
						}
						onEntered: rest.restart()
						onPositionChanged: e => mods = e.modifiers
						onExited: rest.stop()
					}
				}
			}
		}
	}
}
