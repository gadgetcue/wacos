import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Startup Disk.
ColumnLayout {
	id: sd
	property var win
	spacing: 0
	SetData { id: box; topic: "machine" }
	SetGroup {
		atTop: true
		SetRow { first: true; icon: "disk"; label: "WacOS"; detail: box.info.disk || ""; value: "Started from this disk" }
	}
	SetGroup {
		SetRow {
			first: true; label: "Choose another disk"
			detail: box.info.uefi ? "Restarts into the computer's own menu, where you can pick another system or a USB drive." : "This computer starts the older way (BIOS). Hold its boot key while it starts to pick another disk."
			SetAsk { visible: box.info.uefi === true; text: "Restart to Startup Options…"; sure: "Restart Now"; onConfirmed: Shell.run(["systemctl", "reboot", "--firmware-setup"]) }
		}
		SetRow { label: "Restart normally"; SetAsk { text: "Restart…"; sure: "Restart Now"; onConfirmed: Shell.run(["systemctl", "reboot"]) } }
	}
}
