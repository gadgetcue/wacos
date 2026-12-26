import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Wallpaper: pictures to choose from.
ColumnLayout {
	property var win
	id: wpg
	spacing: 0
	property var pictures: []
	Process {
		running: true
		command: ["sh", "-c", "ls -1 /usr/share/wacos/wallpapers/*.jpg /usr/share/wacos/wallpapers/*.png \"$HOME\"/Pictures/*.jpg \"$HOME\"/Pictures/*.png 2>/dev/null"]
		stdout: StdioCollector { onStreamFinished: wpg.pictures = text.split("\n").filter(l => l.length > 0) }
	}
	SetNote { Layout.topMargin: 0; text: "Pictures from your Pictures folder appear here too." }
	Flow {
		Layout.fillWidth: true
		Layout.topMargin: 12
		spacing: 12
		Repeater {
			model: [""].concat(wpg.pictures)
			Rectangle {
				id: thumb
				required property string modelData
				width: 188; height: 118; radius: 12
				color: SetUi.card
				border.width: Prefs.wallpaper === modelData ? 3 : 0
				border.color: Theme.accent
				clip: true
				Image {
					anchors { fill: parent; margins: 3 }
					source: thumb.modelData === "" ? Qt.resolvedUrl("../assets/wallpaper.jpg") : "file://" + thumb.modelData
					fillMode: Image.PreserveAspectCrop
					sourceSize.width: 376
					asynchronous: true
				}
				MouseArea { anchors.fill: parent; onClicked: Prefs.wallpaper = thumb.modelData }
			}
		}
	}
}
