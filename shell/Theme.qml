pragma Singleton
import Quickshell
import QtQuick

// Colours, sizes and motion shared by every part of the shell.
Singleton {
	id: root
	readonly property bool dark: Prefs.dark

	readonly property string font: "Inter Variable"
	// "Increase contrast" in Accessibility: full-strength text, clear lines, panels that are nearly solid.
	readonly property bool contrast: Prefs.opt("contrast", false) === true
	readonly property color text: contrast ? (dark ? "#ffffff" : "#000000") : dark ? "#f5f5f7" : "#1c1c1f"
	readonly property color text2: contrast ? (dark ? "#e4e5ec" : "#2c2d33") : dark ? "#b9bbc6" : "#55565e"
	readonly property color accent: Prefs.accent
	readonly property color accentText: "#ffffff"
	// Glass: a tint laid over the blurred backdrop. As in MacDock, the Clear - Tinted level scales it.
	readonly property real tintAlpha: contrast ? 0.94 : Math.min(0.92, 0.74 * (0.2 + 0.019 * Prefs.glassLevel))
	readonly property color glass: dark ? Qt.rgba(0.11, 0.115, 0.14, tintAlpha) : Qt.rgba(0.96, 0.965, 0.975, tintAlpha)
	// Control Centre tiles and Applications: MacDock's tint (alpha 96 of 255) on the same Clear - Tinted scale.
	readonly property real tileAlpha: contrast ? 0.94 : Math.min(0.92, 96 / 255 * (0.2 + 0.019 * Prefs.glassLevel))
	readonly property color glassStrong: dark ? Qt.rgba(0.11, 0.115, 0.14, contrast ? 0.95 : 0.60) : Qt.rgba(0.96, 0.965, 0.975, contrast ? 0.95 : 0.66)
	readonly property color rim: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.55)
	readonly property color rimDark: dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.10)
	readonly property color line: dark ? Qt.rgba(1, 1, 1, contrast ? 0.45 : 0.13) : Qt.rgba(0, 0, 0, contrast ? 0.45 : 0.10)
	readonly property color fill: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
	readonly property color fillStrong: dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.11)
	readonly property color barText: "#ffffff"

	readonly property int barHeight: 30
	readonly property int radius: 22
	readonly property int tileRadius: 20
	readonly property int dockIcon: Prefs.dockIcon

	// Motion: quick ease-out, nothing above 300 ms.
	// "Animation effects" off in Accessibility turns every one of them off.
	readonly property bool motion: Prefs.opt("anim-effects", true) !== false
	readonly property int fast: motion ? 120 : 0
	readonly property int normal: motion ? 200 : 0
	readonly property int slow: motion ? 280 : 0
	// Menus and panels, as in MacDock: open 200 ms, close 120 ms, zoom from 0.96 and a 7 px slide. Off: a plain fade.
	readonly property bool menuAnim: motion && Prefs.opt("menu-anim", true) !== false
	readonly property int popOpen: motion ? 200 : 0
	readonly property int popClose: motion ? 120 : 0
	readonly property real popScale: menuAnim ? 0.96 : 1
	readonly property int popSlide: menuAnim ? 7 : 0
	readonly property color highlight: { const h = Prefs.opt("highlight", "accent"); return h === "accent" ? Qt.alpha(accent, 0.45) : Qt.alpha(h, 0.45) }
	readonly property color folder: { const f = Prefs.opt("folder-color", "#3b9bff"); return f === "accent" ? accent : f }
	readonly property real textScale: Number(Prefs.opt("text-size", 100)) / 100
}
