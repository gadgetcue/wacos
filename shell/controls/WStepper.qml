import QtQuick
import ".."

// A stepper: up and down arrows in one small capsule. It shows no value itself; put it next to the number it changes.
Rectangle {
	id: st
	signal step(int by)
	implicitWidth: 20; implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	radius: 7
	color: Theme.dark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(0, 0, 0, 0.086)
	opacity: enabled ? 1 : 0.43
	Repeater {
		model: [1, -1]
		Item {
			id: half
			required property int modelData
			required property int index
			y: index * st.height / 2; width: st.width; height: st.height / 2
			Rectangle { anchors { fill: parent; margins: 1.5 } radius: 5; color: Theme.dark ? "#ffffff" : "#000000"; opacity: hma.pressed ? 0.22 : hma.containsMouse ? 0.1 : 0 }
			Ico { anchors.centerIn: parent; name: "caret"; size: 11; stroke: 2.4; color: Theme.text; rotation: half.modelData > 0 ? 180 : 0 }
			MouseArea {
				id: hma; anchors.fill: parent; hoverEnabled: true
				onPressed: st.step(half.modelData)
				onPressAndHold: again.start()
				onReleased: again.stop()
				onExited: again.stop()
			}
			Timer { id: again; interval: 70; repeat: true; onTriggered: st.step(half.modelData) }
		}
	}
}
