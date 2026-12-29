import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Receives notifications from apps and shows them as glass banners at the top right.
Scope {
	id: root

	NotificationServer {
		id: server
		bodySupported: true
		actionsSupported: true
		imageSupported: true
		keepOnReload: true
		onNotification: n => {
			n.tracked = true
			root.remember(n)
			const its = root.choice(n)
			const quiet = Shell.doNotDisturb || (Prefs.opt("game-quiet", true) !== false && !!Shell.activeWindow && Shell.activeWindow.fullscreen)
			if (Prefs.opt("notif-on", true) === false || its.show === false || quiet) root.expire(n)
			else if (Prefs.opt("notif-sound", true) !== false && its.sound !== false)
				Quickshell.execDetached(["pw-play", "--volume=" + (Number(Prefs.opt("alert-volume", 100)) / 100).toFixed(2), "/usr/share/sounds/freedesktop/stereo/" + Prefs.opt("alert-sound", "message") + ".oga"])
		}
	}
	// Settings > Notifications has a page for every app that has sent one: { name: { show, sound, lock, icon } }.
	function choice(n) { return (Prefs.opt("notif-apps", {}) || {})[n.appName] || {} }
	function remember(n) {
		const all = Object.assign({}, Prefs.opt("notif-apps", {}))
		if (!n.appName || all[n.appName]) return
		all[n.appName] = { icon: n.appIcon || (Shell.entryFor(n.desktopEntry) || {}).icon || "" }
		Prefs.setOpt("notif-apps", all)
	}
	// Banners are the live notifications that have not timed out yet.
	property var expired: ({})
	readonly property var live: server.trackedNotifications.values
	onLiveChanged: { Shell.notifications = live; refresh() }
	function refresh() { Shell.banners = live.filter(n => !expired[n.id]) }
	function expire(n) { expired[n.id] = true; refresh() }

	PanelWindow {
		id: pw
		// With the Island showing notifications itself ("island" style) there are no banners.
		readonly property bool banners: Isle.str("notif-style", "island") !== "island" || !Prefs.showIsland || !Isle.on("island-notifs")
		readonly property var shown: Shell.locked ? (Prefs.opt("notif-lock", false) === true ? Shell.banners.filter(n => root.choice(n).lock !== false) : []) : Shell.banners
		visible: banners && shown.length > 0 && !Shell.doNotDisturb
		anchors { top: true; right: true }
		margins { top: Theme.barHeight + 8; right: 10 }
		implicitWidth: 360
		implicitHeight: 420
		mask: Region { item: col }
		exclusionMode: ExclusionMode.Ignore
		color: "transparent"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.namespace: "wacos-notifications"
		BackgroundEffect.blurRegion: Region { item: col; radius: Theme.tileRadius }

		Column {
			id: col
			width: parent.width
			spacing: 8
			Repeater {
				model: pw.shown.slice(-4)
				Glass {
					id: card
					required property var modelData
					width: col.width
					height: Math.max(64, body.implicitHeight + 24)
					radius: Theme.tileRadius
					strong: true
					// Slides in from the right edge and fades, as banners do on a Mac.
					property real shown: 0
					Component.onCompleted: shown = 1
					Behavior on shown { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
					opacity: shown
					transform: Translate { x: 40 * (1 - card.shown) }
					Timer {
						// expireTimeout is in milliseconds; zero or less means the sender left it to us.
						interval: card.modelData.expireTimeout > 0 ? Math.max(2500, card.modelData.expireTimeout) : 1000 * Number(Prefs.opt("notif-time", 5))
						running: !hover.hovered
						onTriggered: root.expire(card.modelData)
					}
					HoverHandler { id: hover }
					AppIcon {
						id: icon
						x: 12; anchors.verticalCenter: parent.verticalCenter
						size: 38
						icon: card.modelData.appIcon || (Shell.entryFor(card.modelData.desktopEntry) || {}).icon || "preferences-desktop-notification"
					}
					Column {
						id: body
						anchors { left: icon.right; leftMargin: 10; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
						spacing: 1
						Text { width: parent.width; textFormat: Text.PlainText; text: card.modelData.summary || card.modelData.appName; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						Text { width: parent.width; visible: text.length > 0; text: card.modelData.body; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					}
					MouseArea {
						anchors.fill: parent
						acceptedButtons: Qt.LeftButton | Qt.RightButton
						onClicked: e => {
							const n = card.modelData
							if (e.button === Qt.LeftButton) {
								const act = n.actions.find(a => a.identifier === "default")
								if (act) act.invoke()
							}
							n.dismiss()
						}
					}
				}
			}
		}
	}
}
