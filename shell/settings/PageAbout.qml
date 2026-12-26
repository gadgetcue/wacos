import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// About this computer.
ColumnLayout {
	property var win
	spacing: 0
	Item {
		Layout.fillWidth: true
		implicitHeight: 120
		Column {
			anchors.centerIn: parent
			spacing: 6
			Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "logo"; size: 54; color: Theme.text; stroke: 1.5 }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: "WacOS"; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.Bold } }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.facts.os || ""; color: SetUi.dim; font { family: Theme.font; pixelSize: 12 } }
		}
	}
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Name"; value: win.facts.host || "" }
		SetRow { label: "Processor"; value: (win.facts.cpu || "") + (win.facts.cores ? " (" + win.facts.cores + " cores)" : "") }
		SetRow { label: "Graphics"; value: win.facts.gpu || "" }
		SetRow { label: "Memory"; value: win.facts.mem || "" }
		SetRow { label: "Storage"; value: win.facts.disk || "" }
		SetRow { label: "Kernel"; value: win.facts.kernel || "" }
	}
	SetGroup {
		title: "App Support"
		SetRow { first: true; label: "Mac apps"; value: win.facts.darling || "Not installed" }
		SetRow { label: "Windows apps"; value: win.facts.wine || "Not installed" }
		SetRow { label: "Android apps"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
	}
}
