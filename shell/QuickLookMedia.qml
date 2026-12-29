import "lib/Paths.js" as Paths
import QtQuick
import QtMultimedia

// Video and sound in Quick Look: starts playing at once, with play/pause, a scrubber, the time and a volume slider.
Item {
	id: root
	property string file: ""
	property bool video: true
	function toggle() { if (player.playbackState === MediaPlayer.PlayingState) player.pause(); else player.play() }
	function stop() { player.stop() }
	function clock(ms) { const s = Math.floor(ms / 1000); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
	MediaPlayer {
		id: player
		source: root.file ? Paths.url(root.file) : ""
		videoOutput: out
		audioOutput: AudioOutput { id: sound; volume: 0.8 }
		onSourceChanged: if (source != "") play()
	}
	Rectangle { anchors.fill: out; visible: root.video; color: "#000"; radius: 10 }
	VideoOutput { id: out; visible: root.video; anchors { fill: parent; bottomMargin: 46 } }
	// Sound only: a large note in place of the picture.
	Ico { visible: !root.video; anchors.centerIn: out; size: 96; name: "music"; color: Theme.text2 }
	MouseArea { anchors.fill: out; onClicked: root.toggle() }
	Row {
		anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 }
		height: 34; spacing: 10
		Rectangle {
			width: 34; height: 34; radius: 17; color: pp.containsMouse ? Theme.fillStrong : Theme.fill
			Ico { anchors.centerIn: parent; size: 16; name: player.playbackState === MediaPlayer.PlayingState ? "pause" : "play"; color: Theme.text }
			MouseArea { id: pp; anchors.fill: parent; hoverEnabled: true; onClicked: root.toggle() }
		}
		Text { anchors.verticalCenter: parent.verticalCenter; width: 40; text: root.clock(player.position); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		Item {
			id: bar
			anchors.verticalCenter: parent.verticalCenter
			width: parent.width - 34 - 40 - 40 - 90 - 40; height: 28
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Theme.fillStrong }
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: player.duration > 0 ? parent.width * player.position / player.duration : 0; height: 4; radius: 2; color: Theme.accent }
			MouseArea {
				anchors.fill: parent
				function seek(x) { if (player.duration > 0) player.position = Math.max(0, Math.min(1, x / width)) * player.duration }
				onPressed: e => seek(e.x)
				onPositionChanged: e => { if (pressed) seek(e.x) }
			}
		}
		Text { anchors.verticalCenter: parent.verticalCenter; width: 40; text: root.clock(player.duration); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		Item {
			anchors.verticalCenter: parent.verticalCenter
			width: 90; height: 28
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Theme.fillStrong }
			Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * sound.volume; height: 4; radius: 2; color: Theme.text2 }
			MouseArea {
				anchors.fill: parent
				onPressed: e => sound.volume = Math.max(0, Math.min(1, e.x / width))
				onPositionChanged: e => { if (pressed) sound.volume = Math.max(0, Math.min(1, e.x / width)) }
			}
		}
	}
}
