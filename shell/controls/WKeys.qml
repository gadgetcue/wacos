import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../lib/Keys.js" as Names

// A field that records a keyboard shortcut: click it, then press the keys. Escape leaves it as it was, Delete clears it.
Rectangle {
	id: f
	property int value: 0
	property bool wait: false
	property string hint: ""
	signal picked(int value)
	implicitWidth: Math.max(130, label.implicitWidth + 28); implicitHeight: 28
	width: implicitWidth; height: implicitHeight
	radius: 14
	color: wait ? Qt.alpha(Theme.accent, 0.18) : Theme.dark ? Qt.rgba(1, 1, 1, ma.containsMouse ? 0.16 : 0.09) : Qt.rgba(0, 0, 0, ma.containsMouse ? 0.10 : 0.055)
	border { width: wait || activeFocus ? 2 : 0; color: Theme.accent }
	opacity: enabled ? 1 : 0.43
	activeFocusOnTab: true
	onFocusChanged: if (!focus) wait = false
	// While it waits, combinations that already do something arrive here in place of doing it.
	ShortcutInhibitor { window: f.QsWindow.window; enabled: f.wait && f.QsWindow.window !== null }
	Text {
		id: label
		anchors.centerIn: parent
		text: f.wait ? (f.hint || "Press the keys") : (f.value ? Names.text(f.value) : "None")
		color: f.value || f.wait ? Theme.text : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
	}
	MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { f.hint = ""; f.forceActiveFocus(); f.wait = !f.wait } }
	Keys.onPressed: e => {
		if (!f.wait) { if (e.key === Qt.Key_Space || e.key === Qt.Key_Return) { f.hint = ""; f.wait = true; e.accepted = true } return }
		e.accepted = true
		if (e.key === Qt.Key_Escape && !e.modifiers) { f.wait = false; return }
		if ((e.key === Qt.Key_Backspace || e.key === Qt.Key_Delete) && !e.modifiers) { f.wait = false; f.picked(0); return }
		const n = Names.number(e.key, e.modifiers)
		if (!n) return
		if (!Names.fits(n)) { f.hint = "Add Control, Alt or Super"; return }
		f.wait = false
		f.picked(n)
	}
}
