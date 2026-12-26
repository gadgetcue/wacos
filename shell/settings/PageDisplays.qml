import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Displays: the screens and brightness.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		Repeater {
			model: Quickshell.screens
			SetRow {
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.model || modelData.name
				value: modelData.width + " × " + modelData.height
			}
		}
	}
	SetGroup {
		title: "Brightness"
		SetRow {
			first: true; label: "Brightness"
			WSlider { value: win.brightness; onMoved: v => { win.brightness = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) } }
		}
	}
}
