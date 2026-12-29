import QtQuick

// A sheet over the window's content: the content dims and a rounded card drops in from just above its place.
// Fill the window with it; put the sheet's content inside. Esc and a click outside close it.
Item {
	id: root
	anchors.fill: parent
	z: 800
	property bool open: false
	property int cardWidth: 380
	property int cardHeight: 300
	default property alias content: inner.data
	signal dismissed()
	visible: dim.opacity > 0.01
	function close() { open = false; dismissed() }
	Shortcut { sequence: "Escape"; enabled: root.open; onActivated: root.close() }
	Rectangle { id: dim; anchors.fill: parent; color: "#000000"; opacity: root.open ? 0.32 : 0; Behavior on opacity { NumberAnimation { duration: root.open ? Theme.sheetOpen : Theme.sheetClose } } }
	MouseArea { anchors.fill: parent; enabled: root.open; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: w => w.accepted = true; onClicked: root.close() }
	Rectangle {
		id: card
		width: Math.min(root.cardWidth, root.width - 24); height: Math.min(root.cardHeight, root.height - 24)
		anchors.horizontalCenter: parent.horizontalCenter
		y: (root.height - height) / 2
		property real drop: root.open ? 0 : -20
		transform: Translate { y: card.drop }
		radius: 22
		color: Theme.dark ? Qt.rgba(0.15, 0.155, 0.18, 0.98) : Qt.rgba(0.97, 0.975, 0.985, 0.98)
		border { width: 1; color: Theme.line }
		opacity: root.open ? 1 : 0
		Behavior on drop { NumberAnimation { duration: root.open ? Theme.sheetOpen : Theme.sheetClose; easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }
		Behavior on opacity { NumberAnimation { duration: root.open ? Theme.sheetOpen : Theme.sheetClose; easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
		Item { id: inner; anchors.fill: parent; focus: root.open; Keys.onEscapePressed: root.close() }
	}
}
