import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

// Desktop widgets: calendar, clock, weather, timer, system load and now playing, on dark glass tiles above the wallpaper.
PanelWindow {
	id: win
	visible: Shell.showWidgets
	anchors { top: true; left: true }
	margins { top: 20; left: 22 }
	implicitWidth: 2 * 164 + 14
	implicitHeight: 3 * 164 + 3 * 14 + 132
	exclusionMode: ExclusionMode.Normal
	color: "transparent"
	WlrLayershell.layer: WlrLayer.Bottom
	WlrLayershell.namespace: "wacos-widgets"
	BackgroundEffect.blurRegion: Region {
		Region { item: w1; radius: 22 }
		Region { item: w2; radius: 22 }
		Region { item: w3; radius: 22 }
		Region { item: w4; radius: 22 }
		Region { item: w5; radius: 22 }
		Region { item: w6; radius: 22 }
	}

	SystemClock { id: clock; precision: SystemClock.Seconds; enabled: win.visible }

	component Tile: Glass { width: 164; height: 164; radius: 22 }

	// Calendar: today on the left, the month on the right.
	Tile {
		id: w1
		x: 0; y: 0
		width: 342; height: 164
		Column {
			x: 16; y: 22
			spacing: 2
			Text { text: Qt.formatDate(clock.date, "dddd").toUpperCase(); color: "#ff5f57"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.6 } }
			Text { text: Qt.formatDate(clock.date, "d"); color: Theme.text; font { family: Theme.font; pixelSize: 52; weight: Font.Light } }
			Text { text: Qt.formatDate(clock.date, "MMMM yyyy"); color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
		}
		Grid {
			id: month
			anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
			columns: 7
			readonly property date today: clock.date
			readonly property int first: new Date(today.getFullYear(), today.getMonth(), 1).getDay()
			readonly property int count: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
			Repeater {
				model: ["S", "M", "T", "W", "T", "F", "S"]
				Text { required property string modelData; width: 24; height: 20; text: modelData; color: Theme.text2; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font { family: Theme.font; pixelSize: 10; weight: Font.DemiBold } }
			}
			Repeater {
				model: month.first + month.count
				Item {
					required property int index
					readonly property int day: index - month.first + 1
					readonly property bool isToday: day === month.today.getDate()
					width: 24; height: 21
					Rectangle { visible: parent.isToday; anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: "#ff453a" }
					Text { visible: parent.day > 0; anchors.centerIn: parent; text: parent.day; color: parent.isToday ? "#ffffff" : Theme.text; opacity: parent.isToday ? 1 : 0.85; font { family: Theme.font; pixelSize: 10; weight: parent.isToday ? Font.Bold : Font.Medium } }
				}
			}
		}
	}

	// Clock
	Tile {
		id: w2
		x: 0; y: 178
		Item {
			id: face
			anchors.centerIn: parent
			width: 132; height: 132
			Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.05) }
			Repeater {
				model: 12
				Item {
					required property int index
					anchors.fill: parent
					rotation: index * 30
					Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 3; width: 1; height: 4; color: Theme.text2; opacity: 0.6 }
				}
			}
			Repeater {
				model: 12
				Text {
					required property int index
					readonly property real ang: (index + 1) * Math.PI / 6
					x: face.width / 2 + Math.sin(ang) * 44 - width / 2
					y: face.height / 2 - Math.cos(ang) * 44 - height / 2
					text: index + 1
					color: Theme.text
					font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
				}
			}
			component Hand: Item {
				property real angle
				property real len
				property real thick
				property color tint: Theme.text
				anchors.fill: parent
				rotation: angle
				Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 - parent.len; width: parent.thick; height: parent.len; radius: width / 2; color: parent.tint; antialiasing: true }
			}
			Hand { angle: (clock.hours % 12 + clock.minutes / 60) * 30; len: 34; thick: 4 }
			Hand { angle: (clock.minutes + clock.seconds / 60) * 6; len: 50; thick: 3 }
			Hand { angle: clock.seconds * 6; len: 54; thick: 1.2; tint: "#ff9f0a" }
			Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Theme.text }
		}
	}

	// Weather (Open-Meteo, no account needed). Shows a quiet tile when offline.
	Tile {
		id: w5
		x: 178; y: 178
		property string city: ""
		property var now: null
		readonly property var names: ({ 0: "Clear", 1: "Mostly Clear", 2: "Partly Cloudy", 3: "Cloudy", 45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle", 61: "Rain", 63: "Rain", 65: "Heavy Rain", 71: "Snow", 73: "Snow", 75: "Heavy Snow", 80: "Showers", 81: "Showers", 82: "Showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm" })
		function get(url, done) {
			const r = new XMLHttpRequest()
			r.onreadystatechange = () => { if (r.readyState === XMLHttpRequest.DONE) { try { done(r.status === 200 ? JSON.parse(r.responseText) : null) } catch (e) { done(null) } } }
			r.open("GET", url); r.send()
		}
		function refresh() {
			const tz = w5.zone
			const name = Prefs.weatherCity !== "" ? Prefs.weatherCity : (tz.split("/").pop() || "").replace(/_/g, " ")
			if (name === "") return
			get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name), g => {
				if (!g || !g.results || g.results.length === 0) return
				const p = g.results[0]
				get("https://api.open-meteo.com/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude + "&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto", f => {
					if (!f || !f.current) return
					w5.city = p.name
					w5.now = { t: Math.round(f.current.temperature_2m), code: f.current.weather_code, hi: Math.round(f.daily.temperature_2m_max[0]), lo: Math.round(f.daily.temperature_2m_min[0]) }
				})
			})
		}
		property string zone: ""
		Process { running: true; command: ["readlink", "-f", "/etc/localtime"]; stdout: StdioCollector { onStreamFinished: { w5.zone = text.trim(); w5.refresh() } } }
		Timer { interval: 30 * 60 * 1000; repeat: true; running: win.visible; triggeredOnStart: true; onTriggered: w5.refresh() }
		Timer { interval: 60 * 1000; repeat: true; running: win.visible && w5.now === null; onTriggered: w5.refresh() }
		Connections { target: Prefs; function onWeatherCityChanged() { w5.now = null; w5.refresh() } }
		Rectangle {
			anchors.fill: parent; radius: 22; opacity: 0.55
			gradient: Gradient { GradientStop { position: 0; color: "#3a5a9a" } GradientStop { position: 1; color: "#b0705a" } }
		}
		Column {
			x: 14; y: 14
			spacing: 0
			Text { text: w5.now ? w5.city : "Weather"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			Text { text: w5.now ? w5.now.t + "\u00b0" : "--"; color: "#ffffff"; font { family: Theme.font; pixelSize: 40; weight: Font.Light } }
		}
		Column {
			x: 14; anchors { bottom: parent.bottom; bottomMargin: 14 }
			spacing: 2
			Ico { name: w5.now && w5.now.code < 2 ? "sun" : "cloud"; size: 16; color: w5.now && w5.now.code < 2 ? "#ffd60a" : "#ffffff" }
			Text { text: w5.now ? (w5.names[w5.now.code] || "") : "No connection"; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			Text { visible: w5.now !== null; text: w5.now ? "H:" + w5.now.hi + "\u00b0  L:" + w5.now.lo + "\u00b0" : ""; color: "#ffffff"; opacity: 0.85; font { family: Theme.font; pixelSize: 11 } }
		}
	}

	// Timer
	Tile {
		id: w4
		x: 0; y: 356
		Text { anchors.horizontalCenter: parent.horizontalCenter; y: 26; text: "Timer"; color: "#ff9f0a"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
		Text {
			anchors.horizontalCenter: parent.horizontalCenter; y: 50
			text: Shell.timerText
			color: Theme.text; font { family: Theme.font; pixelSize: 36; weight: Font.Light }
		}
		Row {
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
			spacing: 8
			Repeater {
				model: [Shell.timerRunning ? "Pause" : "Start", "Reset"]
				Rectangle {
					required property string modelData
					required property int index
					width: 64; height: 28; radius: 14; color: tm.pressed ? Theme.fillStrong : Theme.fill
					Text { anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
					MouseArea { id: tm; anchors.fill: parent; onClicked: { if (parent.index === 0) Shell.timerToggle(); else Shell.timerReset() } }
				}
			}
		}
	}

	// Now Playing
	Tile {
		id: w6
		x: 0; y: 534
		width: 342; height: 132
		readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
		FrameAnimation { running: win.visible && w6.player !== null && w6.player.isPlaying; onTriggered: w6.player.positionChanged() }
		function mmss(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
		Rectangle {
			id: cover
			x: 12; y: 12; width: 108; height: 108; radius: 12; color: Theme.fill; clip: true
			Ico { anchors.centerIn: parent; name: "music"; size: 34; color: Theme.text2; visible: coverImg.status !== Image.Ready }
			Image { id: coverImg; anchors.fill: parent; source: w6.player && w6.player.trackArtUrl ? w6.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
		}
		Ico { anchors { right: parent.right; rightMargin: 14 } y: 14; name: "music"; size: 16; color: "#ff375f" }
		Column {
			anchors { left: cover.right; leftMargin: 12; right: parent.right; rightMargin: 36 } y: 18
			spacing: 2
			Text { width: parent.width; elide: Text.ElideRight; text: w6.player && w6.player.trackTitle ? w6.player.trackTitle : "Not Playing"; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
			Text { width: parent.width; elide: Text.ElideRight; text: w6.player && w6.player.trackArtist ? w6.player.trackArtist : ""; color: "#ff375f"; font { family: Theme.font; pixelSize: 12 } }
		}
		Item {
			anchors { left: cover.right; leftMargin: 12; right: parent.right; rightMargin: 14 } y: 62; height: 20
			readonly property real frac: w6.player && w6.player.length > 0 ? Math.min(1, w6.player.position / w6.player.length) : 0
			Rectangle { width: parent.width; height: 3; radius: 1.5; color: Theme.fillStrong }
			Rectangle { width: parent.width * parent.frac; height: 3; radius: 1.5; color: "#ff375f" }
			Text { y: 7; text: w6.player ? w6.mmss(w6.player.position) : "0:00"; color: Theme.text2; font { family: Theme.font; pixelSize: 10 } }
			Text { y: 7; anchors.right: parent.right; text: w6.player && w6.player.length > 0 ? "-" + w6.mmss(w6.player.length - w6.player.position) : ""; color: Theme.text2; font { family: Theme.font; pixelSize: 10 } }
		}
		Row {
			x: cover.x + cover.width + 12 + (parent.width - cover.width - 38 - 3 * 24 - 2 * 26) / 2
			anchors { bottom: parent.bottom; bottomMargin: 14 }
			spacing: 26
			Repeater {
				model: [["prev", () => { if (w6.player) w6.player.previous() }],
					[w6.player && w6.player.isPlaying ? "pause" : "play", () => { if (w6.player) w6.player.togglePlaying() }],
					["next", () => { if (w6.player) w6.player.next() }]]
				Item {
					id: mb
					required property var modelData
					width: 24; height: 24
					opacity: w6.player ? 1 : 0.5
					Ico { anchors.centerIn: parent; name: mb.modelData[0]; size: 20; color: "#ff375f"; stroke: 2 }
					MouseArea { anchors.fill: parent; onClicked: mb.modelData[1]() }
				}
			}
		}
	}

	// System
	Tile {
		id: w3
		x: 178; y: 356
		Column {
			anchors { fill: parent; margins: 14 }
			spacing: 11
			Text { text: "System"; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
			Repeater {
				model: [
					{ name: "Processor", value: Shell.cpu / 100, label: Shell.cpu + "%" },
					{ name: "Memory", value: Shell.mem / 100, label: Shell.memUsedGb.toFixed(1) + " GB" }
				]
				Column {
					id: meter
					required property var modelData
					width: parent.width
					spacing: 6
					Item {
						width: parent.width; height: 15
						Text { text: meter.modelData.name; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
						Text { anchors.right: parent.right; text: meter.modelData.label; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
					}
					Rectangle {
						width: parent.width; height: 6; radius: 3; color: Theme.fill
						Rectangle {
							width: Math.max(6, parent.width * Math.min(1, meter.modelData.value)); height: 6; radius: 3
							color: meter.modelData.value > 0.85 ? "#ff5f57" : Theme.accent
							Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
						}
					}
				}
			}
		}
	}
}
