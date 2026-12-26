import Quickshell.Widgets
import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Music, Now Playing, Podcasts, Photos, Wallpaper and the Island Card.
// Layouts follow MacDock (DesktopWidgetsDraw.cs, DeskMedia.cs, DeskMore.cs).
Family {
	id: fam
	tiles: ({ music: music, applemusic: nowplaying, podcasts: podcasts, photos: photos, wallpaper: wallpaper, islandcard: island })
	views: ({ music: playerView, applemusic: playerView, podcasts: playerView, photos: photosView, wallpaper: wallpaperView })

	readonly property var p: WidgetData.player
	readonly property bool playing: !!p && p.isPlaying
	readonly property string title: p && p.trackTitle ? p.trackTitle : "Not Playing"
	readonly property string artist: p ? (p.trackArtist || p.identity || "") : "Play something in any app"
	readonly property string art: p && p.trackArtUrl ? p.trackArtUrl : ""
	readonly property real length: p && p.length > 0 ? p.length : 0
	readonly property real at: p ? Math.min(WidgetData.position, length > 0 ? length : WidgetData.position) : 0
	function toggle() { if (p && p.canTogglePlaying) p.togglePlaying() }
	function next() { if (p && p.canGoNext) p.next() }
	function prev() { if (p && p.canGoPrevious) p.previous() }
	function skip(by) { if (p && p.canSeek) { p.position = Math.max(0, Math.min(length > 0 ? length : 1e9, p.position + by)); WidgetData.position = p.position } }

	// The cover, or a note on a soft colour when there is none.
	component Cover: Rectangle {
		id: cv
		property color tint: W.pink
		property string glyph: "music"
		radius: Math.min(14, width * 0.16)
		gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(cv.tint, 1.25) } GradientStop { position: 1; color: Qt.darker(cv.tint, 1.5) } }
		Ico { visible: pic.status !== Image.Ready; anchors.centerIn: parent; name: cv.glyph; size: parent.width * 0.42; color: "#ffffff" }
		ClippingRectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; visible: pic.status === Image.Ready
			Image { id: pic; anchors.fill: parent; source: fam.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(512, 512) } }
		Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12) }
	}
	// A round control with an icon.
	component Knob: Item {
		id: kn
		property string icon: ""
		property bool big: false
		property bool on: true
		signal clicked()
		width: big ? 40 : 32; height: width
		opacity: on ? 1 : 0.35
		Rectangle { anchors.fill: parent; radius: width / 2; color: kn.big ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
			scale: !WidgetStore.pressMotion ? 1 : ka.pressed ? 0.88 : ka.containsMouse ? 1.06 : 1
			Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
			Rectangle { anchors.fill: parent; radius: width / 2; color: "#ffffff"; opacity: ka.containsMouse ? 0.1 : 0 }
			Ico { anchors.centerIn: parent; name: kn.icon; size: kn.width * 0.5; color: WidgetStore.ink; filled: kn.icon === "playfill" || kn.icon === "pausefill" } }
		MouseArea { id: ka; anchors.fill: parent; enabled: kn.on; hoverEnabled: true; onClicked: kn.clicked() }
	}
	component Progress: Item {
		id: pg
		height: 22
		Bar { width: parent.width; height: 4; value: fam.length > 0 ? fam.at / fam.length : 0; tint: WidgetStore.ink }
		T { y: 7; width: 60; height: 14; px: 10.5; color: WidgetStore.dim; text: W.mmss(fam.at, false) }
		T { x: parent.width - 60; y: 7; width: 60; height: 14; px: 10.5; align: 2; color: WidgetStore.dim; text: fam.length > 0 ? "-" + W.mmss(fam.length - fam.at, false) : "" }
	}
	// The three layouts share one drawing: cover, words, progress, controls. "talk" has skip back and ahead.
	component Player: Item {
		id: pl
		property color tint: W.pink
		property string glyph: "music"
		property bool talk: false
		property bool bar: false
		readonly property real art: fam.sz === 2 ? 150 : fam.sz === 1 ? 104 : 54
		Cover { x: fam.sz === 2 ? (pl.width - pl.art) / 2 : 16; y: fam.sz === 2 ? 20 : fam.sz === 1 ? 30 : 16; width: pl.art; height: pl.art; tint: pl.tint; glyph: pl.glyph }
		T { x: fam.sz === 1 ? 136 : 16; y: fam.sz === 2 ? 180 : fam.sz === 1 ? 26 : 76; width: pl.width - x - 16; height: 18; px: fam.sz === 2 ? 15 : 13; bold: true; align: fam.sz === 2 ? 1 : 0; text: fam.title }
		T { x: fam.sz === 1 ? 136 : 16; y: fam.sz === 2 ? 200 : fam.sz === 1 ? 45 : 93; width: pl.width - x - 16; height: 16; px: 12; align: fam.sz === 2 ? 1 : 0; color: WidgetStore.dim; text: fam.artist }
		Progress { visible: fam.sz === 2 || (fam.sz === 1 && pl.bar); x: fam.sz === 1 ? 136 : 24; y: fam.sz === 2 ? 230 : 70; width: pl.width - x - (fam.sz === 1 ? 16 : 24) }
		Row {
			x: fam.sz === 1 ? 136 + (pl.width - 152 - width) / 2 : (pl.width - width) / 2; y: fam.sz === 2 ? 272 : fam.sz === 1 ? (pl.bar ? 100 : 86) : 114
			spacing: fam.sz === 0 ? 6 : 14
			Knob { icon: pl.talk ? "rew" : "prev"; on: !!fam.p; onClicked: pl.talk ? fam.skip(-15) : fam.prev() }
			Knob { icon: fam.playing ? "pausefill" : "playfill"; big: true; on: !!fam.p; onClicked: fam.toggle() }
			Knob { icon: pl.talk ? "ffwd" : "next"; on: !!fam.p; onClicked: pl.talk ? fam.skip(30) : fam.next() }
		}
	}
	Component { id: music; Player {} }
	Component { id: nowplaying; Player { tint: W.red; bar: true } }
	Component { id: podcasts; Player { tint: W.purple; glyph: "vol"; talk: true; bar: true } }
	Component {
		id: playerView
		Item {
			id: v
			readonly property bool talk: fam.type === "podcasts"
			Cover { x: (v.width - 260) / 2; y: 34; width: 260; height: 260; radius: 24; tint: v.talk ? W.purple : fam.type === "applemusic" ? W.red : W.pink; glyph: v.talk ? "vol" : "music" }
			T { x: 32; y: 314; width: v.width - 64; height: 28; px: 21; bold: true; align: 1; text: fam.title }
			T { x: 32; y: 344; width: v.width - 64; height: 20; px: 14; align: 1; color: WidgetStore.dim; text: fam.artist + (fam.p && fam.p.trackAlbum ? ", " + fam.p.trackAlbum : "") }
			Progress { x: 48; y: 388; width: v.width - 96 }
			Row {
				x: (v.width - width) / 2; y: 434; spacing: 30
				Knob { width: 48; icon: v.talk ? "rew" : "prev"; on: !!fam.p; onClicked: v.talk ? fam.skip(-15) : fam.prev() }
				Knob { width: 64; big: true; icon: fam.playing ? "pausefill" : "playfill"; on: !!fam.p; onClicked: fam.toggle() }
				Knob { width: 48; icon: v.talk ? "ffwd" : "next"; on: !!fam.p; onClicked: v.talk ? fam.skip(30) : fam.next() }
			}
			T { x: 32; y: v.height - 40; width: v.width - 64; height: 18; px: 12; align: 1; color: WidgetStore.dim; text: fam.p ? "Playing in " + (fam.p.identity || "an app") : "Nothing is playing" }
		}
	}

	// ---------- Photos: a slideshow of a folder; the folder is the widget's own text ----------
	readonly property var album: type === "photos" ? WidgetData.album(conf) : []
	Component {
		id: photos
		Item {
			id: d
			// two pictures, one fading over the other when the slide changes
			readonly property string now: fam.album.length > 0 ? "file://" + fam.album[WidgetData.photoStep % fam.album.length] : ""
			property bool second: false
			onNowChanged: { if (second) one.source = now; else two.source = now; second = !second }
			ClippingRectangle {
				anchors.fill: parent; radius: WidgetStore.radius; color: Qt.rgba(1, 1, 1, 0.06); visible: fam.album.length > 0
				Image { id: one; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(700, 700); Component.onCompleted: source = d.now }
				Image { id: two; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(700, 700); opacity: d.second && status === Image.Ready ? 1 : 0
					Behavior on opacity { NumberAnimation { duration: Theme.motion ? 700 : 0; easing.type: Easing.OutCubic } } }
			}
			Ico { visible: fam.album.length === 0; x: (d.width - 34) / 2; y: d.height / 2 - 40; name: "photos"; size: 34; color: WidgetStore.dim }
			Empty { visible: fam.album.length === 0; y: d.height / 2 - 2; text: "No pictures in " + (fam.conf === "" ? "Pictures" : fam.conf.split("/").pop()) }
		}
	}
	Component {
		id: photosView
		Item {
			id: v
			property int step: 0
			readonly property string now: fam.album.length > 0 ? fam.album[((step % fam.album.length) + fam.album.length) % fam.album.length] : ""
			Rectangle { x: 20; y: 20; width: v.width - 40; height: v.height - 20 - 112; radius: 20; color: Qt.rgba(1, 1, 1, 0.07)
				Image { anchors.fill: parent; anchors.margins: 6; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize: Qt.size(1200, 1200); source: v.now === "" ? "" : "file://" + v.now }
				Empty { visible: fam.album.length === 0; y: parent.height / 2 - 27; text: "No pictures in this folder" } }
			Pill { x: 24; y: v.height - 98; width: 36; height: 30; icon: "back"; onClicked: v.step-- }
			T { x: 66; y: v.height - 98; width: v.width - 132; height: 30; px: 12.5; align: 1; color: WidgetStore.dim; text: v.now === "" ? "" : v.now.split("/").pop() + "   " + (((v.step % fam.album.length) + fam.album.length) % fam.album.length + 1) + " of " + fam.album.length }
			Pill { x: v.width - 60; y: v.height - 98; width: 36; height: 30; icon: "fwd"; onClicked: v.step++ }
			Field { x: 24; y: v.height - 54; width: v.width - 48 - 110; keep: true; hint: "Folder, for example " + WidgetData.home + "/Pictures"; text: fam.conf; onAccepted: t => { fam.save(t.trim()); WidgetData.relist(t.trim()) } }
			Pill { x: v.width - 124; y: v.height - 50; width: 100; height: 28; px: 12; text: "Open"; onClicked: { if (v.now !== "") WidgetData.open(v.now); fam.close() } }
		}
	}

	// ---------- Wallpaper ----------
	component Thumb: Rectangle {
		id: th
		property string path: ""
		readonly property bool current: Prefs.wallpaper === path
		radius: 10; color: Qt.rgba(1, 1, 1, 0.1)
		gradient: path === "" ? dawn : null
		Gradient { id: dawn; GradientStop { position: 0; color: "#23314f" } GradientStop { position: 0.6; color: "#b0607c" } GradientStop { position: 1; color: "#e9a070" } }
		ClippingRectangle { visible: th.path !== ""; anchors.fill: parent; radius: parent.radius; color: "transparent"
			Image { anchors.fill: parent; source: th.path === "" ? "" : "file://" + th.path; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(400, 260) } }
		Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: th.current ? 2.5 : 0; border.color: "#0a84ff" }
		MouseArea { anchors.fill: parent; onClicked: Prefs.wallpaper = th.path }
	}
	Component {
		id: wallpaper
		Item {
			id: d
			readonly property int cols: fam.sz === 0 ? 1 : 3
			readonly property int rows: fam.sz === 2 ? 3 : 1
			readonly property int at: Math.max(0, WidgetData.wallpapers.indexOf(Prefs.wallpaper))
			readonly property var shown: fam.sz === 0 ? [Prefs.wallpaper] : WidgetData.wallpapers.slice(Math.floor(at / (cols * rows)) * cols * rows, Math.floor(at / (cols * rows)) * cols * rows + cols * rows)
			readonly property real tw: (d.width - 28 - (cols - 1) * 8) / cols
			readonly property real th: fam.sz === 2 ? 84 : fam.sz === 1 ? 92 : 90
			Repeater {
				model: d.shown
				Thumb { required property string modelData; required property int index; x: 14 + (index % d.cols) * (d.tw + 8); y: 14 + Math.floor(index / d.cols) * (d.th + 8); width: d.tw; height: d.th; path: modelData }
			}
			Row {
				x: (d.width - width) / 2; y: d.height - 46; spacing: fam.sz === 0 ? 6 : 14
				Knob { icon: "back"; onClicked: WidgetData.wallStep(-1) }
				Knob { icon: "shuffle"; big: true; width: 34; onClicked: WidgetData.wallStep(0) }
				Knob { icon: "fwd"; onClicked: WidgetData.wallStep(1) }
			}
		}
	}
	Component {
		id: wallpaperView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Wallpaper" }
			T { x: 24; y: 50; width: 300; height: 18; px: 13; color: WidgetStore.dim; text: WidgetData.wallpapers.length + " to choose from" }
			Row {
				x: v.width - 24 - width; y: 20; spacing: 8
				Knob { icon: "back"; onClicked: WidgetData.wallStep(-1) }
				Knob { icon: "shuffle"; big: true; width: 34; onClicked: WidgetData.wallStep(0) }
				Knob { icon: "fwd"; onClicked: WidgetData.wallStep(1) }
			}
			GridView {
				x: 20; y: 84; width: v.width - 40; height: v.height - 84 - 16; clip: true
				cellWidth: width / 3; cellHeight: 110
				model: WidgetData.wallpapers
				delegate: Item { required property string modelData; width: GridView.view.cellWidth; height: 110
					Thumb { x: 4; y: 4; width: parent.width - 8; height: 102; radius: 14; path: modelData } }
			}
		}
	}

	// ---------- Island Card: what the Dynamic Island would show, as a card on the desktop ----------
	Component {
		id: island
		Item {
			id: d
			readonly property string mode: Shell.timerRunning ? "timer" : WidgetData.watchRunning ? "watch" : fam.playing ? "music" : "clock"
			Rectangle { x: 10; y: 10; width: d.width - 20; height: d.height - 20; radius: fam.sz === 2 ? 44 : 40; color: WidgetStore.islandLook ? "#000000" : Qt.rgba(0, 0, 0, 0.55) }
			// music
			Item {
				visible: d.mode === "music"; anchors.fill: parent
				Cover { x: 28; y: 28; width: fam.sz === 2 ? 110 : d.height - 56; height: width }
				T { x: 28 + (fam.sz === 2 ? 110 : d.height - 56) + 14; y: fam.sz === 2 ? 54 : 34; width: d.width - x - 30; height: 20; px: 14; bold: true; text: fam.title }
				T { x: 28 + (fam.sz === 2 ? 110 : d.height - 56) + 14; y: fam.sz === 2 ? 76 : 54; width: d.width - x - 30; height: 18; px: 12; color: WidgetStore.dim; text: fam.artist }
				Row { x: fam.sz === 2 ? (d.width - width) / 2 : 28 + d.height - 56 + 10; y: fam.sz === 2 ? 230 : 84; spacing: 10
					Knob { icon: "prev"; onClicked: fam.prev() } Knob { icon: fam.playing ? "pausefill" : "playfill"; big: true; onClicked: fam.toggle() } Knob { icon: "next"; onClicked: fam.next() } }
				Progress { visible: fam.sz === 2; x: 34; y: 170; width: d.width - 68 }
			}
			// timer or stopwatch
			Item {
				visible: d.mode === "timer" || d.mode === "watch"; anchors.fill: parent
				Ico { x: 34; y: d.height / 2 - 15; name: "timer"; size: 30; color: W.orange }
				T { x: 76; y: d.height / 2 - 30; width: d.width - 190; height: 18; px: 12.5; bold: true; color: W.orange; text: d.mode === "timer" ? "Timer" : "Stopwatch" }
				T { x: 74; y: d.height / 2 - 12; width: d.width - 190; height: 44; px: 36; text: W.mmss(d.mode === "timer" ? Shell.timerSecs : WidgetData.watchValue, false); font.features: ({ "tnum": 1 }) }
				Knob { x: d.width - 84; y: d.height / 2 - 20; big: true; icon: "pausefill"; onClicked: d.mode === "timer" ? Shell.timerToggle() : WidgetData.watchToggle() }
			}
			// the time, the date and the weather
			Item {
				visible: d.mode === "clock"; anchors.fill: parent
				T { x: 34; y: d.height / 2 - 34; width: 200; height: 50; px: 42; text: W.clock(WidgetData.now, WidgetData.h24, false) }
				T { x: 36; y: d.height / 2 + 16; width: 200; height: 18; px: 13; color: WidgetStore.dim; text: Qt.formatDate(WidgetData.now, "dddd, d MMMM") }
				Sky { visible: !!WidgetData.weather; x: d.width - 34 - width; y: d.height / 2 - 30; k: 1.3; code: WidgetData.weather ? WidgetData.weather.current.weather_code : 0; day: WidgetData.weather ? WidgetData.weather.current.is_day !== 0 : true }
				T { visible: !!WidgetData.weather; x: d.width - 134; y: d.height / 2 + 6; width: 100; height: 26; px: 20; bold: true; align: 2; text: WidgetData.weather ? WidgetData.deg(WidgetData.weather.current.temperature_2m) + "°" : "" }
			}
		}
	}
}
