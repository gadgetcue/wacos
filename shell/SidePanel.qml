import QtQuick

// The backdrop of an app's sidebar, as in MacDock: a rounded glass panel that floats inside the
// window, from just under its top edge to just above its bottom, and holds the window buttons.
Rectangle {
	anchors { fill: parent; leftMargin: 8; topMargin: 8; bottomMargin: 8 }
	radius: 12
	color: Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.55)
	border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08) }
	z: -1
}
