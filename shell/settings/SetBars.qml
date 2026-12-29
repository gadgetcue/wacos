import QtQuick
import QtQuick.Layouts
import ".."

// A small bar chart inside a card. values: [{ v: 0..1, on }]; "on" bars use tint, the others rest.
// labels stand evenly under the bars, upper names the height of a full bar.
Item {
	id: chart
	property var values: []
	property var labels: []
	property string upper: ""
	property color tint: Theme.accent
	property color rest: Theme.accent
	property int hover: -1
	property var tip: null         // function (index) -> text shown for the bar under the pointer
	Layout.fillWidth: true
	implicitHeight: 168
	Item {
		id: plot
		anchors { fill: parent; leftMargin: 14; rightMargin: 58; topMargin: 18; bottomMargin: 34 }
		Repeater { model: 3; Rectangle { required property int index; y: index * plot.height / 2; width: plot.width; height: 1; color: SetUi.rowLine } }
		Row {
			anchors.fill: parent
			Repeater {
				model: chart.values
				Item {
					id: bar
					required property var modelData
					required property int index
					width: plot.width / Math.max(1, chart.values.length); height: plot.height
					Rectangle {
						anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
						width: Math.max(2, Math.min(34, parent.width * 0.62)); height: Math.max(bar.modelData.v > 0 ? 2 : 0, plot.height * Math.min(1, bar.modelData.v))
						radius: Math.min(3, width / 2); color: bar.modelData.on ? chart.tint : chart.rest
						opacity: chart.hover < 0 || chart.hover === bar.index ? 1 : 0.55
					}
					HoverHandler { onHoveredChanged: chart.hover = hovered ? bar.index : (chart.hover === bar.index ? -1 : chart.hover) }
				}
			}
		}
		Text { anchors { left: parent.right; leftMargin: 8; verticalCenter: parent.top } text: chart.upper; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		Text { anchors { left: parent.right; leftMargin: 8; verticalCenter: parent.bottom } text: "0"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
	}
	Repeater {
		model: chart.labels
		Text {
			required property string modelData
			required property int index
			readonly property bool ends: chart.labels.length !== chart.values.length      // marks along a line, not one for each bar
			y: chart.height - 26
			x: plot.x + (ends ? plot.width * index / Math.max(1, chart.labels.length - 1) - width * index / Math.max(1, chart.labels.length - 1) : plot.width * (index + 0.5) / chart.labels.length - width / 2)
			text: modelData; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
		}
	}
	Text {
		visible: chart.hover >= 0 && chart.tip !== null
		anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 1 }
		text: visible ? chart.tip(chart.hover) : ""; color: SetUi.text; font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
	}
}
