import QtQuick
import ".."
import "../lib/Widgets.js" as W

// One widget's content, with no window or background of its own: a tile (size 0 small 164x164, 1 medium 344x164,
// 2 large 344x344) or, with detail set, the large view (520x560). The Dynamic Island shows the same files.
Item {
	id: face
	property string type: ""
	property int size: 0
	property string conf: ""        // the widget's own text or settings
	property bool detail: false
	property bool preview: false    // in the gallery: nothing on it can be clicked
	signal edited(string data)      // the widget changed its own data
	signal closeRequested()         // a large view asks to be closed
	signal openRequested()          // a tile asks for its large view
	readonly property string family: W.family(type)
	Loader {
		id: body
		anchors.fill: parent
		source: face.family === "" ? "" : face.family + ".qml"
		onLoaded: { item.host = face }
	}
	Binding { target: body.item; property: "type"; value: face.type; when: body.status === Loader.Ready }
	Binding { target: body.item; property: "size"; value: face.size; when: body.status === Loader.Ready }
	Binding { target: body.item; property: "conf"; value: face.conf; when: body.status === Loader.Ready }
	Binding { target: body.item; property: "detail"; value: face.detail; when: body.status === Loader.Ready }
	// A preview must not react to the pointer.
	MouseArea { anchors.fill: parent; visible: face.preview; hoverEnabled: true; acceptedButtons: Qt.NoButton }
}
