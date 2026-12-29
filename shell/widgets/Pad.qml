import QtQuick
import ".."

// Several lines of text to write in, scrolling when they do not fit.
Flickable {
	id: pad
	property alias text: edit.text
	property string hint: ""
	property real px: 15
	property color ink: WidgetStore.ink
	property color hintInk: WidgetStore.dim
	signal typed(string text)
	clip: true
	contentWidth: width; contentHeight: Math.max(height, edit.contentHeight + 8)
	boundsBehavior: Flickable.StopAtBounds
	function take() { edit.forceActiveFocus() }
	function follow() { const r = edit.cursorRectangle; if (r.y < contentY) contentY = r.y; else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height }
	Para { visible: edit.text === ""; width: pad.width; height: 40; px: pad.px; color: pad.hintInk; text: pad.hint }
	TextEdit {
		id: edit
		width: pad.width; height: Math.max(pad.height, contentHeight)
		wrapMode: TextEdit.Wrap
		color: pad.ink; selectionColor: "#0a84ff"; selectedTextColor: "#ffffff"
		font { family: Theme.font; weight: Font.Medium; pixelSize: Math.round(pad.px) }
		onTextChanged: if (activeFocus) pad.typed(text)
		onCursorRectangleChanged: pad.follow()
	}
}
