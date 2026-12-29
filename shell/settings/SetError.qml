import QtQuick
import QtQuick.Layouts
import ".."

// What went wrong with the last action, in red, close to the control it belongs to.
Text {
	Layout.fillWidth: true
	Layout.topMargin: visible ? 8 : 0
	Layout.leftMargin: 2; Layout.rightMargin: 2
	visible: text.length > 0
	color: Theme.dark ? "#ff6961" : "#d70015"
	wrapMode: Text.Wrap
	font { family: Theme.font; weight: Font.Medium; pixelSize: SetUi.caption }
}
