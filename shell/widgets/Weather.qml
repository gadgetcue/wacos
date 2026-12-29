import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Weather: conditions now, the coming hours and the week. The figures come from the same file the Weather app keeps.
Family {
	id: fam
	tiles: ({ weather: tile })
	views: ({ weather: view })
	readonly property var w: WidgetData.weather
	readonly property bool have: !!w && !!w.current && !!w.daily
	readonly property int hour0: WidgetData.weatherHour
	function temp(c) { return c === undefined || c === null ? "" : WidgetData.deg(c) + "°" }
	function hourWord(k) { const h = parseInt(String(fam.w.hourly.time[k]).slice(11, 13)); return k === fam.hour0 ? "Now" : WidgetData.h24 ? W.pad(h) : (h % 12 === 0 ? 12 : h % 12) + (h < 12 ? "AM" : "PM") }
	function dayWord(k) { return k === 0 ? "Today" : W.days[W.localDay(fam.w.daily.time[k]).getDay()].slice(0, 3) }
	readonly property real weekLow: have ? Math.min.apply(null, w.daily.temperature_2m_min) : 0
	readonly property real weekHigh: have ? Math.max.apply(null, w.daily.temperature_2m_max) : 1
	function clockOf(iso) { const h = parseInt(String(iso).slice(11, 13)), m = String(iso).slice(14, 16); return WidgetData.h24 ? W.pad(h) + ":" + m : (h % 12 === 0 ? 12 : h % 12) + ":" + m + (h < 12 ? " AM" : " PM") }

	component Hours: Row {
		id: hr
		property int count: 6
		property real cw: 50
		Repeater {
			model: fam.have && fam.w.hourly ? hr.count : 0
			Item {
				required property int index
				readonly property int slot: fam.hour0 + index   // not "k": Sky has its own
				width: hr.cw; height: 66
				T { width: parent.width; height: 14; px: 10.5; bold: true; align: 1; color: WidgetStore.dim; text: fam.hourWord(parent.slot) }
				Sky { x: (parent.width - width) / 2; y: 19; k: 0.82; code: fam.w.hourly.weather_code[parent.slot] || 0; day: fam.w.hourly.is_day ? fam.w.hourly.is_day[parent.slot] === 1 : true }
				T { y: 46; width: parent.width; height: 18; px: 13; bold: true; align: 1; text: fam.temp(fam.w.hourly.temperature_2m[parent.slot]) }
			}
		}
	}
	component Days: Column {
		id: dy
		property int count: 5
		property real rowH: 28
		Repeater {
			model: fam.have ? Math.min(dy.count, fam.w.daily.time.length) : 0
			Item {
				required property int index
				readonly property real lo: fam.w.daily.temperature_2m_min[index]
				readonly property real hi: fam.w.daily.temperature_2m_max[index]
				readonly property real span: Math.max(1, fam.weekHigh - fam.weekLow)
				width: dy.width; height: dy.rowH
				T { width: 52; height: parent.height; px: 13; bold: true; text: fam.dayWord(index) }
				Sky { x: 58; y: (parent.height - height) / 2; k: 0.72; code: fam.w.daily.weather_code[index] || 0 }
				T { x: 88; width: 36; height: parent.height; px: 13; align: 2; color: WidgetStore.dim; text: fam.temp(lo) }
				Rectangle { x: 132; y: parent.height / 2 - 2.5; width: parent.width - 132 - 44; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.14)
					Rectangle { x: parent.width * (lo - fam.weekLow) / span; width: Math.max(6, parent.width * (hi - lo) / span); height: 5; radius: 2.5
						gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#64d2ff" } GradientStop { position: 1; color: "#ff9f0a" } } } }
				T { x: parent.width - 38; width: 38; height: parent.height; px: 13; bold: true; align: 2; text: fam.temp(hi) }
			}
		}
	}

	Component {
		id: tile
		Item {
			id: d
			visible: true
			// nothing fetched yet: MacDock's cloud, the name and why
			Item {
				visible: !fam.have; anchors.fill: parent
				Sky { x: (d.width - width) / 2; y: d.height / 2 - 40; k: 1.6; code: 2; day: true }
				T { y: d.height / 2 + 4; width: d.width; height: 20; px: 15; bold: true; align: 1; text: "Weather" }
				T { x: 8; y: d.height / 2 + 26; width: d.width - 16; height: 18; px: 11.5; align: 1; color: WidgetStore.dim; text: WidgetData.weatherStatus }
			}
			Item {
				visible: fam.have
				anchors.fill: parent
				T { x: 16; y: 12; width: (fam.sz === 0 ? d.width : 180) - 32; height: 18; px: 13; bold: true; text: fam.have ? fam.w.place.name : "" }
				T { x: 14; y: 28; width: 130; height: 50; px: 42; text: fam.have ? fam.temp(fam.w.current.temperature_2m) : "" }
				// small and large: picture and words under the temperature; medium: on the right
				Sky { x: fam.sz === 0 ? 16 : d.width - 16 - width; y: fam.sz === 0 ? 86 : 14; k: fam.sz === 0 ? 0.9 : 1; code: fam.have ? fam.w.current.weather_code : 0; day: fam.have ? fam.w.current.is_day !== 0 : true }
				T { x: fam.sz === 0 ? 16 : d.width - 196; y: fam.sz === 0 ? 112 : 42; width: fam.sz === 0 ? d.width - 32 : 180; height: 16; px: 12; bold: true; align: fam.sz === 0 ? 0 : 2; text: fam.have ? W.condition(fam.w.current.weather_code) : "" }
				T { x: fam.sz === 0 ? 16 : d.width - 196; y: fam.sz === 0 ? 128 : 58; width: fam.sz === 0 ? d.width - 32 : 180; height: 16; px: 12; align: fam.sz === 0 ? 0 : 2; color: WidgetStore.dim
					text: fam.have ? "H:" + fam.temp(fam.w.daily.temperature_2m_max[0]) + " L:" + fam.temp(fam.w.daily.temperature_2m_min[0]) : "" }
				Hours { visible: fam.sz !== 0; x: 14; y: 86; count: 6; cw: (d.width - 28) / 6 }
				Rectangle { visible: fam.sz === 2; x: 16; y: 162; width: d.width - 32; height: 1; color: WidgetStore.hair }
				Days { visible: fam.sz === 2; x: 16; y: 170; width: d.width - 32; count: 6; rowH: 27 }
			}
		}
	}
	Component {
		id: view
		Item {
			id: v
			Empty { visible: !fam.have; y: 220; text: WidgetData.weatherStatus }
			Item {
				visible: fam.have
				anchors.fill: parent
				T { x: 24; y: 20; width: 300; height: 28; px: 22; bold: true; text: fam.have ? fam.w.place.name : "" }
				T { x: 24; y: 48; width: 300; height: 18; px: 13; color: WidgetStore.dim; text: fam.have ? W.condition(fam.w.current.weather_code) + ", feels like " + fam.temp(fam.w.current.apparent_temperature) : "" }
				T { x: v.width - 204; y: 14; width: 120; height: 60; px: 50; align: 2; text: fam.have ? fam.temp(fam.w.current.temperature_2m) : "" }
				Sky { x: v.width - 24 - width; y: 20; k: 1.7; code: fam.have ? fam.w.current.weather_code : 0; day: fam.have ? fam.w.current.is_day !== 0 : true }
				Rectangle { x: 20; y: 86; width: v.width - 40; height: 92; radius: 18; color: Qt.rgba(1, 1, 1, 0.07) }
				Hours { x: 26; y: 100; count: 9; cw: (v.width - 52) / 9 }
				Rectangle { x: 20; y: 188; width: v.width - 40; height: 252; radius: 18; color: Qt.rgba(1, 1, 1, 0.07) }
				Days { x: 36; y: 196; width: v.width - 72; count: 7; rowH: 34 }
				Row {
					x: 20; y: 450; spacing: 10
					Repeater {
						model: fam.have ? [
							{ name: "Humidity", value: Math.round(fam.w.current.relative_humidity_2m) + "%" },
							{ name: "Wind", value: Prefs.opt("weather-wind", "kmh") === "mph" ? Math.round(fam.w.current.wind_speed_10m * 0.621) + " mph" : Math.round(fam.w.current.wind_speed_10m) + " km/h" },
							{ name: "Sunrise", value: fam.w.daily.sunrise ? fam.clockOf(fam.w.daily.sunrise[0]) : "" },
							{ name: "Sunset", value: fam.w.daily.sunset ? fam.clockOf(fam.w.daily.sunset[0]) : "" }
						] : []
						Rectangle {
							required property var modelData
							width: (v.width - 40 - 30) / 4; height: 64; radius: 16; color: Qt.rgba(1, 1, 1, 0.07)
							T { x: 12; y: 10; width: parent.width - 24; height: 14; px: 11; color: WidgetStore.dim; text: modelData.name }
							T { x: 12; y: 28; width: parent.width - 24; height: 24; px: 17; bold: true; text: modelData.value }
						}
					}
				}
				T { x: 24; y: v.height - 34; width: v.width - 150; height: 18; px: 11.5; color: WidgetStore.dim; text: fam.have ? "Open-Meteo, updated " + WidgetData.time(new Date(fam.w.fetched || 0)) : "" }
				Pill { x: v.width - 124; y: v.height - 40; width: 100; height: 28; px: 12; text: "Open App"; onClicked: { WidgetData.app("weather"); fam.close() } }
			}
		}
	}
}
