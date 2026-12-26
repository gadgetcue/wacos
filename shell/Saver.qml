pragma Singleton
import Quickshell
import QtQuick

// Screen saver: what it shows and when. Screensaver.qml draws it; Settings > Wallpaper > Screen Saver sets it up.
Singleton {
	id: root
	readonly property var styles: [["drift", "Drift"], ["arabesque", "Arabesque"], ["clock", "Clock"], ["photos", "Photos"], ["video", "My video"], ["wallpaper", "Wallpaper"], ["standby", "StandBy"]]
	readonly property bool standby: Prefs.opt("screensaver-standby", false) === true
	readonly property bool enabled: Prefs.opt("screensaver", false) === true || standby
	readonly property string style: standby ? "standby" : String(Prefs.opt("screensaver-style", "drift"))
	readonly property int minutes: Math.max(1, Number(Prefs.opt("screensaver-delay", 5)) || 5)
	readonly property bool allScreens: Prefs.opt("screensaver-all-screens", true) !== false
	readonly property string photoFolder: String(Prefs.opt("screensaver-photos", ""))
	readonly property string videoPath: String(Prefs.opt("screensaver-video", ""))
	readonly property bool transition: Prefs.opt("screensaver-lock-transition", true) !== false
	readonly property bool lockSync: Prefs.opt("screensaver-lock-sync", true) !== false

	// ---------- StandBy ----------
	readonly property var faces: [["digital", "Digital"], ["rolling", "Rolling digits"], ["analog", "Analog round"], ["square", "Analog square"], ["wide", "Analog wide"], ["solar", "Solar"], ["numeral", "Large numeral"], ["worldmap", "World map"], ["world", "World cities"], ["float", "Float"], ["bold", "Bold"], ["stacked", "Stacked"], ["minimal", "Minimal"]]
	readonly property var screens: faces.map(f => ({ id: "face:" + f[0], name: f[1], weather: false })).concat([
		{ id: "clock+calendar", name: "Clock and calendar", weather: false }, { id: "round+calendar", name: "Round clock and calendar", weather: false },
		{ id: "clock+weather", name: "Clock and weather", weather: true }, { id: "date+calendar", name: "Date and calendar", weather: false },
		{ id: "date+weather", name: "Date and weather", weather: true }, { id: "music", name: "Now Playing", weather: false },
		{ id: "photos", name: "Photos with time", weather: false }])
	readonly property bool standbyWeather: Prefs.opt("standby-weather", false) === true
	// The screens to swipe between: the chosen ones, in list order, starting at the one marked first.
	readonly property var chosen: {
		const c = Prefs.opt("standby-screens", ["face:digital", "face:analog", "clock+calendar", "photos"])
		const ok = screens.filter(s => c.indexOf(s.id) >= 0 && (!s.weather || standbyWeather)).map(s => s.id)
		return ok.length > 0 ? ok : ["face:digital"]
	}
	readonly property string firstScreen: { const f = String(Prefs.opt("standby-start", "")); return chosen.indexOf(f) >= 0 ? f : chosen[0] }
	function toggleScreen(id) {
		const c = (Prefs.opt("standby-screens", ["face:digital", "face:analog", "clock+calendar", "photos"]) || []).slice()
		const i = c.indexOf(id)
		if (i >= 0) { if (c.length > 1) c.splice(i, 1) } else c.push(id)
		Prefs.setOpt("standby-screens", c)
	}
	readonly property var colours: [["white", "White", "#ffffff"], ["orange", "Orange", "#ff9f0a"], ["green", "Green", "#30d158"], ["blue", "Blue", "#4aa8ff"], ["pink", "Pink", "#ff5fa2"], ["rainbow", "Rainbow", "#ffffff"]]
	readonly property string colour: String(Prefs.opt("standby-colour", "white"))
	readonly property string night: String(Prefs.opt("standby-night", "auto"))   // off, auto (10 PM to 6 AM), on
	function sw(key) { return Prefs.opt(key, true) !== false }

	// ---------- showing ----------
	property bool showing: false
	property string showStyle: "drift"   // the style on show (a preview may differ from the setting)
	property bool preview: false
	// Reasons not to cover the screen although nobody is typing.
	readonly property string busy: Shell.locked ? "the screen is locked" : Walls.fullscreenApp ? "a full screen app" : ""
	function start(asPreview, style) {
		if (showing) return
		showStyle = style || root.style
		preview = asPreview === true
		showing = true
	}
	function stop() { showing = false }
	onShowingChanged: Walls.saverShowing = showing
}
