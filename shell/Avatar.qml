import "lib/Paths.js" as Paths
import QtQuick
import Quickshell

// The picture of the person signed in: chosen in Settings > Users & Groups, shown there, in the Settings sidebar and on
// the lock screen. Prefs.opt("face"): { kind: "mono" | "emoji" | "photo", value, tint, stamp }.
Item {
	id: av
	property real size: 42
	property var face: Prefs.opt("face", { kind: "mono" })
	property string name: Shell.displayName
	readonly property color tint: face.tint || Theme.accent
	implicitWidth: size; implicitHeight: size
	width: size; height: size
	Rectangle {
		anchors.fill: parent; radius: width / 2
		gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(av.tint, 1.25) } GradientStop { position: 1; color: av.tint } }
		visible: av.face.kind !== "photo" || pic.status !== Image.Ready
		Text {
			anchors.centerIn: parent
			text: av.face.kind === "emoji" ? av.face.value : av.name.charAt(0).toUpperCase()
			color: "#ffffff"; font { family: Theme.font; pixelSize: av.size * (av.face.kind === "emoji" ? 0.56 : 0.45); weight: Font.Bold }
		}
	}
	// The photo is stored round (transparent corners), so it needs no mask here.
	Image {
		id: pic
		anchors.fill: parent
		visible: av.face.kind === "photo"
		source: av.face.kind === "photo" ? Paths.url(Quickshell.env("HOME") + "/.face.png") + "?" + (av.face.stamp || 0) : ""
		cache: false; smooth: true; mipmap: true; fillMode: Image.PreserveAspectCrop
	}
}
