import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Game Center: controllers and the frame counter.
ColumnLayout {
	id: gp
	property var win
	spacing: 0
	SetData { id: pads; topic: "controllers"; every: 3000 }
	SetGroup {
		title: "Controllers"
		Repeater {
			model: pads.info.list || []
			SetRow { required property string modelData; required property int index; first: index === 0; icon: "games"; tint: "#34c759"; label: modelData; value: "Connected" }
		}
		SetRow { visible: (pads.info.list || []).length === 0; first: true; label: "No controllers are connected"; detail: "Plug one in, or pair it in Bluetooth."; WButton { text: "Bluetooth"; onClicked: gp.win.go("bluetooth") } }
	}
}
