import QtQuick
import QtQuick.Effects

// A panel that floats over the window from a point: menus, the page menu, downloads, sharing.
// A press outside it sends closed(); whoever owns it then sets open to false.
Item {
	id: pop
	property bool open: false
	property real ax: 0              // the point it hangs from
	property real ay: 0
	property int align: 0            // 0 centred on ax, 1 right edge at ax, -1 left edge at ax
	property real panelWidth: 300
	property real pad: 12
	property real maxHeight: height - ay - 12
	default property alias content: inner.data
	signal closed()
	anchors.fill: parent
	visible: open || panel.opacity > 0
	z: 500
	MouseArea {
		anchors.fill: parent; enabled: pop.open
		acceptedButtons: Qt.AllButtons
		onPressed: pop.closed()
		onWheel: w => w.accepted = true
	}
	RectangularShadow {
		anchors.fill: panel; radius: panel.radius; blur: 36; spread: 0; offset: Qt.vector2d(0, 10)
		color: Qt.rgba(0, 0, 0, Theme.dark ? 0.5 : 0.22); opacity: panel.opacity
	}
	Rectangle {
		id: panel
		width: pop.panelWidth
		height: Math.min(pop.maxHeight, inner.childrenRect.height + 2 * pop.pad)
		x: Math.max(8, Math.min(pop.width - width - 8, pop.align === 0 ? pop.ax - width / 2 : pop.align > 0 ? pop.ax - width : pop.ax))
		y: pop.ay
		radius: 18
		color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.985) : Qt.rgba(0.975, 0.975, 0.985, 0.985)
		opacity: pop.open ? 1 : 0
		scale: pop.open || !Theme.menuAnim ? 1 : 0.97
		property real slide: pop.open ? 0 : -Theme.popSlide
		transform: Translate { y: panel.slide }
		transformOrigin: pop.align === 0 ? Item.Top : pop.align > 0 ? Item.TopRight : Item.TopLeft
		Behavior on opacity { NumberAnimation { duration: pop.open ? Theme.popOpen : Theme.popClose; easing.type: pop.open ? Easing.OutCubic : Easing.Linear } }
		Behavior on scale { NumberAnimation { duration: pop.open ? Theme.popOpen : Theme.popClose; easing.type: pop.open ? Easing.OutCubic : Easing.Linear } }
		Behavior on slide { NumberAnimation { duration: pop.open ? Theme.popOpen : Theme.popClose; easing.type: pop.open ? Easing.OutCubic : Easing.Linear } }
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }
		Flickable {
			anchors { fill: parent; margins: pop.pad }
			contentHeight: inner.childrenRect.height; clip: true
			interactive: contentHeight > height
			Item { id: inner; width: parent.width; height: childrenRect.height }
		}
	}
}
