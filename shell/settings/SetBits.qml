import QtQuick
import QtQuick.Layouts
import ".."
import "../controls"

// Short names the Wallpaper and Screen Saver pages use for the shared Settings cards, rows and controls.
Item {
	component Group: SetGroup {}

	component Row: SetRow {
		property bool link: false
		property bool dim: false
		go: link
		enabled: !dim
		opacity: dim ? 0.45 : 1
	}

	component Switch: WSwitch {}
	component Button: WButton {}
	component Pick: WPopUp {}
	component Slider: WSlider { width: 200 }

	// A typed value; "done" fires on Return or when the field loses the keyboard.
	component Field: WField {
		id: fld
		property string hint: ""
		signal done(string text)
		width: 200
		placeholder: hint
		onEdited: fld.done(fld.text)
	}

	component Note: SetNote {}

	// A heading above a strip of tiles, with "Show All (n)" at the right.
	component Head: Item {
		id: head
		property string title: ""
		property string more: ""
		signal moreClicked()
		Layout.fillWidth: true
		Layout.topMargin: 22
		implicitHeight: 24
		Text { anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom; bottomMargin: 4 } text: head.title; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
		Text {
			visible: head.more.length > 0
			anchors { right: parent.right; rightMargin: 4; bottom: parent.bottom; bottomMargin: 4 }
			text: head.more; color: mma.containsMouse ? Theme.text : Theme.text2
			font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
			MouseArea { id: mma; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: head.moreClicked() }
		}
	}
}
