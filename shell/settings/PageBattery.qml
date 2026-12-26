import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import ".."
import "../controls"

// Battery: level and energy mode.
ColumnLayout {
	id: bat
	property var win
	spacing: 0
	readonly property var dev: UPower.displayDevice
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Battery level"
			value: bat.dev && bat.dev.isLaptopBattery ? Math.round(bat.dev.percentage * 100) + "%" : "No battery"
		}
		SetRow { label: "Power source"; value: UPower.onBattery ? "Battery" : "Power adapter" }
	}
	SetGroup {
		title: "Energy Mode"
		SetRow {
			first: true; label: "Mode"
			detail: "Low Power makes the battery last longer. High Power gives the best speed."
			WSegmented {
				options: PowerProfiles.hasPerformanceProfile
					? [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }, { label: "High Power", value: PowerProfile.Performance }]
					: [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }]
				value: PowerProfiles.profile
				onPicked: v => PowerProfiles.profile = v
			}
		}
	}
}
