//@ pragma UseQApplication
//@ pragma AppId org.wacos.Screenshot
import Quickshell
import QtQuick

// The windows of the screenshot and recording tool (the work itself is in /usr/bin/wacos-capture,
// which starts one of these with WACOS_CAPTURE set): the area picker and toolbar, the floating
// thumbnail, the stop button while recording, and the video trimmer.
ShellRoot {
	readonly property string mode: Quickshell.env("WACOS_CAPTURE") || "area"
	LazyLoader { active: ["area", "toolbar", "record"].indexOf(mode) >= 0; CapturePicker { mode: Quickshell.env("WACOS_CAPTURE") || "area" } }
	LazyLoader { active: mode === "thumb"; CaptureThumb {} }
	LazyLoader { active: mode === "stop"; CaptureStop {} }
	LazyLoader { active: mode === "trim"; CaptureTrim {} }
}
