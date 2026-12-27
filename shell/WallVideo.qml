import QtQuick
import QtMultimedia

// A moving wallpaper: one clip, silent, looping. It stands still (and costs nothing) while "paused".
Item {
	id: root
	property url source
	property bool paused: false
	readonly property bool showing: player.playbackState !== MediaPlayer.StoppedState && player.hasVideo && !failed
	property bool failed: false
	MediaPlayer {
		id: player
		source: root.source
		loops: MediaPlayer.Infinite
		videoOutput: out
		onErrorOccurred: (error, text) => { root.failed = true; console.warn("wallpaper clip:", text) }
	}
	VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; visible: root.showing }
	function sync() { if (paused) player.pause(); else player.play() }
	onPausedChanged: sync()
	onSourceChanged: { failed = false; sync() }
	Component.onCompleted: sync()
}
