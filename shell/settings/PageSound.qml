import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."
import "../controls"

// Sound: volume, output and input.
ColumnLayout {
	property var win
	id: sp
	spacing: 0
	readonly property var sink: Pipewire.defaultAudioSink
	readonly property var source: Pipewire.defaultAudioSource
	SetGroup {
		atTop: true
		title: ""
		SetRow {
			first: true; label: "Output volume"
			WSlider { value: sp.sink && sp.sink.audio ? sp.sink.audio.volume : 0; onMoved: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.volume = v } }
		}
		SetRow { label: "Mute"; WSwitch { on: sp.sink && sp.sink.audio ? sp.sink.audio.muted : false; onToggled: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.muted = v } } }
	}
	// Balance is the difference between the first two channels.
	readonly property var vols: sink && sink.audio ? sink.audio.volumes : []
	readonly property real loud: vols.length > 1 ? Math.max(vols[0], vols[1]) : 0
	readonly property real balance: vols.length > 1 && loud > 0 ? (vols[1] - vols[0]) / loud : 0
	function setBalance(b) {
		if (Math.abs(b) < 0.06) b = 0
		const v = Array.from(vols)
		v[0] = loud * (b > 0 ? 1 - b : 1); v[1] = loud * (b < 0 ? 1 + b : 1)
		sink.audio.volumes = v
	}
	SetGroup {
		title: "Output"
		Repeater {
			model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
			SetRow {
				id: or_
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.description || modelData.nickname || modelData.name
				Ico { visible: or_.modelData === sp.sink; name: "check"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
				WButton { visible: or_.modelData !== sp.sink; text: "Use"; onClicked: Pipewire.preferredDefaultAudioSink = or_.modelData }
			}
		}
		SetRow { visible: !sp.sink; first: true; label: "No sound output was found" }
		SetRow {
			visible: sp.vols.length > 1; label: "Balance"
			Text { anchors.verticalCenter: parent.verticalCenter; text: "Left"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption } }
			WSlider { value: (sp.balance + 1) / 2; onMoved: v => sp.setBalance(v * 2 - 1) }
			Text { anchors.verticalCenter: parent.verticalCenter; text: "Right"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption } }
		}
	}
	SetGroup {
		title: "Input"
		Repeater {
			model: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
			SetRow {
				id: ir
				required property var modelData
				required property int index
				first: index === 0
				label: modelData.description || modelData.nickname || modelData.name
				Ico { visible: ir.modelData === sp.source; name: "check"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
				WButton { visible: ir.modelData !== sp.source; text: "Use"; onClicked: Pipewire.preferredDefaultAudioSource = ir.modelData }
			}
		}
		SetRow { visible: !sp.source; first: true; label: "No microphone was found" }
		SetRow { visible: sp.source !== null; label: "Input volume"; WSlider { value: sp.source && sp.source.audio ? sp.source.audio.volume : 0; onMoved: v => { if (sp.source && sp.source.audio) sp.source.audio.volume = v } } }
		SetRow { visible: sp.source !== null; label: "Mute the microphone"; WSwitch { on: sp.source && sp.source.audio ? sp.source.audio.muted : false; onToggled: v => { if (sp.source && sp.source.audio) sp.source.audio.muted = v } } }
	}
	SetGroup {
		title: "Alert Sound"
		SetRow {
			first: true; label: "Alert sound"
			WPopUp {
				options: [["message", "Chime"], ["message-new-instant", "Pop"], ["bell", "Bell"], ["complete", "Complete"], ["dialog-information", "Glass"], ["window-attention", "Knock"], ["device-added", "Rise"], ["phone-incoming-call", "Ring"]]
				value: Prefs.opt("alert-sound", "message")
				onPicked: v => { Prefs.setOpt("alert-sound", v); sp.hear() }
			}
			WButton { text: "Play"; onClicked: sp.hear() }
		}
		SetRow { label: "Alert volume"; WSlider { value: Number(Prefs.opt("alert-volume", 100)) / 100; onMoved: v => Prefs.setOpt("alert-volume", Math.round(v * 100)); onReleased: sp.hear() } }
	}
	function hear() { Shell.run(["pw-play", "--volume=" + (Number(Prefs.opt("alert-volume", 100)) / 100).toFixed(2), "/usr/share/sounds/freedesktop/stereo/" + Prefs.opt("alert-sound", "message") + ".oga"]) }
}
