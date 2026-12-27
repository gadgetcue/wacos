// A capsule that holds toolbar buttons side by side.
import QtQuick

Rectangle {
	default property alias inner: groupRow.data
	height: 32; width: groupRow.implicitWidth + 4; radius: 16; color: Theme.fill
	Row { id: groupRow; x: 2; y: 2 }
}
