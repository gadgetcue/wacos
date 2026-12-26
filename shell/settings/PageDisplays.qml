import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Displays: brightness, which screen is the main one, how two screens work together, and what each screen can do.
ColumnLayout {
	id: dp
	property var win
	spacing: 0
	SetData { id: disp; topic: "screens"; every: 5000 }
	readonly property var list: disp.info.list || []
	readonly property bool two: list.length > 1
	readonly property var second: list.find(o => !o.main) || list[0] || null
	function set(name, what, value) { disp.act(["screen", name, what, String(value)]) }
	SetGroup {
		atTop: true
		Repeater {
			model: dp.list.length ? dp.list : Quickshell.screens.map(s => ({ name: s.name, main: false, w: s.width, h: s.height }))
			SetRow {
				id: sr
				required property var modelData
				required property int index
				readonly property var shown: Quickshell.screens.find(s => s.name === modelData.name) || null
				first: index === 0
				label: shown && shown.model ? shown.model : modelData.name
				detail: modelData.main && dp.two ? "Main display" : ""
				value: shown ? shown.width + " × " + shown.height : (modelData.enabled === false ? "Off" : "")
				WButton { visible: dp.two && !sr.modelData.main; text: "Make Main"; enabled: !disp.busy; onClicked: dp.set(sr.modelData.name, "main", "true") }
			}
		}
	}
	SetGroup {
		visible: dp.two
		title: "Two Displays"
		SetRow {
			first: true; label: "Use them as"
			WPopUp {
				options: [["extend", "Extended desktop"], ["duplicate", "Mirrored"]].concat(dp.list.map(o => ["only:" + o.name, "Only " + o.name]))
				value: disp.info.mode || "extend"
				onPicked: v => v.startsWith("only:") ? dp.set(v.slice(5), "mode", "only") : dp.set(dp.second.name, "mode", v)
			}
		}
		SetRow {
			label: "The other display is"
			WPopUp {
				enabled: disp.info.mode === "extend"
				options: [["left", "Left of the main one"], ["right", "Right of the main one"], ["above", "Above the main one"], ["below", "Below the main one"]]
				value: disp.info.arrange || "right"
				onPicked: v => dp.set(dp.second.name, "arrange", v)
			}
		}
	}
	SetError { text: disp.error }
	SetGroup {
		title: "Brightness"
		SetRow {
			first: true; label: "Brightness"
			WSlider { value: dp.win.brightness; onMoved: v => { dp.win.brightness = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) } }
		}
	}
	// Choices that only some screens have: HDR, wide colour, their own brightness, a colour profile.
	Repeater {
		model: dp.list.filter(o => o.hdr !== undefined || o.wcg !== undefined || o.brightness !== undefined || o.autoBrightness !== undefined || o.icc !== undefined)
		SetGroup {
			id: cap
			required property var modelData
			title: dp.two ? modelData.name : "This Display"
			SetRow {
				visible: cap.modelData.brightness !== undefined && dp.two
				first: true; label: "Brightness of this screen"
				WSlider {
					property real dragged: -1
					value: dragged >= 0 ? dragged : (cap.modelData.brightness || 0) <= 1 ? (cap.modelData.brightness || 0) : cap.modelData.brightness / 100
					onMoved: v => dragged = v
					onReleased: if (dragged >= 0) dp.set(cap.modelData.name, "brightness", Math.round(dragged * 100))
				}
			}
			SetRow { visible: cap.modelData.autoBrightness !== undefined; label: "Adjust brightness automatically"; WSwitch { on: cap.modelData.autoBrightness === true; onToggled: v => dp.set(cap.modelData.name, "auto-brightness", v) } }
			SetRow { visible: cap.modelData.hdr !== undefined; label: "HDR"; detail: "High dynamic range, for videos and games made for it."; WSwitch { on: cap.modelData.hdr === true; onToggled: v => dp.set(cap.modelData.name, "hdr", v) } }
			SetRow { visible: cap.modelData.wcg !== undefined; label: "Wide colour"; WSwitch { on: cap.modelData.wcg === true; onToggled: v => dp.set(cap.modelData.name, "wcg", v) } }
			SetRow {
				visible: cap.modelData.icc !== undefined
				label: "Colour profile"
				value: cap.modelData.icc ? cap.modelData.icc.split("/").pop() : "The display's own"
				WButton { visible: !!cap.modelData.icc; text: "Use the Display's Own"; onClicked: dp.set(cap.modelData.name, "icc", "none") }
				WButton { text: "Add Profile…"; onClicked: { pick.target = cap.modelData.name; pick.open() } }
			}
		}
	}
	FileDialog {
		id: pick
		property string target: ""
		title: "Choose a colour profile"; nameFilters: ["Colour profiles (*.icc *.icm)"]
		onAccepted: dp.set(target, "icc", decodeURIComponent(String(selectedFile).replace("file://", "")))
	}
}
