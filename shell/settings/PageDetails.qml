import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Warranty & Details: maker, model and serial number of this computer.
ColumnLayout {
	id: dp
	property var win
	spacing: 0
	SetData { id: box; topic: "machine" }
	property var firm: ({})
	Process { id: ask; command: ["wacos-sysinfo", "firmware"]; stdout: StdioCollector { onStreamFinished: { try { dp.firm = JSON.parse(text) } catch (e) {} } } }
	readonly property string maker: (box.info.maker || "").toLowerCase()
	readonly property var pages: ({ lenovo: "https://pcsupport.lenovo.com/warrantylookup", dell: "https://www.dell.com/support/home/", hp: "https://support.hp.com/check-warranty", hewlett: "https://support.hp.com/check-warranty", asus: "https://www.asus.com/support/warranty-status-inquiry/", acer: "https://www.acer.com/support", msi: "https://www.msi.com/support", "micro-star": "https://www.msi.com/support", samsung: "https://www.samsung.com/support/", microsoft: "https://support.microsoft.com/devices", apple: "https://checkcoverage.apple.com", framework: "https://frame.work/support" })
	readonly property string site: { for (const k in pages) if (maker.indexOf(k) >= 0) return pages[k]; return "" }
	SetGroup {
		atTop: true
		SetRow { first: true; label: "Maker"; value: box.info.maker || (box.ready ? "Unknown" : "") }
		SetRow { label: "Model"; value: box.info.model || (box.ready ? "Unknown" : "") }
		SetRow {
			label: "Serial number"
			value: dp.firm.serial || ""
			WButton { visible: !dp.firm.serial; text: "Show…"; enabled: !ask.running; onClicked: ask.running = true }
			WButton { visible: !!dp.firm.serial; text: "Copy"; onClicked: Shell.run(["wl-copy", dp.firm.serial]) }
		}
		SetRow { visible: !!box.info.bios; label: "Firmware version"; value: box.info.bios || "" }
	}
	SetError { text: dp.firm.error || "" }
	SetGroup {
		visible: dp.site !== ""
		SetRow { first: true; label: "Check the warranty"; detail: "Opens the maker's page in the browser. It asks for the serial number."; WButton { text: "Open"; onClicked: Shell.run(["xdg-open", dp.site]) } }
	}
}
