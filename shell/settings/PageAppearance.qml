import QtQuick
import QtQuick.Layouts
import ".."
import "../controls"

// Appearance: light or dark, accent colour, the look of Settings and Liquid Glass.
ColumnLayout {
	property var win
	spacing: 0
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Appearance"
			implicitHeight: 118
			Repeater {
				model: [{ name: "Auto", dark: false, auto: true }, { name: "Light", dark: false }, { name: "Dark", dark: true }]
				Item {   // a small drawing of a window in that look
					id: look
					required property var modelData
					readonly property bool auto_: Prefs.opt("appearance-auto", false) === true
					readonly property bool on: modelData.auto ? auto_ : !auto_ && Prefs.dark === modelData.dark
					width: 92; height: 92
					Rectangle {
						width: 92; height: 64; radius: 11; color: "transparent"
						border { width: 3; color: look.on ? Theme.accent : "transparent" }
						Rectangle {
							anchors { fill: parent; margins: 4 } radius: 7; clip: true
							gradient: Gradient { GradientStop { position: 0; color: look.modelData.dark ? "#27406e" : "#9cc8ff" } GradientStop { position: 1; color: look.modelData.dark ? "#151b33" : "#d9ecff" } }
							Rectangle {
								x: 14; y: 14; width: 62; height: 38; radius: 5; color: look.modelData.dark ? "#262628" : "#ffffff"
								Row { x: 5; y: 5; spacing: 3; Repeater { model: ["#ff5f57", "#febc2e", "#28c840"]; Rectangle { required property string modelData; width: 5; height: 5; radius: 2.5; color: modelData } } }
								Rectangle { x: 5; y: 16; width: 36; height: 5; radius: 2.5; color: Theme.accent }
								Rectangle { x: 5; y: 25; width: 26; height: 4; radius: 2; color: look.modelData.dark ? "#4a4a4e" : "#d8d8dc" }
							}
							Rectangle {   // Auto: the right half is the dark look
								visible: look.modelData.auto === true
								x: parent.width / 2; width: parent.width / 2; height: parent.height; clip: true; radius: 0
								topRightRadius: 7; bottomRightRadius: 7
								gradient: Gradient { GradientStop { position: 0; color: "#27406e" } GradientStop { position: 1; color: "#151b33" } }
								Rectangle { x: 14 - parent.width; y: 14; width: 62; height: 38; radius: 5; color: "#262628"; Rectangle { x: 5; y: 16; width: 36; height: 5; radius: 2.5; color: Theme.accent } Rectangle { x: 5; y: 25; width: 26; height: 4; radius: 2; color: "#4a4a4e" } }
							}
						}
					}
					Text { anchors.horizontalCenter: parent.horizontalCenter; y: 70; text: look.modelData.name; color: look.on ? SetUi.text : SetUi.dim; font { family: Theme.font; pixelSize: 13; weight: look.on ? Font.Bold : Font.Medium } }
					MouseArea { anchors.fill: parent; onClicked: { Prefs.setOpt("appearance-auto", look.modelData.auto === true); if (!look.modelData.auto) Prefs.dark = look.modelData.dark } }
				}
			}
		}
		SetRow {
			label: "Accent colour"
			readonly property var fixed: ["#3b8dff", "#a55eea", "#ff5fa2", "#ff5f57", "#ff9f0a", "#f7c600", "#34c759", "#8e8e93"]
			id: accents
			Repeater {
				model: accents.fixed
				Rectangle {
					id: dot
					required property string modelData
					readonly property bool on: Qt.colorEqual(Prefs.accent, modelData)
					width: 18; height: 18; radius: 9; color: modelData
					border { width: 1; color: Qt.rgba(0, 0, 0, 0.12) }
					Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: "#ffffff"; scale: dot.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } } }
					MouseArea { anchors { fill: parent; margins: -4 } onClicked: Prefs.accent = dot.modelData }
				}
			}
			WColorWell { rainbow: true; lit: !accents.fixed.some(c => Qt.colorEqual(c, Prefs.accent)); value: Prefs.accent; anchors.verticalCenter: parent.verticalCenter; onPicked: v => Prefs.accent = v }
		}
		SetRow {
			label: "Settings style"
			detail: "Golden Gate is the look of macOS 27: a flat sidebar and wide switches. Tahoe is the one before it, with a floating sidebar."
			WPopUp { options: [["golden", "Golden Gate"], ["tahoe", "Tahoe"]]; value: Prefs.opt("settings-style", "golden"); onPicked: v => Prefs.setOpt("settings-style", v) }
		}
	}
	SetGroup {
		title: "Liquid Glass"
		SetRow {
			first: true; label: "Liquid Glass style"
			detail: "Bends what is behind the Dock, menu bar, panels and widgets at their edges. Off gives flat frosted glass."
			WSwitch { on: Prefs.glassLiquid; onToggled: v => Prefs.glassLiquid = v }
		}
		SetRow {
			label: "Transparency"
			detail: "Toward Tinted: more blur and a stronger tint."
			Text { anchors.verticalCenter: parent.verticalCenter; text: "Clear"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption } }
			WSlider { value: Prefs.glassLevel / 100; onMoved: v => Prefs.glassLevel = Math.round(v * 100) }
			Text { anchors.verticalCenter: parent.verticalCenter; text: "Tinted"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption } }
		}
		SetRow {
			label: "Edge bending"
			enabled: Prefs.glassLiquid; opacity: enabled ? 1 : 0.45
			WSlider { value: Prefs.glassBend / 100; onMoved: v => Prefs.glassBend = Math.round(v * 100) }
		}
		SetRow {
			label: "Glass in app windows"
			WPopUp { options: [["liquid", "Liquid"], ["frosted", "Frosted"], ["off", "Off"]]; value: Prefs.appGlass; onPicked: v => Prefs.appGlass = v }
		}
		SetRow { label: "Glass rim"; WSwitch { on: Prefs.glassRim; onToggled: v => Prefs.glassRim = v } }
		SetRow { label: "Remove grain"; enabled: Prefs.glassLiquid; opacity: enabled ? 1 : 0.45; WSwitch { on: !Prefs.glassGrain; onToggled: v => Prefs.glassGrain = !v } }
	}
}
