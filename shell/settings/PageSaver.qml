import QtQuick
import QtQuick.Layouts
import ".."
import "../controls"

// Settings > Wallpaper > Screen Saver, with its StandBy and Photos and Videos pages.
ColumnLayout {
	id: sp
	property var win            // the Settings window: page, go(page, 1)
	property string page: ""     // read once: this copy of the page stays what it was while it slides out
	spacing: 0

	Component.onCompleted: page = win.page

	// ================= Screen Saver =================
	Loader {
		Layout.fillWidth: true
		active: sp.page === "screensaver"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row {
					first: true; label: "Screen saver"
					SetBits.Switch { on: Saver.enabled; onToggled: v => { if (!v) Prefs.setOpt("screensaver-standby", false); Prefs.setOpt("screensaver", v) } }
				}
				SetBits.Row {
					label: "Start after being idle for"
					SetBits.Pick { options: [1, 2, 3, 5, 10, 15, 20, 30, 60].map(m => [m, m + " min"]); value: Saver.minutes; onPicked: v => Prefs.setOpt("screensaver-delay", v) }
				}
				SetBits.Row {
					label: "Style"
					SetBits.Pick {
						options: Saver.styles; value: Saver.style
						onPicked: v => {
							const standby = v === "standby"
							if (!standby) Prefs.setOpt("screensaver-style", v)
							if (standby || Saver.standby) Prefs.setOpt("screensaver", true)
							Prefs.setOpt("screensaver-standby", standby)
						}
					}
				}
				SetBits.Row {
					label: "Show on every display"
					SetBits.Switch { on: Saver.allScreens; onToggled: v => Prefs.setOpt("screensaver-all-screens", v) }
				}
				SetBits.Row { link: true; label: "Preview"; onClicked: Saver.start(true) }
			}
			SetBits.Note { text: "Press a key or move the pointer to leave. It waits while an app fills the screen or a video is playing." }

			// ----- the styles, to see and choose -----
			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 14
				spacing: 12
				Repeater {
					model: Saver.styles
					Item {
						id: st
						required property var modelData
						readonly property bool on: Saver.style === modelData[0]
						width: 164; height: 127
						Rectangle {
							width: 164; height: 103; radius: 10; color: "transparent"
							border { width: st.on ? 3 : 0; color: Theme.accent }
							Rectangle {
								anchors { fill: parent; margins: st.on ? 5 : 0 }
								radius: st.on ? 6 : 10; clip: true; color: "#000000"
								// the scene itself, small and standing still
								Loader {
									width: 656; height: 412; scale: parent.width / 656; transformOrigin: Item.TopLeft
									source: st.modelData[0] === "standby" ? "../StandBy.qml" : "../SaverScene.qml"
									onLoaded: { if (st.modelData[0] === "standby") { item.still = true; item.only = "face:analog" } else item.style = st.modelData[0]; item.primary = false }
								}
								MouseArea { anchors.fill: parent; onClicked: { const v = st.modelData[0]; const standby = v === "standby"; if (!standby) Prefs.setOpt("screensaver-style", v); Prefs.setOpt("screensaver-standby", standby); if (standby) Prefs.setOpt("screensaver", true) } }
							}
						}
						Text { y: 108; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: st.modelData[1]; color: st.on ? Theme.text : Theme.text2; font { family: Theme.font; pixelSize: 11; weight: st.on ? Font.Bold : Font.Medium } }
					}
				}
			}

			SetBits.Group {
				title: "Home screen to lock screen"
				SetBits.Row {
					first: true; label: "Wallpaper transition"; detail: "The Wallpaper style fades in slowly from the desktop."
					SetBits.Switch { on: Saver.transition; onToggled: v => Prefs.setOpt("screensaver-lock-transition", v) }
				}
				SetBits.Row {
					label: "Same picture on the lock screen"
					SetBits.Switch { on: Saver.lockSync; onToggled: v => Prefs.setOpt("screensaver-lock-sync", v) }
				}
				SetBits.Row { link: true; label: "Preview transition"; onClicked: Saver.start(true, "wallpaper") }
			}
			SetBits.Note { text: "The Wallpaper style plays your desktop's own video or picture. A moving wallpaper shows its first frame on the lock screen." }

			SetBits.Group {
				title: "More settings"
				SetBits.Row { first: true; link: true; label: "StandBy"; value: Saver.chosen.length + " screens"; onClicked: sp.win.go("screensaver-standby", 1) }
				SetBits.Row { link: true; label: "Photos and Videos"; onClicked: sp.win.go("screensaver-media", 1) }
			}
		}
	}

	// ================= StandBy =================
	Loader {
		Layout.fillWidth: true
		active: sp.page === "screensaver-standby"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			SetBits.Head { Layout.topMargin: 0; title: "StandBy screens" }
			SetBits.Note { Layout.topMargin: 0; Layout.leftMargin: 4; text: "Click a picture to include or remove that screen. Start makes it the first one." }
			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 10
				spacing: 14
				Repeater {
					model: Saver.screens
					Item {
						id: cell
						required property var modelData
						readonly property bool off: modelData.weather && !Saver.standbyWeather
						readonly property bool on: Saver.chosen.indexOf(modelData.id) >= 0 && !off
						readonly property bool first: Saver.firstScreen === modelData.id && on
						width: 192; height: 108 + 46
						Rectangle {
							width: 192; height: 108; radius: 9; color: "transparent"
							border { width: cell.on ? 3 : 1; color: cell.on ? Theme.accent : Theme.line }
							Rectangle {
								anchors { fill: parent; margins: cell.on ? 4 : 1 }
								radius: 6; clip: true; color: "#000000"
								Loader {
									width: 768; height: 432; scale: parent.width / 768; transformOrigin: Item.TopLeft
									source: "../StandBy.qml"
									onLoaded: { item.still = true; item.only = cell.modelData.id }
								}
								Rectangle { anchors.fill: parent; visible: !cell.on; color: Qt.rgba(0.2, 0.2, 0.21, 0.5) }
								MouseArea { anchors.fill: parent; enabled: !cell.off; onClicked: Saver.toggleScreen(cell.modelData.id) }
							}
						}
						Text { y: 111; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: cell.modelData.name + (cell.off ? " (off)" : ""); color: cell.on ? Theme.text : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Rectangle {
							x: (parent.width - width) / 2; y: 130; width: 68; height: 19; radius: 9.5
							color: cell.first ? Theme.accent : "transparent"
							border { width: cell.first ? 0 : 1; color: Theme.line }
							opacity: cell.on ? 1 : 0.4
							Text { anchors.centerIn: parent; text: cell.first ? "First" : "Start"; color: cell.first ? "#ffffff" : Theme.text2; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
							MouseArea { anchors.fill: parent; enabled: cell.on; onClicked: Prefs.setOpt("standby-start", cell.modelData.id) }
						}
					}
				}
			}
			SetBits.Group {
				title: "StandBy options"
				SetBits.Row {
					first: true; label: "Clock colour"
					SetBits.Pick { options: Saver.colours.map(c => [c[0], c[1]]); value: Saver.colour; onPicked: v => Prefs.setOpt("standby-colour", v) }
				}
				SetBits.Row {
					label: "Red night mode"
					SetBits.Pick { options: [["off", "Off"], ["auto", "10 PM to 6 AM"], ["on", "Always"]]; value: Saver.night; onPicked: v => Prefs.setOpt("standby-night", v) }
				}
				SetBits.Row {
					label: "Weather on StandBy screens"; detail: "Shows what the Weather app last fetched. StandBy asks for nothing itself."
					SetBits.Switch { on: Saver.standbyWeather; onToggled: v => Prefs.setOpt("standby-weather", v) }
				}
				SetBits.Row { link: true; label: "Preview StandBy"; onClicked: Saver.start(true, "standby") }
			}
			SetBits.Group {
				title: "StandBy extras"
				Repeater {
					model: [["standby-animations", "Animations (rolling digits, page fades, floating numbers)"], ["standby-sweep", "Sweeping second hand"], ["standby-battery", "Battery ring"], ["standby-charging", "Charging ring when plugged in"], ["standby-captions", "Photo captions (date, folder)"]]
					SetBits.Row {
						required property var modelData
						required property int index
						first: index === 0; label: modelData[1]
						SetBits.Switch { on: Saver.sw(parent.parent.modelData[0]); onToggled: v => Prefs.setOpt(parent.parent.modelData[0], v) }
					}
				}
			}
			SetBits.Note { text: "Left and Right, a click or the wheel change screens. Up and Down change the clock face. N switches the red night look. Esc or a right click leaves." }
		}
	}

	// ================= Photos and Videos =================
	Loader {
		Layout.fillWidth: true
		active: sp.page === "screensaver-media"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			SetBits.Group {
				Layout.topMargin: 0
				title: ""
				SetBits.Row {
					first: true; label: "Photo folder"; detail: "The full path of the folder the Photos style and StandBy's photo screen show."
					SetBits.Field { width: 280; text: Saver.photoFolder; hint: Walls.home + "/Pictures"; onDone: t => Prefs.setOpt("screensaver-photos", t.trim().replace(/\/+$/, "")) }
				}
				SetBits.Row { link: true; label: "Use my Pictures folder"; onClicked: Prefs.setOpt("screensaver-photos", Walls.home + "/Pictures") }
			}
			SetBits.Group {
				title: "My video"
				SetBits.Row {
					first: true; label: "Video or folder"; detail: "The full path of one video, or of a folder of videos. They play silent."
					SetBits.Field { width: 280; text: Saver.videoPath; hint: Walls.home + "/Videos"; onDone: t => Prefs.setOpt("screensaver-video", t.trim().replace(/\/+$/, "")) }
				}
				SetBits.Row { link: true; label: "Use my Videos folder"; onClicked: Prefs.setOpt("screensaver-video", Walls.home + "/Videos") }
			}
		}
	}
}
