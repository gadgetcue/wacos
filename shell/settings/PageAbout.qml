import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// About this computer.
ColumnLayout {
	id: ab
	property var win
	spacing: 0
	SetData { id: box; topic: "machine" }
	function since(s) { const m = Math.max(1, Math.round(s / 60)); return s > 172800 ? Math.floor(s / 86400) + " days" : s > 7200 ? Math.floor(s / 3600) + " hours" : m + (m === 1 ? " minute" : " minutes") }
	Item {
		Layout.fillWidth: true
		implicitHeight: 120
		Column {
			anchors.centerIn: parent
			spacing: 6
			Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "logo"; size: 54; color: Theme.text; stroke: 1.5 }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: "WacOS"; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.ExtraBold } }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.facts.os || ""; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		}
	}
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Name"; value: win.facts.host || ""; go: true; onClicked: win.go("sharing", 1) }
		SetRow { label: "Processor"; value: (win.facts.cpu || "") + (win.facts.cores ? " (" + win.facts.cores + " cores)" : "") }
		SetRow { label: "Graphics"; value: win.facts.gpu || "" }
		SetRow { label: "Memory"; value: win.facts.mem || "" }
		SetRow { label: "Storage"; value: win.facts.disk || "" }
	}
	SetGroup {
		title: "Displays"
		Repeater {
			model: Quickshell.screens
			SetRow {
				required property var modelData
				required property int index
				first: index === 0; icon: "display"; tint: "#2f7bf6"
				label: modelData.model || modelData.name
				value: Math.round(modelData.width * modelData.devicePixelRatio) + " × " + Math.round(modelData.height * modelData.devicePixelRatio)
			}
		}
	}
	SetGroup {
		title: "System"
		SetRow { first: true; label: "Version"; value: win.facts.os || "" }
		SetRow { label: "Kernel"; value: win.facts.kernel || "" }
		SetRow { label: "System type"; value: box.info.arch ? (box.info.arch === "x86_64" ? "64-bit, Intel or AMD processor" : box.info.arch) : "" }
		SetRow { label: "User"; value: box.info.user ? box.info.user + (box.info.login !== box.info.user ? " (" + box.info.login + ")" : "") : "" }
		SetRow { label: "Time since start"; value: box.info.uptime ? ab.since(box.info.uptime) : "" }
		SetRow { label: "Maker, model and serial number"; go: true; onClicked: win.go("details", 1) }
		SetRow {
			label: "System report"; detail: "Hardware, drivers and versions in one text file, saved in Documents."
			WButton { text: "Create…"; onClicked: Shell.run(["sh", "-c", "mkdir -p ~/Documents; f=~/Documents/\"System Report $(date +%Y-%m-%d).txt\"; { uname -a; cat /etc/os-release; echo; lscpu; echo; free -h; echo; lsblk; echo; lspci -k; echo; lsusb; echo; ip -brief address; echo; dpkg-query -W kwin-wayland quickshell mesa-vulkan-drivers 2>/dev/null; } > \"$f\" 2>&1; xdg-open \"$f\""]) }
		}
	}
	SetGroup {
		title: "WacOS"
		SetRow { first: true; label: "What's New"; WButton { text: "Show…"; onClicked: Shell.run(["env", "WACOS_ARGS=new", "wacos-app", "welcome"]) } }
		SetRow { label: "Welcome tour"; WButton { text: "Show…"; onClicked: Shell.run(["wacos-app", "welcome"]) } }
	}
	SetGroup {
		title: "App Support"
		SetRow { first: true; label: "Mac apps"; value: win.facts.darling || "Not installed" }
		SetRow { label: "Windows apps"; value: win.facts.wine || "Not installed" }
		SetRow { label: "Android apps"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
	}
}
