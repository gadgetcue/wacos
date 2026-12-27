pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Today's weather for the menu bar and its panel: the city chosen in Settings, or the one the time
// zone is named after, from Open-Meteo. Asked for only while something shows it (see "wanted").
Singleton {
	id: root
	property bool wanted: false
	property var now: null        // Open-Meteo's answer: current and five days
	property string city: ""
	property string note: "Loading…"
	property string zone: ""
	readonly property bool fahrenheit: Prefs.opt("weather-temp", "c") === "f"
	onWantedChanged: if (wanted && now === null) refresh()
	onFahrenheitChanged: if (wanted) refresh()
	Connections { target: Prefs; function onWeatherCityChanged() { root.now = null; if (root.wanted) root.refresh() } }
	Process { running: true; command: ["readlink", "-f", "/etc/localtime"]; stdout: StdioCollector { onStreamFinished: { root.zone = text.trim(); if (root.wanted) root.refresh() } } }
	Timer { interval: 30 * 60 * 1000; repeat: true; running: root.wanted; onTriggered: root.refresh() }

	function sky(c) {
		return c === 0 ? "Clear" : c <= 2 ? "Partly cloudy" : c === 3 ? "Cloudy" : c <= 48 ? "Fog" : c <= 57 ? "Drizzle"
			: c <= 67 ? "Rain" : c <= 77 ? "Snow" : c <= 82 ? "Showers" : c <= 86 ? "Snow showers" : "Thunderstorm"
	}
	function get(url, done) {
		const x = new XMLHttpRequest()
		x.onreadystatechange = () => {
			if (x.readyState !== XMLHttpRequest.DONE) return
			try { done(x.status === 200 ? JSON.parse(x.responseText) : null) } catch (e) { done(null) }
		}
		x.open("GET", url); x.send()
	}
	function refresh() {
		if (zone === "") return
		const name = Prefs.weatherCity !== "" ? Prefs.weatherCity : (zone.split("/").pop() || "").replace(/_/g, " ")
		const offline = "Weather isn’t reachable"
		get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name), g => {
			if (!g || !g.results || !g.results.length) { root.note = offline; return }
			const p = g.results[0]
			root.get("https://api.open-meteo.com/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude +
				"&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto" +
				(root.fahrenheit ? "&temperature_unit=fahrenheit" : ""), f => {
				if (!f || !f.current) { root.note = offline; return }
				root.city = p.name; root.now = f
			})
		})
	}
}
