import QtQuick
import QtQuick.Layouts

// Building blocks for System Settings pages kept in files of their own (Wallpaper, Screen Saver). They look the same
// as the ones inside Settings.qml. Use them as SetBits.Group, SetBits.Row and so on.
Item {
	// A rounded card holding rows.
	component Group: Rectangle {
		default property alias rows: inner.data
		property string title: ""
		Layout.fillWidth: true
		Layout.topMargin: title ? 30 : 14
		implicitHeight: inner.implicitHeight
		radius: 12
		color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.8)
		border.width: Theme.dark ? 0 : 1
		border.color: Theme.line
		Text {
			visible: parent.title.length > 0
			anchors { bottom: parent.top; bottomMargin: 6; left: parent.left; leftMargin: 12 }
			text: parent.title; color: Theme.text2
			font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
		}
		ColumnLayout { id: inner; anchors { left: parent.left; right: parent.right } spacing: 0 }
	}

	// One option: a label (and a line under it), then its control on the right. "link" rows show a chevron and click.
	component Row: Item {
		id: row
		property string label: ""
		property string detail: ""
		property string value: ""
		property bool first: false
		property bool link: false
		property bool dim: false
		signal clicked()
		default property alias control: slot.data
		Layout.fillWidth: true
		implicitHeight: Math.max(44, labels.implicitHeight + 16)
		opacity: dim ? 0.45 : 1
		Rectangle { visible: !row.first; anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 14 } height: 1; color: Theme.line }
		Rectangle { anchors.fill: parent; radius: 12; visible: row.link && rma.containsMouse; color: Theme.fill; opacity: rma.pressed ? 1 : 0.6 }
		MouseArea { id: rma; anchors.fill: parent; enabled: row.link && !row.dim; hoverEnabled: true; onClicked: row.clicked() }
		Column {
			id: labels
			anchors { left: parent.left; leftMargin: 14; right: slot.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
			Text { width: parent.width; text: row.label; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 13 } }
			Text { width: parent.width; visible: row.detail.length > 0; text: row.detail; color: Theme.text2; wrapMode: Text.Wrap; font { family: Theme.font; pixelSize: 11 } }
		}
		RowLayout {
			id: slot
			anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
			spacing: 8
			Text { visible: row.value.length > 0; text: row.value; color: Theme.text2; elide: Text.ElideMiddle; Layout.maximumWidth: 260; font { family: Theme.font; pixelSize: 13 } }
			Ico { visible: row.link; name: "chevron"; size: 13; stroke: 2.2; color: Theme.text2 }
		}
	}

	component Switch: Rectangle {
		id: sw
		property bool on: false
		signal toggled(bool value)
		width: 40; height: 24; radius: 12
		color: on ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(0, 0, 0, 0.16))
		Behavior on color { ColorAnimation { duration: Theme.fast } }
		Rectangle {
			width: 20; height: 20; radius: 10; y: 2
			x: sw.on ? 18 : 2
			color: "#ffffff"
			Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
		}
		MouseArea { anchors { fill: parent; margins: -4 } onClicked: sw.toggled(!sw.on) }
	}

	component Button: Rectangle {
		id: b
		property string text: ""
		property bool primary: false
		signal clicked()
		width: bt.implicitWidth + 26; height: 26; radius: 13
		color: primary ? Theme.accent : (bma.containsMouse ? Theme.fillStrong : Theme.fill)
		scale: bma.pressed ? 0.97 : 1
		Text { id: bt; anchors.centerIn: parent; text: b.text; color: b.primary ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
		MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
	}

	// A pop-up button: shows the chosen label, opens Settings' own pop-up list. options: [[value, label], ...]
	component Pick: Rectangle {
		id: pop
		property var options: []
		property var value
		property var host: null    // the Settings window (has "dropdown")
		property Item area: null   // the item the pop-up list is placed in
		signal picked(var v)
		width: Math.min(260, popText.implicitWidth + 44); height: 26; radius: 13
		color: pma.containsMouse ? Theme.fillStrong : Theme.fill
		readonly property string shown: { for (const o of options) if (String(o[0]) === String(value)) return o[1]; return value === undefined || value === null ? "" : String(value) }
		Text { id: popText; x: 12; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; text: pop.shown; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
		Ico { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "caret"; size: 13; stroke: 2.2; color: Theme.text2 }
		MouseArea {
			id: pma; anchors.fill: parent; hoverEnabled: true
			onClicked: {
				if (!pop.host || !pop.area) return
				const at = pop.mapToItem(pop.area, 0, pop.height + 4)
				pop.host.dropdown = { x: at.x, y: at.y, width: pop.width, options: pop.options, value: pop.value, choose: v => pop.picked(v) }
			}
		}
	}

	component Slider: Item {
		id: sl
		property real value: 0
		signal moved(real v)
		width: 200; height: 24
		Rectangle {
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width; height: 6; radius: 3
			color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
			Rectangle { width: knob.x + 10; height: 6; radius: 3; color: Theme.accent }
		}
		Rectangle {
			id: knob
			width: 20; height: 20; radius: 10; y: 2
			x: Math.max(0, Math.min(1, sl.value)) * (sl.width - 20)
			color: "#ffffff"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.18)
		}
		MouseArea {
			anchors.fill: parent
			function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 10) / (width - 20)))) }
			onPressed: e => set(e)
			onPositionChanged: e => set(e)
		}
	}

	// A typed value; "done" fires on Return or when the field loses the keyboard.
	component Field: Rectangle {
		id: fld
		property alias text: input.text
		property string hint: ""
		signal done(string text)
		width: 200; height: 26; radius: 8
		color: Theme.fill
		border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
		TextInput {
			id: input
			anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
			verticalAlignment: TextInput.AlignVCenter
			color: Theme.text; selectionColor: Theme.highlight; clip: true
			font { family: Theme.font; pixelSize: 12 }
			onEditingFinished: fld.done(text)
		}
		Text { anchors { fill: parent; leftMargin: 9 } verticalAlignment: Text.AlignVCenter; visible: input.text.length === 0; text: fld.hint; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
	}

	component Note: Text {
		Layout.fillWidth: true
		Layout.topMargin: 8
		Layout.leftMargin: 12
		Layout.rightMargin: 12
		wrapMode: Text.Wrap
		color: Theme.text2
		font { family: Theme.font; pixelSize: 12 }
	}

	// A heading above a strip of tiles, with "Show All (n)" at the right.
	component Head: Item {
		id: head
		property string title: ""
		property string more: ""
		signal moreClicked()
		Layout.fillWidth: true
		Layout.topMargin: 22
		implicitHeight: 24
		Text { anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom; bottomMargin: 4 } text: head.title; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
		Text {
			visible: head.more.length > 0
			anchors { right: parent.right; rightMargin: 4; bottom: parent.bottom; bottomMargin: 4 }
			text: head.more; color: mma.containsMouse ? Theme.text : Theme.text2
			font { family: Theme.font; pixelSize: 12 }
			MouseArea { id: mma; anchors { fill: parent; margins: -6 } hoverEnabled: true; onClicked: head.moreClicked() }
		}
	}
}
