import QtQuick
import Quickshell

// The closed Island: nothing, the time, what is playing (with the lyric line), or the most pressing live
// activity, plus the dots that say an app is using the microphone, the camera or the screen.
IslandFace {
	swell: false
	// the closed Island's own content waits until the shape has all but arrived
	opacity: lit ? Math.min(fade, Math.max(0, 1 - (shapeH - idleH) / (2 * idleH))) : fade
	id: pill
	property string idleShape: "pill"
	readonly property var act: Isle.headline
	// macOS keeps activities apart (the music moves to its own bubble); MacDock shows them in one pill.
	readonly property bool music: Isle.mac ? act === null && Isle.mediaLive : Isle.player !== null && Isle.on("island-media") && (Isle.playing || act !== null)
	readonly property var dots: Isle.on("island-privacy") ? Isle.uses.map(u => u.kind).filter((k, i, a) => a.indexOf(k) === i) : []
	readonly property bool hasContent: music || act !== null || dots.length > 0
	// the weather beside an idle Island, when asked for
	readonly property bool sky: !hasContent && Isle.on("island-weather-idle", false) && Isle.on("island-weather") && Isle.weather !== null
	Timer { interval: 1800000; repeat: true; triggeredOnStart: true; running: Isle.on("island-weather-idle", false) && Isle.net; onTriggered: Isle.wantWeather() }
	readonly property string lyric: Isle.on("island-lyrics-pill") && Isle.playing ? Isle.lyricLine : ""
	readonly property string words: act !== null && !music ? (act.title || "") : lyric !== "" ? lyric : music ? (Isle.player.trackTitle || Isle.player.identity || "") : ""
	readonly property string value: act === null ? "" : act.value ? act.value : act.until > 0 ? Isle.mmss((act.until - now.date.getTime()) / 1000) : act.clock > 0 ? Isle.mmss((now.date.getTime() - act.clock) / 1000) : ""
	SystemClock { id: now; precision: pill.act !== null && (pill.act.clock > 0 || pill.act.until > 0) && pill.lit ? SystemClock.Seconds : SystemClock.Minutes }
	readonly property string timeText: Qt.formatDateTime(now.date, Prefs.opt("clock-24h", false) === true ? "HH:mm" : "h:mm")

	naturalHeight: Theme.barHeight - 6
	naturalWidth: {
		if (sky) return skyRow.implicitWidth + 24
		if (!hasContent) return idleShape === "time" ? timeLabel.implicitWidth + 28 : 92
		let w = 8
		if (music || act !== null) w += 16 + 8
		if (words !== "") w += Math.min(lyric !== "" ? 260 : 200, measure.implicitWidth) + 8
		if (act !== null) w += (value !== "" ? valueLabel.implicitWidth + 6 : 0) + (act.progress >= 0 ? 20 : 0)
		else if (music) w += 20
		w += dots.length * 10 + (dots.length > 0 ? 4 : 0)
		return Math.max(Theme.barHeight - 6, Math.min(360, w + 4))
	}
	Text { id: measure; visible: false; text: pill.words; font: label.font }

	// the time, for the "Pill with time" idle shape
	Text {
		id: timeLabel
		visible: !pill.hasContent && !pill.sky && pill.idleShape === "time"
		anchors.centerIn: parent
		text: pill.timeText; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
	}

	Row {
		id: skyRow
		visible: pill.sky
		anchors.centerIn: parent; spacing: 6
		Ico { anchors.verticalCenter: parent.verticalCenter; name: pill.sky ? Isle.weatherIcon(Isle.weather.code) : "cloud"; size: 14; color: "#ffffff" }
		Text { anchors.verticalCenter: parent.verticalCenter; text: pill.sky ? Math.round(Isle.weather.temp) + "°" : ""; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
	}

	// leading: artwork, or the activity's icon
	Rectangle {
		id: lead
		visible: pill.music || pill.act !== null
		x: 6; anchors.verticalCenter: parent.verticalCenter
		width: 16; height: 16; radius: pill.music ? 5 : 8
		color: pill.music ? "#2b2d36" : "transparent"; clip: true
		Image { anchors.fill: parent; visible: pill.music; source: pill.music ? Isle.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(48, 48) }
		Ico { visible: !pill.music && pill.act !== null; anchors.centerIn: parent; name: pill.act ? (pill.act.icon || "info") : "info"; size: 15; color: pill.act ? (pill.act.tint || "#ffffff") : "#ffffff" }
	}
	// middle: the title; with lyrics on, the line being sung, each new line rising into place
	Item {
		id: mid
		visible: pill.words !== ""
		anchors { left: lead.right; leftMargin: 8; right: trail.left; rightMargin: 8; top: parent.top; bottom: parent.bottom }
		clip: true
		Text {
			id: label
			property string want: pill.words
			width: parent.width
			y: (parent.height - height) / 2 + shift
			property real shift: 0
			elide: Text.ElideRight
			color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.Medium }
			Component.onCompleted: text = want
			onWantChanged: if (!Theme.motion || !pill.lit) text = want; else swap.restart()
			SequentialAnimation {
				id: swap
				ParallelAnimation {
					NumberAnimation { target: label; property: "opacity"; to: 0; duration: 100; easing.type: Easing.OutQuad }
					NumberAnimation { target: label; property: "shift"; to: -7; duration: 100; easing.type: Easing.OutQuad }
				}
				ScriptAction { script: { label.text = label.want; label.shift = 7 } }
				ParallelAnimation {
					NumberAnimation { target: label; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
					NumberAnimation { target: label; property: "shift"; to: 0; duration: 180; easing.type: Easing.OutCubic }
				}
			}
		}
	}
	// trailing: the activity's count or ring, else the sound bars, then the privacy dots
	Row {
		id: trail
		anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
		spacing: 6
		Text { id: valueLabel; visible: pill.value !== ""; anchors.verticalCenter: parent.verticalCenter; text: pill.value; color: pill.act ? (pill.act.tint || "#ffffff") : "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } } }
		IslandRing { visible: pill.act !== null && pill.act.progress >= 0; anchors.verticalCenter: parent.verticalCenter; size: 14; line: 2.4; value: pill.act && pill.act.progress >= 0 ? pill.act.progress : 0; color: pill.act ? (pill.act.tint || "#ffffff") : "#ffffff" }
		IslandBars { visible: pill.music && pill.act === null; anchors.verticalCenter: parent.verticalCenter; running: Isle.playing && pill.lit }
		Row {
			visible: pill.dots.length > 0
			anchors.verticalCenter: parent.verticalCenter
			spacing: 4
			Repeater {
				model: pill.dots
				Rectangle { required property string modelData; width: 6; height: 6; radius: 3; color: modelData === "mic" ? "#ff9f0a" : modelData === "camera" ? "#30d158" : "#bf5af2" }
			}
		}
	}
}
