//@ pragma UseQApplication
//@ pragma AppId org.wacos.Welcome
import Quickshell
import QtQuick

// The welcome tour shown on the first sign-in, and "What's New" after an update (WACOS_ARGS=new).
ShellRoot {
	AppWindow {
		id: win
		title: "Welcome"
		implicitWidth: 560
		implicitHeight: 480
		minimumSize: Qt.size(560, 480)
		maximumSize: Qt.size(560, 480)
		canZoom: false

		readonly property bool news: Quickshell.env("WACOS_ARGS") === "new"
		property int page: 0
		readonly property var pages: news ? [
			{ icon: "welcome", title: "What’s New in WacOS", text: "", rows: [
				["Menu bar", "Status menus for Wi-Fi, Bluetooth, sound, battery, weather, world clock and calendar."],
				["Screenshots and recording", "Meta+Shift+3, 4 and 5, with a floating thumbnail and a video trimmer."],
				["LocalSend", "Send files to phones and computers nearby."],
				["New look", "Redrawn app icons and About This Computer."]] }
		] : [
			{ icon: "welcome", title: "Welcome to WacOS", text: "A few things worth knowing before you start.", rows: [
				["Dock", "Your apps along the bottom. Drag to reorder; right-click for more."],
				["Menu bar", "The logo menu has settings, sleep and shut down. Status items open on a click."],
				["Control Centre", "Wi-Fi, Bluetooth, brightness, sound and more, at the right of the menu bar."]] },
			{ icon: "apps", title: "Find anything", text: "", rows: [
				["Meta+Space", "Spotlight searches apps, files and settings, and does sums."],
				["Meta+A", "All your applications."],
				["Meta+Shift+3 / 4 / 5", "Capture the screen, an area, or open the capture toolbar."],
				["Meta+L", "Lock the screen."]] },
			{ icon: "settings", title: "Make it yours", text: "These can be changed at any time in System Settings.", rows: [], options: true },
			{ icon: "down", title: "Your apps", text: "Mac apps install as they do on a Mac: open the .dmg and drag to Applications. Windows programs and Android apps are covered in Settings.", rows: [] }
		]
		readonly property var p: pages[page]

		component Pill: Rectangle {
			id: pill
			property string text
			property bool primary: false
			signal picked()
			width: Math.max(96, t.implicitWidth + 30); height: 32; radius: 16
			color: primary ? Theme.accent : pm.containsMouse ? Theme.fillStrong : Theme.fill
			Text { id: t; anchors.centerIn: parent; text: pill.text; color: pill.primary ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: pill.picked() }
		}
		component Choice: Row {
			id: choice
			property string label
			property var options: []
			property int current: 0
			signal picked(int i)
			spacing: 10
			Text { width: 150; anchors.verticalCenter: parent.verticalCenter; text: choice.label; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			UiSeg { model: choice.options; current: choice.current; onPicked: i => choice.picked(i) }
		}

		Item {
			anchors.fill: parent
			Column {
				x: 48; y: 36; width: parent.width - 96; spacing: 14
				AppIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "wacos-" + win.p.icon; size: 88 }
				Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: win.p.title; color: Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.ExtraBold } }
				Text { visible: win.p.text !== ""; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: win.p.text; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Repeater {
					model: win.p.rows
					Row {
						required property var modelData
						spacing: 14
						Text { width: 138; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignRight; text: modelData[0]; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						Text { width: 312; wrapMode: Text.WordWrap; text: modelData[1]; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					}
				}
				Column {
					visible: !!win.p.options
					anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
					Choice { label: "Appearance"; options: ["Light", "Dark"]; current: Prefs.dark ? 1 : 0; onPicked: i => { Prefs.setOpt("appearance-auto", false); Prefs.dark = i === 1 } }
					Choice { label: "Dock magnification"; options: ["Off", "On"]; current: Prefs.magnify ? 1 : 0; onPicked: i => Prefs.magnify = i === 1 }
					Choice { label: "Dock hiding"; options: ["Stays", "Hides"]; current: Prefs.opt("dock-autohide", false) === true ? 1 : 0; onPicked: i => Prefs.setOpt("dock-autohide", i === 1) }
				}
			}
			Pill { visible: win.page > 0; x: 24; y: parent.height - 56; text: "Back"; onPicked: win.page-- }
			Row {
				anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 44; spacing: 7
				visible: win.pages.length > 1
				Repeater { model: win.pages.length; Rectangle { required property int index; width: 7; height: 7; radius: 3.5; color: index === win.page ? Theme.text : Theme.fillStrong } }
			}
			Pill { anchors.right: parent.right; anchors.rightMargin: 24; y: parent.height - 56; primary: true; text: win.page < win.pages.length - 1 ? "Continue" : "Done"; onPicked: win.page < win.pages.length - 1 ? win.page++ : win.closeNow() }
		}
	}
}
