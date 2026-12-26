import QtQuick
import ".."

// Every button on a widget: a capsule with a faint fill, blue for the one main action. It rises a little under the
// pointer and shrinks while pressed, as MacDock's PressFx does.
Rectangle {
	id: pill
	property string text: ""
	property bool primary: false
	property real px: 13
	property color tint: primary ? "#0a84ff" : WidgetStore.faint
	property color inkColor: WidgetStore.ink
	property string icon: ""
	signal clicked()
	radius: Math.min(width, height) / 2
	color: tint
	scale: !WidgetStore.pressMotion ? 1 : ma.pressed ? 0.95 : ma.containsMouse ? 1.03 : 1
	opacity: ma.pressed ? 0.8 : 1
	Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
	Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: ma.containsMouse && !ma.pressed ? 0.08 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
	T { visible: pill.icon === ""; anchors.fill: parent; px: pill.px; bold: true; align: 1; text: pill.text; color: pill.primary ? "#ffffff" : pill.inkColor }
	Ico { visible: pill.icon !== ""; anchors.centerIn: parent; name: pill.icon; size: Math.min(pill.width, pill.height) * 0.5; color: pill.primary ? "#ffffff" : pill.inkColor }
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
}
