import QtQuick
import Quickshell
import Quickshell.Widgets

// An application icon from the icon theme, with a neutral fallback.
Item {
	id: root
	property string icon: ""
	property real size: 48
	implicitWidth: size
	implicitHeight: size

	IconImage {
		anchors.fill: parent
		source: Quickshell.iconPath(root.icon || "application-x-executable", "application-x-executable")
		asynchronous: true
		mipmap: true
	}
}
