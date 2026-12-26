import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Notifications: what is waiting, and one row for every app that has sent something.
ColumnLayout {
	id: np
	property var win
	spacing: 0
	readonly property var apps: Prefs.opt("notif-apps", {}) || {}
	readonly property var names: Object.keys(apps).sort((a, b) => a.localeCompare(b))
	function change(name, part) { const all = Object.assign({}, apps); all[name] = Object.assign({}, all[name], part); Prefs.setOpt("notif-apps", all) }
	SetGroup {
		atTop: true
		SetRow {
			first: true; label: "Waiting notifications"; value: String(Shell.notifications.length)
			WButton { text: "Clear All"; enabled: Shell.notifications.length > 0; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
		}
	}
	SetGroup {
		title: "App Notifications"
		note: np.names.length ? "Waiting notifications of a silenced app are still listed in Notification Centre." : ""
		Repeater {
			model: np.names
			SetRow {
				id: ar
				required property string modelData
				required property int index
				readonly property var its: np.apps[modelData] || {}
				first: index === 0
				label: modelData
				AppIcon { size: 26; icon: ar.its.icon || "preferences-desktop-notification"; anchors.verticalCenter: parent.verticalCenter }
				WPopUp {
					options: [["all", "Banners and sound"], ["show", "Banners only"], ["off", "Off"]]
					value: ar.its.show === false ? "off" : ar.its.sound === false ? "show" : "all"
					onPicked: v => np.change(ar.modelData, { show: v !== "off", sound: v === "all" })
				}
			}
		}
		SetRow { visible: np.names.length === 0; first: true; label: "Apps appear here once they have sent a notification" }
	}
}
