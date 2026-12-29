import QtQuick
import Quickshell

// Who a notification is from: the sender's photo when the app sent one, else initials on a colour for a
// person's name, else the app's icon.
Item {
	id: av
	property var note: null
	property real size: 40
	readonly property string photo: note && Isle.on("island-sender-photos") ? String(note.image || "") : ""
	readonly property string letters: note && Isle.on("island-initials-avatar") && photo === "" && looksLikeName(note.summary) ? Isle.initials(note.summary) : ""
	function looksLikeName(s) { s = String(s || ""); return /^\p{Lu}[\p{L}'.-]+( \p{Lu}[\p{L}'.-]+){0,2}$/u.test(s) && s.length <= 32 }
	readonly property var hues: ["#0a84ff", "#30d158", "#ff9f0a", "#ff375f", "#bf5af2", "#40c8e0", "#ffd60a"]
	width: size; height: size

	readonly property string appIcon: note ? String(note.appIcon || (Shell.entryFor(note.desktopEntry) || {}).icon || "") : ""
	// An icon that cannot be found would draw as a broken picture: the symbol tile stands in for it.
	readonly property bool hasIcon: appIcon !== "" && (face.mine !== "" || face.tileShaped || Quickshell.iconPath(appIcon, true) !== "")
	AppIcon {
		id: face
		visible: av.photo === "" && av.letters === "" && av.hasIcon
		anchors.fill: parent; size: av.size
		icon: av.appIcon
	}
	IslandSymbol {
		visible: av.photo === "" && av.letters === "" && !av.hasIcon
		note: av.note; size: av.size
	}
	Rectangle {
		visible: av.photo !== "" || av.letters !== ""
		anchors.fill: parent; radius: av.size / 2; clip: true
		color: av.letters !== "" ? av.hues[(av.letters.charCodeAt(0) + av.letters.length) % av.hues.length] : "#2b2d36"
		Text { visible: av.letters !== ""; anchors.centerIn: parent; text: av.letters; color: "#ffffff"; font { family: Theme.font; pixelSize: av.size * 0.4; weight: Font.DemiBold } }
		Image { visible: av.photo !== ""; anchors.fill: parent; source: av.photo; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 128); layer.enabled: false }
	}
	// the app's badge on a sender photo
	AppIcon {
		visible: (av.photo !== "" || av.letters !== "") && av.hasIcon
		anchors { right: parent.right; bottom: parent.bottom; rightMargin: -3; bottomMargin: -3 }
		size: av.size * 0.42
		icon: av.appIcon
	}
	IslandSymbol {
		visible: (av.photo !== "" || av.letters !== "") && !av.hasIcon
		anchors { right: parent.right; bottom: parent.bottom; rightMargin: -3; bottomMargin: -3 }
		note: av.note; size: av.size * 0.42
	}
}
