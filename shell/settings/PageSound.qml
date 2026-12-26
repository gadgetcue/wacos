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
	}
	SetGroup {
		title: "Input"
		SetRow {
			first: true; label: sp.source ? (sp.source.description || sp.source.name) : "No microphone was found"
			WSlider { visible: sp.source !== null && sp.source.audio !== null; value: sp.source && sp.source.audio ? sp.source.audio.volume : 0; onMoved: v => { if (sp.source && sp.source.audio) sp.source.audio.volume = v } }
		}
	}
}
