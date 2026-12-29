import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Menu Bar > Weather & World Clock: the city, the units, and the cities the World Clock shows.
ColumnLayout {
	id: wx
	property var win
	spacing: 0
	property var zones: []
	readonly property var clocks: Prefs.opt("worldclock-zones", ["America/Los_Angeles", "America/New_York", "Europe/London", "Asia/Kolkata", "Asia/Tokyo"])
	function name(zone) { return String(zone).split("/").pop().replace(/_/g, " ") }
	Process {
		running: true
		command: ["wacos-setting", "options", "timezone"]
		stdout: StdioCollector { onStreamFinished: { try { wx.zones = JSON.parse(text) } catch (e) {} } }
	}
	SetGroup {
		atTop: true
		title: "Weather"
		SetRow {
			first: true; label: "City"; detail: "Empty: the city your time zone is named after."
			WField { text: Prefs.weatherCity; placeholder: "Automatic"; onEdited: Prefs.weatherCity = text.trim() }
		}
		SetRow { label: "Temperature"; WPopUp { options: [["c", "Celsius"], ["f", "Fahrenheit"]]; value: Prefs.opt("weather-temp", "c"); onPicked: v => Prefs.setOpt("weather-temp", v) } }
		SetRow { label: "Wind speed"; WPopUp { options: [["kmh", "km/h"], ["mph", "mph"]]; value: Prefs.opt("weather-wind", "kmh"); onPicked: v => Prefs.setOpt("weather-wind", v) } }
	}
	SetGroup {
		title: "World Clock"
		Repeater {
			model: wx.clocks
			SetRow {
				required property var modelData
				required property int index
				first: index === 0
				label: wx.name(modelData); detail: modelData
				WButton { text: "Remove"; onClicked: Prefs.setOpt("worldclock-zones", wx.clocks.filter(z => z !== modelData)) }
			}
		}
		SetRow {
			first: wx.clocks.length === 0; label: "Add a city"
			WPopUp {
				options: [["", "Choose…"]].concat(wx.zones.filter(z => wx.clocks.indexOf(z[0]) < 0))
				value: ""
				onPicked: v => { if (v) Prefs.setOpt("worldclock-zones", wx.clocks.concat([v])) }
			}
		}
	}
}
