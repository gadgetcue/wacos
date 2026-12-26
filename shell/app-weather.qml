//@ pragma UseQApplication
//@ pragma AppId org.wacos.Weather
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes

// Weather: a sidebar of cities with search, and for each the sky, the hourly and 10-day forecasts and the
// condition tiles. Data from Open-Meteo (no account, no key); only the city's position is sent.
ShellRoot {
	AppWindow {
		id: win
		title: "Weather"
		implicitWidth: 980
		implicitHeight: 680
		minimumSize: Qt.size(680, 440)

		AppStore { id: db; name: "weather" }
		function set(key, value) { const e = Object.assign({}, db.extra); e[key] = value; db.extra = e }
		readonly property var cities: db.extra.cities || []
		property int current: 0
		readonly property var city: cities.length > 0 ? cities[Math.min(current, cities.length - 1)] : null
		readonly property bool fahrenheit: Prefs.opt("weather-temp", "c") === "f"
		readonly property bool mph: Prefs.opt("weather-wind", "kmh") === "mph"
		readonly property bool h24: Prefs.opt("clock-24h", false)
		property var feeds: ({})      // by "lat,lon": the forecast, or { error: true }
		property bool sidebarShown: true
		readonly property string api: Quickshell.env("WACOS_WEATHER_API") || "https://api.open-meteo.com/v1/forecast"
		readonly property string geoApi: Quickshell.env("WACOS_WEATHER_GEO") || "https://geocoding-api.open-meteo.com/v1/search"
		readonly property string airApi: Quickshell.env("WACOS_WEATHER_AIR") || "https://air-quality-api.open-meteo.com/v1/air-quality"

		function key(c) { return c.lat.toFixed(2) + "," + c.lon.toFixed(2) }
		function feed(c) { return c ? feeds[key(c)] : undefined }
		readonly property var now: feed(city)
		function get(url, done) {
			const r = new XMLHttpRequest()
			r.onreadystatechange = () => { if (r.readyState === XMLHttpRequest.DONE) { try { done(r.status === 200 ? JSON.parse(r.responseText) : null) } catch (e) { done(null) } } }
			r.open("GET", url); r.send()
		}
		function put(c, value) { const f = Object.assign({}, feeds); f[key(c)] = value; feeds = f }
		function load(c) {
			const at = "latitude=" + c.lat + "&longitude=" + c.lon
			if (feed(c) && feed(c).error) put(c, undefined)
			get(api + "?" + at + "&timezone=auto&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,wind_gusts_10m,wind_direction_10m,surface_pressure,visibility,dew_point_2m,uv_index,precipitation"
				+ "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=25"
				+ "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,precipitation_sum,sunrise,sunset,uv_index_max&forecast_days=10", f => {
				if (!f || !f.current) { if (!feed(c)) put(c, { error: true }); return }
				f.fetched = Date.now()
				f.aqi = feed(c) && feed(c).aqi !== undefined ? feed(c).aqi : -1
				put(c, f); share(c)
				get(airApi + "?current=us_aqi&" + at, a => { if (a && a.current && feed(c) && !feed(c).error) { const g = Object.assign({}, feed(c)); g.aqi = a.current.us_aqi; put(c, g); share(c) } })
			})
		}
		function refresh() { for (const c of cities) load(c) }
		Timer { interval: 900000; running: true; repeat: true; onTriggered: win.refresh() }
		Component.onCompleted: {
			Quickshell.execDetached(["mkdir", "-p", cacheDir])
			if (cities.length > 0) { refresh(); return }
			// First start: the city set for the desktop's weather, or the city of the time zone.
			const tz = zoneCity()
			const name = Prefs.weatherCity !== "" ? Prefs.weatherCity : tz
			get(geoApi + "?count=1&name=" + encodeURIComponent(name), g => {
				const p = g && g.results && g.results[0]
				if (p) addCity(p); else firstFailed = true
			})
		}
		property bool firstFailed: false
		function zoneCity() { const z = Quickshell.env("TZ") || tzName.text().trim(); return (z.split("/").pop() || "London").replace(/_/g, " ") }
		// The first city's forecast is also kept for the desktop's weather widgets.
		readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/wacos"
		FileView { id: cacheFile; path: win.cacheDir + "/weather.json"; printErrors: false }
		function share(c) {
			const f = feed(c)
			if (!f || f.error || cities.length === 0 || key(cities[0]) !== key(c)) return
			cacheFile.setText(JSON.stringify({ place: { name: c.name, lat: c.lat, lon: c.lon }, current: f.current, hourly: f.hourly, daily: f.daily, utc_offset_seconds: f.utc_offset_seconds, aqi: f.aqi, fetched: f.fetched }))
		}
		FileView { id: tzName; path: "/etc/timezone"; blockLoading: true; printErrors: false }
		function addCity(p) {
			const c = { name: p.name, region: [p.admin1, p.country].filter(x => x && x !== p.name).join(", "), lat: p.latitude, lon: p.longitude }
			if (cities.some(x => key(x) === key(c))) { current = cities.findIndex(x => key(x) === key(c)); return }
			set("cities", cities.concat([c])); current = cities.length - 1; load(c)
		}
		function removeCity(i) { const l = cities.slice(); l.splice(i, 1); set("cities", l); current = Math.max(0, Math.min(current, l.length - 1)) }

		// ---- Words and numbers ---------------------------------------------------------------------
		function deg(c) { return c === undefined || c === null ? "—" : Math.round(fahrenheit ? c * 9 / 5 + 32 : c) + "°" }
		function speed(kmh) { return mph ? Math.round(kmh * 0.621) + " mph" : Math.round(kmh) + " km/h" }
		function kind(code) { return code === 0 || code === 1 ? "clear" : code === 2 ? "partly" : code === 3 ? "cloud" : code <= 48 ? "fog" : code <= 67 ? "rain" : code <= 77 ? "snow" : code <= 82 ? "rain" : code <= 86 ? "snow" : "storm" }
		function words(code) {
			const t = { 0: "Clear", 1: "Mostly Clear", 2: "Partly Cloudy", 3: "Cloudy", 45: "Fog", 48: "Freezing Fog", 51: "Light Drizzle", 53: "Drizzle", 55: "Heavy Drizzle", 56: "Freezing Drizzle", 57: "Freezing Drizzle",
				61: "Light Rain", 63: "Rain", 65: "Heavy Rain", 66: "Freezing Rain", 67: "Freezing Rain", 71: "Light Snow", 73: "Snow", 75: "Heavy Snow", 77: "Snow Grains", 80: "Showers", 81: "Showers", 82: "Heavy Showers",
				85: "Snow Showers", 86: "Snow Showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm" }
			return t[code] || "—"
		}
		function hourText(iso) { const h = parseInt(iso.substr(11, 2)); return h24 ? (h < 10 ? "0" : "") + h : ((h + 11) % 12 + 1) + (h < 12 ? "AM" : "PM") }
		function timeText(iso) { const h = parseInt(iso.substr(11, 2)), m = iso.substr(14, 2); return h24 ? (h < 10 ? "0" : "") + h + ":" + m : ((h + 11) % 12 + 1) + ":" + m + (h < 12 ? " AM" : " PM") }
		function localTime(f) { const d = new Date(Date.now() + (f.utc_offset_seconds + new Date().getTimezoneOffset() * 60) * 1000); return timeText("0000-00-00T" + Qt.formatTime(d, "HH:mm")) }
		function compass(d) { return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.round(d / 45) % 8] }
		function aqiWord(v) { return v <= 50 ? "Good" : v <= 100 ? "Moderate" : v <= 150 ? "Unhealthy for some" : v <= 200 ? "Unhealthy" : v <= 300 ? "Very unhealthy" : "Hazardous" }
		function uvWord(v) { return v < 3 ? "Low" : v < 6 ? "Moderate" : v < 8 ? "High" : v < 11 ? "Very high" : "Extreme" }
		// The sky behind the forecast: two colours, top and bottom.
		function sky(f) {
			if (!f || f.error) return Theme.dark ? ["#2a3140", "#171a22"] : ["#b9c4d6", "#8f9bb0"]
			const day = f.current.is_day === 1, k = kind(f.current.weather_code)
			if (!day) return k === "clear" || k === "partly" ? ["#0b1433", "#27335e"] : ["#161b2a", "#30384b"]
			if (k === "clear") return ["#2f7fe0", "#7cc0f5"]
			if (k === "partly") return ["#3f83d2", "#93c3ea"]
			if (k === "storm") return ["#2b3344", "#586377"]
			if (k === "snow") return ["#7f93ad", "#b9c6d6"]
			return ["#4d5f78", "#8296ad"]
		}

		// Weather symbol, drawn from simple shapes.
		component Glyph: Item {
			id: gl
			property int code: 0
			property bool day: true
			property real size: 28
			readonly property string k: win.kind(code)
			width: size; height: size
			readonly property real u: size / 28
			// sun or moon
			Rectangle {
				visible: gl.k === "clear" || gl.k === "partly"
				width: (gl.k === "clear" ? 16 : 12) * gl.u; height: width; radius: width / 2
				x: gl.k === "clear" ? 6 * gl.u : 13 * gl.u; y: gl.k === "clear" ? 6 * gl.u : 3 * gl.u
				color: gl.day ? "#ffd23a" : "#e8ecf6"
			}
			Rectangle { visible: !gl.day && gl.k === "clear"; width: 13 * gl.u; height: width; radius: width / 2; x: 12 * gl.u; y: 3.5 * gl.u; color: "transparent"; opacity: 0 }
			// cloud
			Item {
				visible: gl.k !== "clear"
				y: (gl.k === "partly" || gl.k === "cloud" || gl.k === "fog" ? 9 : 5) * gl.u
				opacity: gl.k === "fog" ? 0.75 : 1
				Rectangle { x: 3 * gl.u; y: 6 * gl.u; width: 22 * gl.u; height: 9 * gl.u; radius: height / 2; color: gl.k === "storm" ? "#c4c9d4" : "#ffffff" }
				Rectangle { x: 6.5 * gl.u; y: 2.5 * gl.u; width: 9 * gl.u; height: width; radius: width / 2; color: gl.k === "storm" ? "#c4c9d4" : "#ffffff" }
				Rectangle { x: 12.5 * gl.u; y: 0; width: 10.5 * gl.u; height: width; radius: width / 2; color: gl.k === "storm" ? "#c4c9d4" : "#ffffff" }
			}
			// rain, snow, lightning, fog lines
			Repeater {
				model: gl.k === "rain" || gl.k === "snow" ? 3 : 0
				Rectangle {
					required property int index
					x: (8 + index * 5.5) * gl.u; y: 22 * gl.u
					width: (gl.k === "snow" ? 2.6 : 1.8) * gl.u; height: (gl.k === "snow" ? 2.6 : 5) * gl.u; radius: width / 2
					color: gl.k === "snow" ? "#ffffff" : "#5ec8ff"; rotation: gl.k === "snow" ? 0 : 18
				}
			}
			Shape {
				visible: gl.k === "storm"
				preferredRendererType: Shape.CurveRenderer
				ShapePath { fillColor: "#ffd23a"; strokeWidth: -1; scale: Qt.size(gl.u, gl.u); PathSvg { path: "M15 19l-5 6h3.5l-1.500 4.500l5.500-6.500H14z" } }
			}
			Repeater {
				model: gl.k === "fog" ? 2 : 0
				Rectangle { required property int index; x: (5 + index * 2) * gl.u; y: (23 + index * 3) * gl.u; width: (18 - index * 4) * gl.u; height: 1.6 * gl.u; radius: height / 2; color: "#ffffff"; opacity: 0.8 }
			}
		}
		// A translucent card on the sky with a small capital heading.
		component Tile: Rectangle {
			id: tile
			property string heading: ""
			property string icon: ""
			default property alias inner: tileBody.data
			radius: 20
			color: Qt.rgba(0, 0, 0, 0.16)
			border { width: 1; color: Qt.rgba(1, 1, 1, 0.10) }
			Row {
				x: 14; y: 11; spacing: 5; opacity: 0.66
				Ico { visible: tile.icon !== ""; name: tile.icon; size: 12; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
				Text { text: tile.heading; color: "#ffffff"; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.3 } }
			}
			Item { id: tileBody; anchors { fill: parent; topMargin: 32; leftMargin: 14; rightMargin: 14; bottomMargin: 12 } }
		}
		component Big: Text { color: "#ffffff"; font { family: Theme.font; pixelSize: 26; weight: Font.Normal } }
		component Small: Text { color: "#ffffff"; opacity: 0.86; wrapMode: Text.WordWrap; font { family: Theme.font; pixelSize: 12 } }

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_R) { win.refresh(); e.accepted = true }
				else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_F) { search.input.forceActiveFocus(); e.accepted = true }
				else if (e.key === Qt.Key_Down && win.current < win.cities.length - 1) win.current++
				else if (e.key === Qt.Key_Up && win.current > 0) win.current--
			}

			// ---- Forecast ----
			Rectangle {
				id: main
				anchors { fill: parent; leftMargin: win.sidebarShown ? 252 : 0 }
				Behavior on anchors.leftMargin { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				readonly property var tones: win.sky(win.now)
				clip: true
				gradient: Gradient {
					GradientStop { position: 0; color: main.tones[0]; Behavior on color { ColorAnimation { duration: 600 } } }
					GradientStop { position: 1; color: main.tones[1]; Behavior on color { ColorAnimation { duration: 600 } } }
				}
				// falling rain or snow, and stars on a clear night
				Repeater {
					readonly property string k: win.now && !win.now.error ? win.kind(win.now.current.weather_code) : ""
					model: k === "rain" || k === "storm" ? 34 : k === "snow" ? 26 : (win.now && !win.now.error && win.now.current.is_day === 0 && (k === "clear" || k === "partly")) ? 40 : 0
					Rectangle {
						id: drop
						required property int index
						readonly property string k: win.kind(win.now.current.weather_code)
						readonly property bool star: k === "clear" || k === "partly"
						readonly property real seed: (index * 7919 % 1000) / 1000
						x: seed * main.width
						width: star ? 1.5 + (index % 3) * 0.5 : k === "snow" ? 3 + index % 3 : 1.2; height: star ? width : k === "snow" ? width : 16; radius: width / 2
						color: "#ffffff"; opacity: star ? 0.25 + 0.5 * ((index * 31 % 10) / 10) : k === "snow" ? 0.55 : 0.28
						rotation: star || k === "snow" ? 0 : 8
						y: star ? (index * 613 % 1000) / 1000 * main.height * 0.6 : -20
						NumberAnimation on y { running: !drop.star; loops: Animation.Infinite; from: -30 - drop.seed * 300; to: main.height + 30; duration: (drop.k === "snow" ? 7000 : 1100) * (0.7 + ((drop.index * 13) % 10) / 16) }
						SequentialAnimation on opacity { running: drop.star; loops: Animation.Infinite; NumberAnimation { to: 0.15; duration: 1800 + drop.index * 37 % 1500 } NumberAnimation { to: 0.8; duration: 1800 + drop.index * 53 % 1500 } }
					}
				}
				MouseArea { width: parent.width; height: 44; onPressed: win.startSystemMove(); onDoubleClicked: win.maximized = !win.maximized }
				Row {
					anchors { right: parent.right; rightMargin: 14 } y: 12; spacing: 6; z: 5
					UiButton { round: true; height: 30; icon: "sidebar"; kind: "ghost"; onClicked: win.sidebarShown = !win.sidebarShown }
					UiButton {
						round: true; height: 30; icon: "dots"; kind: "ghost"
						onClicked: menu.popup(root.width - 220, 46, [
							["Celsius", () => Prefs.setOpt("weather-temp", "c"), !win.fahrenheit], ["Fahrenheit", () => Prefs.setOpt("weather-temp", "f"), win.fahrenheit], null,
							["Wind in km/h", () => Prefs.setOpt("weather-wind", "kmh"), !win.mph], ["Wind in mph", () => Prefs.setOpt("weather-wind", "mph"), win.mph], null,
							["Refresh", () => win.refresh()], ["Remove This City", win.city ? () => win.removeCity(win.current) : null]])
					}
				}

				// Nothing to show yet
				Column {
					visible: !win.now || !!win.now.error
					anchors.centerIn: parent; spacing: 10
					Text { anchors.horizontalCenter: parent.horizontalCenter; color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
						text: !win.city ? (win.firstFailed ? "Couldn't reach the weather service." : "Finding your city…") : win.now && win.now.error ? "Couldn't reach the weather service." : "Loading weather…" }
					Text { visible: !win.city && win.firstFailed; anchors.horizontalCenter: parent.horizontalCenter; color: "#ffffff"; opacity: 0.8; text: "Check the internet connection, then search for a city."; font { family: Theme.font; pixelSize: 12 } }
					UiButton { visible: !!win.city && !!win.now && !!win.now.error; anchors.horizontalCenter: parent.horizontalCenter; text: "Try Again"; onClicked: win.load(win.city) }
				}

				Flickable {
					id: scroller
					visible: !!win.now && !win.now.error
					anchors { fill: parent; topMargin: 44 }
					contentHeight: page.height + 30; clip: true
					Column {
						id: page
						readonly property var f: win.now && !win.now.error ? win.now : null
						width: Math.min(parent.width - 40, 760); anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
						// cross-fade when another city is chosen
						opacity: 1
						Connections { target: win; function onCurrentChanged() { swap.restart(); scroller.contentY = 0 } }
						SequentialAnimation { id: swap; NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Theme.slow; easing.type: Easing.OutCubic } }

						Column {
							width: parent.width; spacing: 0; bottomPadding: 8
							Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.city ? win.city.name : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 26; weight: Font.Medium } }
							Text { anchors.horizontalCenter: parent.horizontalCenter; text: page.f ? win.deg(page.f.current.temperature_2m) : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 84; weight: Font.Thin } }
							Text { anchors.horizontalCenter: parent.horizontalCenter; text: page.f ? win.words(page.f.current.weather_code) : ""; color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 17; weight: Font.Medium } }
							Text { anchors.horizontalCenter: parent.horizontalCenter; text: page.f ? "H:" + win.deg(page.f.daily.temperature_2m_max[0]) + "  L:" + win.deg(page.f.daily.temperature_2m_min[0]) : ""; color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 15; weight: Font.Medium } }
						}

						Tile {
							width: parent.width; height: 132; heading: "HOURLY FORECAST"; icon: "clock"
							ListView {
								anchors.fill: parent; orientation: ListView.Horizontal; clip: true; spacing: 4
								model: page.f ? page.f.hourly.time.length : 0
								delegate: Column {
									required property int index
									width: 52; spacing: 7
									Text { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Now" : win.hourText(page.f.hourly.time[index]); color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
									Item {
										anchors.horizontalCenter: parent.horizontalCenter; width: 28; height: 34
										Glyph { code: page.f.hourly.weather_code[index]; day: page.f.hourly.is_day[index] === 1; size: 26 }
										Text { visible: page.f.hourly.precipitation_probability[index] >= 30; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -6 } text: page.f.hourly.precipitation_probability[index] + "%"; color: "#7fd6ff"; font { family: Theme.font; pixelSize: 9; weight: Font.Bold } }
									}
									Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.deg(page.f.hourly.temperature_2m[index]); color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.Medium } }
								}
							}
						}

						Flow {
							id: grid
							width: parent.width
							readonly property int cols: width > 620 ? 4 : 2
							readonly property real cell: (width - (cols - 1) * 12) / cols
							spacing: 12
							// the 10-day forecast is two tiles wide, next to (or above) a block of four tiles
							Tile {
								width: grid.cell * 2 + 12; height: 38 + (page.f ? page.f.daily.time.length : 0) * 36; heading: (page.f ? page.f.daily.time.length : 10) + "-DAY FORECAST"; icon: "cal"
								Column {
									id: days
									anchors.fill: parent
									readonly property real lo: page.f ? Math.min.apply(null, page.f.daily.temperature_2m_min) : 0
									readonly property real hi: page.f ? Math.max.apply(null, page.f.daily.temperature_2m_max) : 1
									Repeater {
										model: page.f ? page.f.daily.time.length : 0
										Item {
											id: dayRow
											required property int index
											readonly property real a: page.f.daily.temperature_2m_min[index]
											readonly property real b: page.f.daily.temperature_2m_max[index]
											width: days.width; height: 36
											Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.14) }
											Text { anchors.verticalCenter: parent.verticalCenter; text: index === 0 ? "Today" : Qt.formatDate(new Date(page.f.daily.time[index] + "T12:00:00"), "ddd"); color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.Medium } }
											Glyph { x: 64; anchors.verticalCenter: parent.verticalCenter; code: page.f.daily.weather_code[index]; size: 22 }
											Text { x: 94; anchors.verticalCenter: parent.verticalCenter; visible: page.f.daily.precipitation_probability_max[index] >= 30; text: page.f.daily.precipitation_probability_max[index] + "%"; color: "#7fd6ff"; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } }
											Text { x: 128; width: 34; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: win.deg(dayRow.a); color: "#ffffff"; opacity: 0.7; font { family: Theme.font; pixelSize: 14; weight: Font.Medium } }
											Rectangle {
												id: track
												anchors { left: parent.left; leftMargin: 172; right: parent.right; rightMargin: 44; verticalCenter: parent.verticalCenter }
												height: 5; radius: 2.5; color: Qt.rgba(0, 0, 0, 0.22)
												Rectangle {
													x: track.width * (dayRow.a - days.lo) / Math.max(1, days.hi - days.lo); width: Math.max(6, track.width * (dayRow.b - dayRow.a) / Math.max(1, days.hi - days.lo)); height: 5; radius: 2.5
													gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: dayRow.a < 8 ? "#6fd3ff" : dayRow.a < 18 ? "#9be07a" : "#ffd23a" } GradientStop { position: 1; color: dayRow.b < 12 ? "#9be07a" : dayRow.b < 26 ? "#ffd23a" : "#ff8a3a" } }
												}
												Rectangle {
													visible: dayRow.index === 0
													x: Math.max(0, Math.min(track.width - 7, track.width * (page.f.current.temperature_2m - days.lo) / Math.max(1, days.hi - days.lo) - 3.5)); y: -1
													width: 7; height: 7; radius: 3.5; color: "#ffffff"; border { width: 1.5; color: Qt.rgba(0, 0, 0, 0.35) }
												}
											}
											Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: win.deg(dayRow.b); color: "#ffffff"; font { family: Theme.font; pixelSize: 14; weight: Font.Medium } }
										}
									}
								}
							}
							Grid {
									columns: 2; spacing: 12
									Tile {
										width: grid.cell; height: grid.cell * 0.92; heading: "AIR QUALITY"; icon: "wind"
										Big { text: page.f && page.f.aqi >= 0 ? Math.round(page.f.aqi) : "—" }
										Small { y: 34; width: parent.width; text: page.f && page.f.aqi >= 0 ? win.aqiWord(page.f.aqi) + "\nUS index" : "Not available" }
										Rectangle {
											anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 5; radius: 2.5
											gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#34c759" } GradientStop { position: 0.3; color: "#ffd23a" } GradientStop { position: 0.55; color: "#ff8a3a" } GradientStop { position: 0.8; color: "#ff453a" } GradientStop { position: 1; color: "#8e3bd6" } }
											Rectangle { visible: !!page.f && page.f.aqi >= 0; x: page.f ? Math.min(parent.width - 7, parent.width * Math.min(1, Math.max(0, page.f.aqi) / 300)) : 0; y: -1; width: 7; height: 7; radius: 3.5; color: "#ffffff"; border { width: 1.5; color: Qt.rgba(0, 0, 0, 0.35) } }
										}
									}
									Tile {
										width: grid.cell; height: grid.cell * 0.92; heading: "UV INDEX"; icon: "sun"
										readonly property real uv: page.f ? (page.f.current.uv_index !== undefined && page.f.current.uv_index !== null ? page.f.current.uv_index : page.f.daily.uv_index_max[0]) : 0
										Big { text: Math.round(parent.parent.uv) }
										Small { y: 34; width: parent.width; text: win.uvWord(parent.parent.uv) + (parent.parent.uv >= 3 ? "\nUse sun protection" : "") }
										Rectangle {
											anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 5; radius: 2.5
											gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#34c759" } GradientStop { position: 0.35; color: "#ffd23a" } GradientStop { position: 0.6; color: "#ff8a3a" } GradientStop { position: 0.8; color: "#ff453a" } GradientStop { position: 1; color: "#b46bff" } }
											Rectangle { x: Math.min(parent.width - 7, parent.width * Math.min(1, parent.parent.parent.uv / 11)); y: -1; width: 7; height: 7; radius: 3.5; color: "#ffffff"; border { width: 1.5; color: Qt.rgba(0, 0, 0, 0.35) } }
										}
									}
									Tile {
										id: sunTile
										width: grid.cell; height: grid.cell * 0.92
										readonly property bool up: !!page.f && page.f.current.is_day === 1
										heading: up ? "SUNSET" : "SUNRISE"; icon: "sunrise"
										Big { text: page.f ? win.timeText(sunTile.up ? page.f.daily.sunset[0] : page.f.daily.sunrise[page.f.current.time > page.f.daily.sunrise[0] ? 1 : 0]) : ""; font.pixelSize: 22 }
										// the sun's path over the day
										Shape {
											id: arc
											anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 18 } height: 36
											preferredRendererType: Shape.CurveRenderer
											readonly property real t: { if (!page.f) return 0; const h = s => parseInt(s.substr(11, 2)) + parseInt(s.substr(14, 2)) / 60; return h(page.f.current.time) / 24 }
											ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.5); strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
												PathSvg { path: `M0 ${arc.height} C${arc.width * 0.25} ${arc.height} ${arc.width * 0.3} 2 ${arc.width / 2} 2 S${arc.width * 0.75} ${arc.height} ${arc.width} ${arc.height}` } }
											Rectangle { y: arc.height * 0.62; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.35) }
											Rectangle { x: arc.t * arc.width - 4; y: (arc.height - 2) * (1 - Math.pow(Math.sin(Math.PI * arc.t), 2)) - 2; width: 9; height: 9; radius: 4.5; color: "#ffd23a"; border { width: 1.5; color: "#ffffff" } }
										}
										Small { anchors.bottom: parent.bottom; text: page.f ? (sunTile.up ? "Sunrise: " + win.timeText(page.f.daily.sunrise[0]) : "Sunset: " + win.timeText(page.f.daily.sunset[0])) : "" }
									}
									Tile {
										width: grid.cell; height: grid.cell * 0.92; heading: "WIND"; icon: "wind"
										Item {
											id: rose
											anchors { right: parent.right; top: parent.top; topMargin: -8 } width: 62; height: width
											Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 1.5; color: Qt.rgba(1, 1, 1, 0.3) } }
											Repeater { model: ["N", "E", "S", "W"]; Text { required property string modelData; required property int index; x: rose.width / 2 + Math.sin(index * Math.PI / 2) * (rose.width / 2 - 9) - width / 2; y: rose.height / 2 - Math.cos(index * Math.PI / 2) * (rose.height / 2 - 9) - height / 2; text: modelData; color: "#ffffff"; opacity: 0.7; font { family: Theme.font; pixelSize: 9; weight: Font.Bold } } }
											Item {
												anchors.fill: parent
												rotation: page.f ? page.f.current.wind_direction_10m + 180 : 0
												Behavior on rotation { RotationAnimation { duration: 600; direction: RotationAnimation.Shortest; easing.type: Easing.OutCubic } }
												Rectangle { x: parent.width / 2 - 1; y: 16; width: 2; height: parent.height - 32; radius: 1; color: "#ffffff" }
												Shape { preferredRendererType: Shape.CurveRenderer; ShapePath { fillColor: "#ffffff"; strokeWidth: -1; PathSvg { path: `M${rose.width / 2} 11l5 9h-10z` } } }
											}
										}
										Big { text: page.f ? Math.round(win.mph ? page.f.current.wind_speed_10m * 0.621 : page.f.current.wind_speed_10m) : ""; }
										Small { y: 32; text: win.mph ? "mph" : "km/h" }
										Small { anchors.bottom: parent.bottom; text: page.f ? "Gusts " + win.speed(page.f.current.wind_gusts_10m) + "\nFrom " + win.compass(page.f.current.wind_direction_10m) : "" }
 									}
							}
							Tile {
								width: grid.cell; height: grid.cell * 0.82; heading: "FEELS LIKE"; icon: "thermo"
								Big { text: page.f ? win.deg(page.f.current.apparent_temperature) : "" }
								Small { anchors.bottom: parent.bottom; width: parent.width; text: { if (!page.f) return ""; const d = page.f.current.apparent_temperature - page.f.current.temperature_2m; return Math.abs(d) < 1.5 ? "Similar to the actual temperature" : d < 0 ? "Wind makes it feel cooler" : "Humidity makes it feel warmer" } }
							}
							Tile {
								width: grid.cell; height: grid.cell * 0.82; heading: "HUMIDITY"; icon: "drop"
								Big { text: page.f ? Math.round(page.f.current.relative_humidity_2m) + "%" : "" }
								Small { anchors.bottom: parent.bottom; width: parent.width; text: page.f ? "The dew point is " + win.deg(page.f.current.dew_point_2m) + " right now" : "" }
							}
							Tile {
								width: grid.cell; height: grid.cell * 0.82; heading: "PRECIPITATION"; icon: "drop"
								Big { text: page.f ? (Math.round(page.f.daily.precipitation_sum[0] * 10) / 10) + " mm" : "" }
								Small { anchors.bottom: parent.bottom; width: parent.width; text: page.f ? "Expected today\nTomorrow: " + (Math.round(page.f.daily.precipitation_sum[1] * 10) / 10) + " mm" : "" }
							}
							Tile {
								width: grid.cell; height: grid.cell * 0.82; heading: "VISIBILITY"; icon: "eye"
								readonly property real km: page.f && page.f.current.visibility ? page.f.current.visibility / 1000 : 0
								Big { text: win.mph ? Math.round(parent.parent.km * 0.621) + " mi" : Math.round(parent.parent.km) + " km" }
								Small { anchors.bottom: parent.bottom; width: parent.width; text: parent.parent.km >= 10 ? "Perfectly clear view" : parent.parent.km >= 4 ? "Slight haze" : "Reduced visibility" }
							}
							Tile {
								width: grid.cell; height: grid.cell * 0.82; heading: "PRESSURE"; icon: "gauge"
								Big { text: page.f ? Math.round(page.f.current.surface_pressure) : "" }
								Small { y: 32; text: "hPa" }
							}
						}
						Text {
							width: parent.width; horizontalAlignment: Text.AlignHCenter; topPadding: 4
							text: page.f ? "Updated " + Qt.formatTime(new Date(page.f.fetched), win.h24 ? "HH:mm" : "h:mm AP") + "  ·  Weather data by Open-Meteo.com" : ""
							color: "#ffffff"; opacity: 0.6; font { family: Theme.font; pixelSize: 11 }
						}
					}
				}
			}

			// ---- Sidebar ----
			Item {
				id: side
				width: 252; height: parent.height
				x: win.sidebarShown ? 0 : -width
				Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
				SidePanel {}
				UiField {
					id: search
					x: 18; y: 50; width: parent.width - 28; icon: "search"; hint: "Search city"
					property var hits: []
					property bool busy: false
					onEdited: t => { hits = []; lookup.restart() }
					onAccepted: t => { if (hits.length > 0) { win.addCity(hits[0]); text = ""; hits = [] } }
					Timer { id: lookup; interval: 350; onTriggered: { const q = search.text.trim(); if (q.length < 2) return; search.busy = true; win.get(win.geoApi + "?count=8&name=" + encodeURIComponent(q), g => { search.busy = false; if (search.text.trim() === q) search.hits = g && g.results ? g.results : [] }) } }
				}
				ListView {
					id: cityList
					anchors { fill: parent; topMargin: 90; leftMargin: 18; rightMargin: 10; bottomMargin: 18 }
					clip: true; spacing: 8
					visible: search.text.trim().length < 2
					model: win.cities
					add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal } }
					displaced: Transition { NumberAnimation { properties: "y"; duration: Theme.normal; easing.type: Easing.OutCubic } }
					delegate: Rectangle {
						id: cc
						required property var modelData
						required property int index
						readonly property var f: win.feed(modelData)
						readonly property var tones: win.sky(f)
						width: cityList.width; height: 76; radius: 16
						gradient: Gradient { GradientStop { position: 0; color: cc.tones[0] } GradientStop { position: 1; color: cc.tones[1] } }
						border { width: cc.index === win.current ? 2 : 0; color: "#ffffff" }
						scale: ccm.pressed ? 0.98 : 1
						Behavior on scale { NumberAnimation { duration: Theme.fast } }
						Text { x: 12; y: 9; width: parent.width - 80; elide: Text.ElideRight; text: cc.modelData.name; color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold } }
						Text { x: 12; y: 29; text: cc.f && !cc.f.error ? win.localTime(cc.f) : ""; color: "#ffffff"; opacity: 0.85; font { family: Theme.font; pixelSize: 11; weight: Font.Medium } }
						Text { x: 12; y: 52; width: parent.width - 110; elide: Text.ElideRight; text: cc.f && !cc.f.error ? win.words(cc.f.current.weather_code) : cc.f ? "Unavailable" : "Loading…"; color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 11; weight: Font.Medium } }
						Text { anchors { right: parent.right; rightMargin: 12 } y: 4; text: cc.f && !cc.f.error ? win.deg(cc.f.current.temperature_2m) : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 32; weight: Font.Light } }
						Text { anchors { right: parent.right; rightMargin: 12 } y: 52; text: cc.f && !cc.f.error ? "H:" + win.deg(cc.f.daily.temperature_2m_max[0]) + " L:" + win.deg(cc.f.daily.temperature_2m_min[0]) : ""; color: "#ffffff"; opacity: 0.9; font { family: Theme.font; pixelSize: 11; weight: Font.Medium } }
						MouseArea {
							id: ccm
							anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
							onClicked: e => { if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, [["Refresh", () => win.load(cc.modelData)], ["Remove " + cc.modelData.name, () => win.removeCity(cc.index)]]) } else win.current = cc.index }
						}
					}
				}
				// search results
				Column {
					visible: search.text.trim().length >= 2
					x: 18; y: 90; width: parent.width - 28
					Text { visible: search.hits.length === 0; x: 6; text: search.busy ? "Searching…" : "No cities found"; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					Repeater {
						model: search.hits
						Rectangle {
							id: hit
							required property var modelData
							width: parent.width; height: 40; radius: 10
							color: hm.containsMouse ? Theme.fill : "transparent"
							Text { x: 8; y: 5; text: hit.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Medium } }
							Text { x: 8; y: 22; width: parent.width - 16; elide: Text.ElideRight; text: [hit.modelData.admin1, hit.modelData.country].filter(x => x).join(", "); color: Theme.text2; font { family: Theme.font; pixelSize: 10 } }
							MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.addCity(hit.modelData); search.text = ""; search.hits = [] } }
						}
					}
				}
			}
			UiMenu { id: menu }
		}
	}
}
