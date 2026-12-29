import QtQuick
import Quickshell

// Now Playing: artwork, title and artist, a scrubber, the controls and, in the tall card, the lyrics with the
// line being sung lit and the list gliding to keep it in the middle.
Item {
	id: media
	property bool compact: false              // the 380 x 136 card under the pointer; false: the tall card with lyrics
	readonly property var p: Isle.player
	readonly property bool lyricsOn: !compact && Isle.on("island-lyrics")
	implicitWidth: 380
	implicitHeight: compact ? 136 : 136 + (lyricsOn ? 112 : 0)
	width: implicitWidth; height: implicitHeight
	Component.onCompleted: Isle.watchers += 1
	Component.onDestruction: Isle.watchers -= 1
	function time(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }

	Rectangle {
		id: art
		x: 18; y: 16; width: 56; height: 56; radius: 13; color: "#2b2d36"; clip: true
		Ico { anchors.centerIn: parent; name: "music"; color: "#8a8d99"; size: 26 }
		Image { anchors.fill: parent; source: media.p ? media.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(168, 168) }
	}
	Column {
		anchors { left: art.right; leftMargin: 12; right: bars.left; rightMargin: 10; verticalCenter: art.verticalCenter }
		spacing: 2
		Text { width: parent.width; elide: Text.ElideRight; text: media.p ? (media.p.trackTitle || "Not Playing") : "Not Playing"; color: "#ffffff"; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
		Text { width: parent.width; elide: Text.ElideRight; text: media.p ? (media.p.trackArtist || media.p.identity || "") : "Press play to open your music app"; color: Qt.rgba(1, 1, 1, 0.6); font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
	}
	IslandBars { id: bars; anchors { right: parent.right; rightMargin: 20; verticalCenter: art.verticalCenter } count: 5; tall: 18; running: Isle.playing }

	// scrubber
	Item {
		id: scrub
		x: 18; y: 80; width: parent.width - 36; height: 18
		readonly property bool can: media.p !== null && media.p.canSeek && Isle.length > 0
		property real held: -1                  // while dragging: the place under the pointer, 0..1
		readonly property real at: held >= 0 ? held : Isle.length > 0 ? Math.max(0, Math.min(1, Isle.position / Isle.length)) : 0
		Text { id: t0; anchors.verticalCenter: parent.verticalCenter; text: media.time(scrub.at * Isle.length); color: Qt.rgba(1, 1, 1, 0.55); font { family: Theme.font; weight: Font.Medium; pixelSize: 10; features: { "tnum": 1 } } }
		Text { id: t1; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Isle.length > 0 ? "-" + media.time(Isle.length - scrub.at * Isle.length) : ""; color: Qt.rgba(1, 1, 1, 0.55); font { family: Theme.font; weight: Font.Medium; pixelSize: 10; features: { "tnum": 1 } } }
		Item {
			id: track
			anchors { left: t0.right; leftMargin: 8; right: t1.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
			height: 18
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: drag.containsMouse || drag.pressed ? 7 : 5; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.2); Behavior on height { NumberAnimation { duration: Theme.fast } } }
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(height, parent.width * scrub.at); height: drag.containsMouse || drag.pressed ? 7 : 5; radius: height / 2; color: "#ffffff"; Behavior on height { NumberAnimation { duration: Theme.fast } } }
			MouseArea {
				id: drag
				anchors.fill: parent; hoverEnabled: true; enabled: scrub.can
				onPressed: e => scrub.held = Math.max(0, Math.min(1, e.x / width))
				onPositionChanged: e => { if (pressed) scrub.held = Math.max(0, Math.min(1, e.x / width)) }
				onReleased: { Isle.seekTo(scrub.held * Isle.length); scrub.held = -1 }
				onCanceled: scrub.held = -1
			}
		}
	}
	Row {
		id: controls
		anchors.horizontalCenter: parent.horizontalCenter
		y: 100
		spacing: 22
		IslandButton { icon: "shuffle"; size: 28; quiet: true; visible: media.p !== null && media.p.shuffleSupported; tint: media.p && media.p.shuffle ? Theme.accent : Qt.rgba(1, 1, 1, 0.6); onClicked: media.p.shuffle = !media.p.shuffle }
		IslandButton { icon: "rew"; size: 30; quiet: true; filled: true; opacity: media.p && media.p.canGoPrevious ? 1 : 0.35; onClicked: if (media.p && media.p.canGoPrevious) media.p.previous() }
		IslandButton { icon: Isle.playing ? "pausefill" : "playfill"; size: 32; quiet: true; filled: true; onClicked: Isle.playPause() }
		IslandButton { icon: "ffwd"; size: 30; quiet: true; filled: true; opacity: media.p && media.p.canGoNext ? 1 : 0.35; onClicked: if (media.p && media.p.canGoNext) media.p.next() }
		IslandButton { icon: "repeat"; size: 28; quiet: true; visible: media.p !== null && media.p.loopSupported; tint: media.p && media.p.loopState !== 0 ? Theme.accent : Qt.rgba(1, 1, 1, 0.6); onClicked: media.p.loopState = media.p.loopState === 0 ? 2 : 0 }
	}
	// Two fingers sideways on the card: next or previous track.
	WheelHandler {
		acceptedDevices: PointerDevice.TouchPad
		enabled: Isle.on("island-gestures")
		property real travel: 0
		property real last: 0
		onWheel: e => {
			if (Math.abs(e.pixelDelta.x) < Math.abs(e.pixelDelta.y)) return
			const now = Date.now(); if (now - last > 400) travel = 0; last = now
			travel += e.pixelDelta.x
			if (travel < -90 && media.p && media.p.canGoNext) { travel = 0; last = now + 600; media.p.next() }
			else if (travel > 90 && media.p && media.p.canGoPrevious) { travel = 0; last = now + 600; media.p.previous() }
		}
	}

	// lyrics
	Item {
		id: lyrics
		visible: media.lyricsOn
		x: 18; y: 140; width: parent.width - 36; height: 104
		clip: true
		readonly property var lines: Isle.lyricLines
		readonly property int at: Isle.lyricIndex
		Text {
			visible: lyrics.lines.length === 0
			anchors.centerIn: parent
			width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
			text: !Isle.net ? "Lyrics need internet features. Turn them on in Settings, Dynamic Island, Internet."
				: Isle.lyricState === "loading" ? "Looking for lyrics" : Isle.lyricState === "error" ? "Lyrics could not be loaded. Check the connection."
				: media.p === null ? "" : "No lyrics for this song"
			color: Qt.rgba(1, 1, 1, 0.45); font { family: Theme.font; weight: Font.Medium; pixelSize: 12 }
		}
		ListView {
			id: list
			anchors.fill: parent
			model: lyrics.lines
			interactive: Isle.lyricState !== "synced"
			spacing: 4
			preferredHighlightBegin: height / 2 - 14; preferredHighlightEnd: height / 2 + 14
			highlightRangeMode: Isle.lyricState === "synced" ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
			highlightMoveDuration: Theme.motion ? 420 : 0
			highlightMoveVelocity: -1
			currentIndex: Math.max(0, lyrics.at)
			delegate: Text {
				required property var modelData
				required property int index
				readonly property bool now: index === lyrics.at
				width: list.width
				text: modelData.text === "" ? "\u266a" : modelData.text
				wrapMode: Text.Wrap
				color: "#ffffff"
				opacity: Isle.lyricState !== "synced" ? 0.8 : now ? 1 : 0.36
				scale: now ? 1 : 0.96
				transformOrigin: Item.Left
				font { family: Theme.font; pixelSize: 15; weight: Font.Bold }
				Behavior on opacity { NumberAnimation { duration: 260 } }
				Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
				TapHandler { enabled: modelData.t >= 0; onTapped: Isle.seekTo(modelData.t) }
			}
		}
		// the list fades out at its top and bottom edges
		Rectangle { width: parent.width; height: 18; gradient: Gradient { GradientStop { position: 0; color: "#000000" } GradientStop { position: 1; color: "#00000000" } } visible: Isle.glass === "off" }
		Rectangle { width: parent.width; height: 18; anchors.bottom: parent.bottom; gradient: Gradient { GradientStop { position: 0; color: "#00000000" } GradientStop { position: 1; color: "#000000" } } visible: Isle.glass === "off" }
	}
}
